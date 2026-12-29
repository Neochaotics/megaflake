package main

import (
	"bufio"
	"bytes"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
)

var (
	ddcutilBin       = "ddcutil"
	brightnessctlBin = "brightnessctl"
)

func main() {
	action := "up"
	if len(os.Args) > 1 {
		action = os.Args[1]
	}
	step := "10"
	if len(os.Args) > 2 {
		step = os.Args[2]
	}
	if len(os.Args) > 3 {
		usage()
	}
	switch action {
	case "up", "down", "set", "get":
	default:
		usage()
	}

	backlights, _ := filepath.Glob("/sys/class/backlight/ddcci*")
	if len(backlights) > 0 {
		ok := false
		for _, path := range backlights {
			dev := filepath.Base(path)
			switch action {
			case "up":
				ok = run(brightnessctlBin, "--device", dev, "set", step+"%+") || ok
			case "down":
				ok = run(brightnessctlBin, "--device", dev, "set", step+"%-") || ok
			case "set":
				ok = run(brightnessctlBin, "--device", dev, "set", step+"%") || ok
			case "get":
				out, err := exec.Command(brightnessctlBin, "--device", dev, "get").Output()
				if err == nil {
					fmt.Printf("%s: %s\n", dev, strings.TrimSpace(string(out)))
					ok = true
				}
			}
		}
		if ok {
			return
		}
	}

	buses, err := detectBuses()
	if err != nil {
		fatal(err)
	}
	if len(buses) == 0 {
		fatal(fmt.Errorf("no DDC monitors found"))
	}
	ok := false
	for _, bus := range buses {
		var cmd *exec.Cmd
		switch action {
		case "up":
			cmd = exec.Command(ddcutilBin, "--bus", bus, "setvcp", "10", "+", step)
		case "down":
			cmd = exec.Command(ddcutilBin, "--bus", bus, "setvcp", "10", "-", step)
		case "set":
			cmd = exec.Command(ddcutilBin, "--bus", bus, "setvcp", "10", step)
		case "get":
			cmd = exec.Command(ddcutilBin, "--bus", bus, "getvcp", "10")
		}
		if action == "get" {
			out, err := cmd.Output()
			if err == nil {
				fmt.Print(string(out))
				ok = true
			}
		} else if cmd.Run() == nil {
			ok = true
		}
	}
	if !ok {
		fatal(fmt.Errorf("DDC update failed"))
	}
}

func detectBuses() ([]string, error) {
	out, err := exec.Command(ddcutilBin, "detect", "--brief").Output()
	if err != nil {
		return nil, fmt.Errorf("ddcutil detect failed: %w", err)
	}
	set := map[string]struct{}{}
	scanner := bufio.NewScanner(bytes.NewReader(out))
	for scanner.Scan() {
		line := scanner.Text()
		idx := strings.Index(line, "I2C bus:")
		if idx < 0 {
			continue
		}
		bus := strings.TrimSpace(line[idx+len("I2C bus:"):])
		bus = strings.TrimPrefix(bus, "/dev/i2c-")
		bus = strings.TrimPrefix(bus, "i2c-")
		if bus != "" {
			set[bus] = struct{}{}
		}
	}
	if err := scanner.Err(); err != nil {
		return nil, err
	}
	buses := make([]string, 0, len(set))
	for bus := range set {
		buses = append(buses, bus)
	}
	sort.Strings(buses)
	return buses, nil
}

func run(name string, args ...string) bool {
	return exec.Command(name, args...).Run() == nil
}

func usage() {
	fmt.Fprintln(os.Stderr, "usage: monitor-brightness {up|down|set|get} [value]")
	os.Exit(2)
}

func fatal(err error) {
	fmt.Fprintf(os.Stderr, "monitor-brightness: %v\n", err)
	os.Exit(1)
}
