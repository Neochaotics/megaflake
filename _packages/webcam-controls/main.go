package main

import (
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"log/slog"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"strings"
	"syscall"
	"time"
)

var v4l2ctlBin = "v4l2-ctl"

type config struct {
	DeviceName string   `json:"deviceName"`
	VendorID   string   `json:"vendorId"`
	ProductID  string   `json:"productId"`
	Controls   []string `json:"controls"`
}

func main() {
	configPath := flag.String("config", "", "path to the JSON configuration")
	flag.Parse()
	if *configPath == "" {
		fmt.Fprintln(os.Stderr, "webcam-controls: --config is required")
		os.Exit(2)
	}
	var cfg config
	data, err := os.ReadFile(*configPath)
	if err != nil {
		fatal("read config", err)
	}
	if err := json.Unmarshal(data, &cfg); err != nil {
		fatal("parse config", err)
	}
	if cfg.DeviceName == "" {
		fatal("validate config", errors.New("deviceName is empty"))
	}

	logger := slog.New(slog.NewJSONHandler(os.Stderr, nil))
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	events := make(chan struct{}, 1)
	go listen(ctx, events, logger)

	logger.Info("webcam controls started", "device", cfg.DeviceName, "controls", len(cfg.Controls))
	if err := reconcile(ctx, cfg, logger); err != nil && ctx.Err() == nil {
		fatal("reconcile", err)
	}
	ticker := time.NewTicker(30 * time.Second)
	defer ticker.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-events:
			if err := reconcile(ctx, cfg, logger); err != nil && ctx.Err() == nil {
				fatal("reconcile", err)
			}
		case <-ticker.C:
			if err := reconcile(ctx, cfg, logger); err != nil && ctx.Err() == nil {
				fatal("reconcile", err)
			}
		}
	}
}

func reconcile(ctx context.Context, cfg config, logger *slog.Logger) error {
	var lastErr error
	var lastOutput string
	node := ""
	for attempt := 0; attempt < 10; attempt++ {
		var present bool
		var err error
		node, present, err = findDevice(cfg)
		if err == nil && !present {
			logger.Debug("webcam not present", "device", cfg.DeviceName)
			return nil
		}
		if err != nil {
			lastErr = err
		} else if len(cfg.Controls) == 0 {
			return nil
		} else {
			output, runErr := exec.CommandContext(ctx, v4l2ctlBin, "-d", node, "--set-ctrl="+strings.Join(cfg.Controls, ",")).CombinedOutput()
			if runErr == nil {
				logger.Info("webcam controls applied", "device", cfg.DeviceName, "node", node, "controls", len(cfg.Controls))
				return nil
			}
			lastErr = runErr
			lastOutput = strings.TrimSpace(string(output))
		}
		select {
		case <-ctx.Done():
			return nil
		case <-time.After(time.Second):
		}
	}
	errorText := "device did not become ready"
	if lastErr != nil {
		errorText = lastErr.Error()
	}
	return fmt.Errorf("device %s: %s: %s", cfg.DeviceName, errorText, lastOutput)
}

func findDevice(cfg config) (string, bool, error) {
	dirs, err := filepath.Glob("/sys/class/video4linux/video*")
	if err != nil {
		return "", false, err
	}
	for _, dir := range dirs {
		name, err := os.ReadFile(filepath.Join(dir, "name"))
		if err != nil || strings.TrimSpace(string(name)) != cfg.DeviceName {
			continue
		}
		index, err := os.ReadFile(filepath.Join(dir, "index"))
		if err != nil || strings.TrimSpace(string(index)) != "0" {
			continue
		}
		if !matchesID(dir, "idVendor", cfg.VendorID) || !matchesID(dir, "idProduct", cfg.ProductID) {
			continue
		}
		node := filepath.Join("/dev", filepath.Base(dir))
		info, err := os.Stat(node)
		if err != nil || info.Mode()&os.ModeCharDevice == 0 {
			return "", false, fmt.Errorf("device node %s is not ready", node)
		}
		return node, true, nil
	}
	return "", false, nil
}

func matchesID(dir, attr, want string) bool {
	if want == "" {
		return true
	}
	device, err := filepath.EvalSymlinks(filepath.Join(dir, "device"))
	if err != nil {
		return false
	}
	value, err := os.ReadFile(filepath.Join(filepath.Dir(device), attr))
	if err != nil {
		return false
	}
	return strings.EqualFold(strings.TrimSpace(string(value)), want)
}

func listen(ctx context.Context, events chan<- struct{}, logger *slog.Logger) {
	fd, err := syscall.Socket(syscall.AF_NETLINK, syscall.SOCK_RAW|syscall.SOCK_CLOEXEC, syscall.NETLINK_KOBJECT_UEVENT)
	if err != nil {
		logger.Error("open uevent socket failed", "error", err.Error())
		return
	}
	defer syscall.Close(fd)
	if err := syscall.Bind(fd, &syscall.SockaddrNetlink{Family: syscall.AF_NETLINK, Groups: 1}); err != nil {
		logger.Error("bind uevent socket failed", "error", err.Error())
		return
	}
	buf := make([]byte, 4096)
	go func() {
		<-ctx.Done()
		_ = syscall.Close(fd)
	}()
	for {
		n, _, err := syscall.Recvfrom(fd, buf, 0)
		if err != nil {
			if ctx.Err() != nil {
				return
			}
			logger.Error("read uevent failed", "error", err.Error())
			return
		}
		message := string(buf[:n])
		if strings.Contains(message, "SUBSYSTEM=video4linux") {
			select {
			case events <- struct{}{}:
			default:
			}
		}
	}
}

func fatal(action string, err error) {
	fmt.Fprintf(os.Stderr, "webcam-controls: %s: %v\n", action, err)
	os.Exit(1)
}
