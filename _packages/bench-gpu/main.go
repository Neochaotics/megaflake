package main

import (
	"bufio"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"time"
)

var (
	glmark2Bin = "glmark2-gbm"
	clpeakBin  = "clpeak"
)

const abortJunction = 95 * 1000

type sample struct {
	edge, junc, mem, fan, pwr, util, clk, cap int64
}

type peaks struct {
	junc, edge, fan, pwr, clk, cap int64
}

func main() {
	out := ""
	if len(os.Args) > 1 {
		out = os.Args[1]
	} else {
		out = filepath.Join(os.TempDir(), "bench-"+time.Now().Format("20060102-150405")+".log")
	}
	if err := run(out); err != nil {
		fmt.Fprintf(os.Stderr, "bench: %v\n", err)
		os.Exit(1)
	}
}

func run(out string) error {
	hwmon, dev, err := findGPU()
	if err != nil {
		return err
	}
	fmt.Printf("Using hwmon: %s\n", hwmon)
	logFile, err := os.Create(out)
	if err != nil {
		return err
	}
	defer logFile.Close()
	logf := func(format string, args ...any) {
		fmt.Fprintf(logFile, format+"\n", args...)
	}
	fmt.Printf("Logging to: %s\n", out)
	logf("=== bench START %s ===", time.Now().Format("15:04:05"))

	cooldown := 30
	if raw := os.Getenv("BENCH_COOLDOWN"); raw != "" {
		if value, err := strconv.Atoi(raw); err == nil && value >= 0 {
			cooldown = value
		}
	}

	clpeakOut := out + ".clpeak.txt"
	clpeaks, err := runLoad("clpeak", clpeakBin, hwmon, dev, clpeakOut, logf)
	if err != nil {
		logf("=== clpeak ABORTED ===")
		return err
	}
	printFiltered(out, clpeakOut, "clpeak", logFile)
	logf("")
	logf("Cooling down for %ds...", cooldown)
	time.Sleep(time.Duration(cooldown) * time.Second)

	glmarkOut := out + ".glmark2.txt"
	glmarks, err := runLoad("glmark2", glmark2Bin, hwmon, dev, glmarkOut, logf, "--off-screen", "-s", "2560x1440")
	if err != nil {
		logf("=== glmark2 ABORTED ===")
		return err
	}
	printFiltered(out, glmarkOut, "glmark2", logFile)

	clpeakText := readLines(clpeakOut)
	glmarkText := readLines(glmarkOut)
	summary := []string{
		"glmark2", metricLine(glmarkText, "glmark2 Score"),
		"clpeak_float", metricLine(clpeakText, "float    :"),
		"clpeak_half", metricLine(clpeakText, "half     :"),
		"clpeak_bw", metricAfter(clpeakText, "Global memory bandwidth", "float"),
		"clpeak_local", metricAfter(clpeakText, "Local memory bandwidth", "float"),
		"junc_clpeak", strconv.FormatInt(clpeaks.junc, 10),
		"junc_glmark", strconv.FormatInt(glmarks.junc, 10),
		"pwr_max", strconv.FormatInt(max64(clpeaks.pwr, glmarks.pwr), 10),
		"cap", strconv.FormatInt(glmarks.cap, 10),
	}
	logf("")
	logf("=== BENCH COMPLETE %s ===", time.Now().Format("15:04:05"))
	line := "SUMMARY:"
	for i := 0; i < len(summary); i += 2 {
		line += " " + summary[i] + "=" + summary[i+1]
	}
	logf("%s", line)
	fmt.Println(line)
	fmt.Printf("Done. Full log: %s\n", out)
	return nil
}

func findGPU() (string, string, error) {
	matches, _ := filepath.Glob("/sys/class/drm/card*/device/hwmon/hwmon*")
	for _, hwmon := range matches {
		if _, err := os.Stat(filepath.Join(hwmon, "temp2_input")); err != nil {
			continue
		}
		name, _ := os.ReadFile(filepath.Join(hwmon, "name"))
		if strings.TrimSpace(string(name)) != "amdgpu" {
			continue
		}
		dev := filepath.Dir(filepath.Dir(hwmon))
		return hwmon, dev, nil
	}
	return "", "", fmt.Errorf("could not locate amdgpu hwmon")
}

