package main

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"syscall"
)

func main() {
	if len(os.Args) < 2 {
		usage()
	}
	var err error
	switch os.Args[1] {
	case "fuzzel-toggle":
		err = fuzzelToggle()
	case "hyprlock-guard":
		err = hyprlockGuard()
	case "hypr-sunset":
		if len(os.Args) != 3 {
			usage()
		}
		err = hyprSunset(os.Args[2])
	default:
		usage()
	}
	if err != nil {
		fmt.Fprintf(os.Stderr, "desktop-command: %v\n", err)
		os.Exit(1)
	}
}

func fuzzelToggle() error {
	pids := findProcesses("fuzzel")
	if len(pids) > 0 {
		for _, pid := range pids {
			_ = syscall.Kill(pid, syscall.SIGTERM)
		}
		return nil
	}
	cmd := exec.Command("uwsm", "app", "--", "fuzzel")
	cmd.Stdin = os.Stdin
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	return cmd.Run()
}

func hyprlockGuard() error {
	if len(findProcesses("hyprlock")) > 0 {
		return nil
	}
	path, err := exec.LookPath("hyprlock")
	if err != nil {
		return err
	}
	cmd := exec.Command(path)
	cmd.Stdin = os.Stdin
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	return cmd.Run()
}

func hyprSunset(mode string) error {
	var commands [][]string
	switch mode {
	case "identity":
		commands = [][]string{
			{"hyprsunset", "gamma", "100"},
			{"hyprsunset", "identity"},
		}
	case "warm":
		commands = [][]string{
			{"hyprsunset", "gamma", "60"},
			{"hyprsunset", "temperature", "3700"},
		}
	default:
		return fmt.Errorf("unknown hypr-sunset mode %q", mode)
	}
	for _, args := range commands {
		cmd := exec.Command("hyprctl", args...)
		if output, err := cmd.CombinedOutput(); err != nil {
			return fmt.Errorf("hyprctl %s: %w: %s", strings.Join(args, " "), err, strings.TrimSpace(string(output)))
		}
	}
	return nil
}

func findProcesses(name string) []int {
	entries, err := os.ReadDir("/proc")
	if err != nil {
		return nil
	}
	var pids []int
	for _, entry := range entries {
		pid, err := strconv.Atoi(entry.Name())
		if err != nil {
			continue
		}
		comm, err := os.ReadFile(filepath.Join("/proc", entry.Name(), "comm"))
		if err != nil {
			continue
		}
		if strings.TrimSpace(string(comm)) == name {
			pids = append(pids, pid)
		}
	}
	return pids
}

func usage() {
	fmt.Fprintln(os.Stderr, "usage: desktop-command {fuzzel-toggle|hyprlock-guard|hypr-sunset <identity|warm>}")
	os.Exit(2)
}