func runLoad(name, bin, hwmon, dev, out string, logf func(string, ...any), args ...string) (peaks, error) {
	fmt.Fprintf(os.Stderr, "=== %s START %s ===\n", name, time.Now().Format("15:04:05"))
	logf("=== %s START %s ===", name, time.Now().Format("15:04:05"))
	outFile, err := os.Create(out)
	if err != nil {
		return peaks{}, err
	}
	defer outFile.Close()
	cmd := exec.Command(bin, args...)
	cmd.Stdout = outFile
	cmd.Stderr = outFile
	if err := cmd.Start(); err != nil {
		return peaks{}, err
	}
	done := make(chan error, 1)
	go func() { done <- cmd.Wait() }()

	var peak peaks
	ticker := time.NewTicker(2 * time.Second)
	defer ticker.Stop()
	for {
		select {
		case err := <-done:
			fmt.Fprintf(os.Stderr, "=== %s DONE %s ===\n", name, time.Now().Format("15:04:05"))
			logf("=== %s DONE: peak junc=%d edge=%d fan=%d pwr=%d clk=%d cap=%d ===", name, peak.junc, peak.edge, peak.fan, peak.pwr, peak.clk, peak.cap)
			if err != nil {
				return peak, fmt.Errorf("%s failed: %w", name, err)
			}
			return peak, nil
		case <-ticker.C:
			sample := readSample(hwmon, dev)
			updatePeaks(&peak, sample)
			logf("%s edge=%d junc=%d mem=%d fan=%d pwr=%d util=%d clk=%dMHz cap=%dW",
				time.Now().Format("15:04:05"), sample.edge, sample.junc, sample.mem, sample.fan,
				sample.pwr, sample.util, sample.clk/1000000, sample.cap/1000000)
			if sample.junc > abortJunction {
				_ = cmd.Process.Kill()
				<-done
				fmt.Fprintf(os.Stderr, "!! ABORTED %s (junction %dC) at %s\n", name, sample.junc/1000, time.Now().Format("15:04:05"))
				logf("!! ABORT: junction exceeded at %s", time.Now().Format("15:04:05"))
				logf("=== %s ABORTED: peak junc=%d edge=%d fan=%d pwr=%d clk=%d cap=%d ===", name, peak.junc, peak.edge, peak.fan, peak.pwr, peak.clk, peak.cap)
				return peak, fmt.Errorf("%s aborted: junction exceeded %dC", name, sample.junc/1000)
			}
		}
	}
}

func readSample(hwmon, dev string) sample {
	return sample{
		edge: readInt(filepath.Join(hwmon, "temp1_input")),
		junc: readInt(filepath.Join(hwmon, "temp2_input")),
		mem:  readInt(filepath.Join(hwmon, "temp3_input")),
		fan:  readInt(filepath.Join(hwmon, "fan1_input")),
		pwr:  readInt(filepath.Join(hwmon, "power1_average")),
		util: readInt(filepath.Join(dev, "gpu_busy_percent")),
		clk:  readInt(filepath.Join(dev, "freq1_input")),
		cap:  readInt(filepath.Join(hwmon, "power1_cap")),
	}
}

func updatePeaks(p *peaks, s sample) {
	if s.junc > p.junc {
		p.junc = s.junc
	}
	if s.edge > p.edge {
		p.edge = s.edge
	}
	if s.fan > p.fan {
		p.fan = s.fan
	}
	if s.pwr > p.pwr {
		p.pwr = s.pwr
	}
	if s.clk > p.clk {
		p.clk = s.clk
	}
	if s.cap > p.cap {
		p.cap = s.cap
	}
}

func readInt(path string) int64 {
	data, err := os.ReadFile(path)
	if err != nil {
		return 0
	}
	value, _ := strconv.ParseInt(strings.TrimSpace(string(data)), 10, 64)
	return value
}

func printFiltered(out, src, prefix string, logFile *os.File) {
	file, err := os.Open(src)
	if err != nil {
		return
	}
	defer file.Close()
	scanner := bufio.NewScanner(file)
	for scanner.Scan() {
		line := scanner.Text()
		if strings.Contains(line, "float") || strings.Contains(line, "half") ||
			strings.Contains(line, "Clock frequency") || strings.Contains(line, "bandwidth (GBPS)") ||
			strings.Contains(line, "glmark2 Score") {
			text := fmt.Sprintf("[%s] %s\n", prefix, line)
			fmt.Fprint(logFile, text)
			fmt.Print(text)
		}
	}
}

func readLines(path string) []string {
	file, err := os.Open(path)
	if err != nil {
		return nil
	}
	defer file.Close()
	var lines []string
	scanner := bufio.NewScanner(file)
	for scanner.Scan() {
		lines = append(lines, scanner.Text())
	}
	return lines
}

func metricLine(lines []string, marker string) string {
	for _, line := range lines {
		if strings.Contains(line, marker) {
			fields := strings.Fields(line)
			if len(fields) > 0 {
				return fields[len(fields)-1]
			}
		}
	}
	return "0"
}

func metricAfter(lines []string, marker, contains string) string {
	for i, line := range lines {
		if !strings.Contains(line, marker) || i+1 >= len(lines) {
			continue
		}
		fields := strings.Fields(lines[i+1])
		if strings.Contains(lines[i+1], contains) && len(fields) > 0 {
			return fields[len(fields)-1]
		}
	}
	return "0"
}

func max64(a, b int64) int64 {
	if a > b {
		return a
	}
	return b
}
