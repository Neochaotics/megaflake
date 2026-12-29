package main

import (
	"bufio"
	"context"
	"errors"
	"flag"
	"fmt"
	"log/slog"
	"net"
	"os"
	"os/exec"
	"os/signal"
	"os/user"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"
)

var (
	systemctlBin = "systemctl"
	ipBin        = "ip"
	iwBin        = "iw"
	rfkillBin    = "rfkill"
)

type controller struct {
	iface  string
	mu     sync.Mutex
	logger *slog.Logger
	mode   string
}

func main() {
	if len(os.Args) < 2 {
		usage()
	}
	switch os.Args[1] {
	case "daemon":
		runDaemon(os.Args[2:])
	case "off", "wifi", "vr-ap", "status", "toggle":
		runClient(os.Args[1], os.Args[2:])
	default:
		usage()
	}
}

func runDaemon(args []string) {
	fs := flag.NewFlagSet("daemon", flag.ExitOnError)
	iface := fs.String("interface", "", "wireless interface to manage")
	socket := fs.String("socket", "/run/radio-mode/control.sock", "control socket")
	_ = fs.Parse(args)
	if *iface == "" {
		fatal(errors.New("--interface is required"))
	}
	logger := slog.New(slog.NewJSONHandler(os.Stderr, nil))
	ctl := &controller{iface: *iface, logger: logger, mode: "off"}

	if err := os.MkdirAll(filepath.Dir(*socket), 0750); err != nil {
		fatal(err)
	}
	_ = os.Remove(*socket)
	listener, err := net.Listen("unix", *socket)
	if err != nil {
		fatal(err)
	}
	defer listener.Close()
	if err := os.Chmod(*socket, 0660); err != nil {
		fatal(err)
	}
	if group, err := user.LookupGroup("radio"); err == nil {
		if gid, err := strconv.Atoi(group.Gid); err == nil {
			_ = os.Chown(*socket, 0, gid)
		}
	}

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()
	if err := ctl.apply(ctx, "off"); err != nil {
		logger.Error("initial radio mode failed", "mode", "off", "error", err.Error())
	} else {
		ctl.mode = "off"
	}

	for {
		conn, err := listener.Accept()
		if err != nil {
			if ctx.Err() != nil {
				return
			}
			logger.Error("accept failed", "error", err.Error())
			continue
		}
		go ctl.handle(ctx, conn)
	}
}

func (c *controller) handle(ctx context.Context, conn net.Conn) {
	defer conn.Close()
	scanner := bufio.NewScanner(conn)
	if !scanner.Scan() {
		return
	}
	command := strings.TrimSpace(scanner.Text())
	var response string
	switch command {
	case "status":
		c.mu.Lock()
		response = "mode=" + c.mode + "\n"
		c.mu.Unlock()
	case "off", "wifi", "vr-ap":
		c.mu.Lock()
		err := c.apply(ctx, command)
		if err == nil {
			c.mode = command
		}
		c.mu.Unlock()
		if err != nil {
			c.logger.Error("radio mode failed", "mode", command, "error", err.Error())
			response = "error: " + err.Error() + "\n"
		} else {
			c.logger.Info("radio mode changed", "mode", command)
			response = "ok " + command + "\n"
		}
	case "toggle":
		c.mu.Lock()
		next := "wifi"
		switch c.mode {
		case "off":
			next = "wifi"
		case "wifi":
			next = "vr-ap"
		case "vr-ap":
			next = "off"
		}
		err := c.apply(ctx, next)
		if err == nil {
			c.mode = next
		}
		c.mu.Unlock()
		if err != nil {
			c.logger.Error("radio mode failed", "mode", next, "error", err.Error())
			response = "error: " + err.Error() + "\n"
		} else {
			c.logger.Info("radio mode changed", "mode", next)
			response = "ok " + next + "\n"
		}
	default:
		response = "error: unknown command\n"
	}
	_, _ = conn.Write([]byte(response))
}

func (c *controller) apply(ctx context.Context, mode string) error {
	switch mode {
	case "off":
		c.stop(ctx, "hostapd", "dnsmasq", "iwd")
		c.runIgnore(ctx, systemctlBin, "mask", "--runtime", "iwd.service")
		if err := c.run(ctx, ipBin, "link", "set", "dev", c.iface, "down"); err != nil {
			return err
		}
		return c.run(ctx, rfkillBin, "block", "wifi")
	case "wifi":
		c.stop(ctx, "hostapd", "dnsmasq")
		c.runIgnore(ctx, systemctlBin, "unmask", "--runtime", "iwd.service")
		if err := c.run(ctx, rfkillBin, "unblock", "wifi"); err != nil {
			return err
		}
		if err := c.run(ctx, ipBin, "link", "set", "dev", c.iface, "down"); err != nil {
			return err
		}
		c.runIgnore(ctx, iwBin, "dev", c.iface, "set", "type", "managed")
		return c.run(ctx, systemctlBin, "start", "iwd.service")
	case "vr-ap":
		c.stop(ctx, "iwd")
		c.runIgnore(ctx, systemctlBin, "mask", "--runtime", "iwd.service")
		if err := c.run(ctx, rfkillBin, "unblock", "wifi"); err != nil {
			return err
		}
		if err := c.run(ctx, ipBin, "link", "set", "dev", c.iface, "down"); err != nil {
			return err
		}
		c.runIgnore(ctx, iwBin, "dev", c.iface, "set", "type", "managed")
		if err := c.run(ctx, systemctlBin, "start", "hostapd.service"); err != nil {
			return err
		}
		return c.run(ctx, systemctlBin, "start", "dnsmasq.service")
	default:
		return fmt.Errorf("unknown mode %q", mode)
	}
}

func (c *controller) stop(ctx context.Context, units ...string) {
	for _, unit := range units {
		c.runIgnore(ctx, systemctlBin, "stop", unit+".service")
	}
}

func (c *controller) run(ctx context.Context, name string, args ...string) error {
	cmd := exec.CommandContext(ctx, name, args...)
	output, err := cmd.CombinedOutput()
	if err != nil {
		return fmt.Errorf("%s %s: %w: %s", name, strings.Join(args, " "), err, strings.TrimSpace(string(output)))
	}
	return nil
}

func (c *controller) runIgnore(ctx context.Context, name string, args ...string) {
	if err := c.run(ctx, name, args...); err != nil {
		c.logger.Debug("command failed", "error", err.Error())
	}
}

func runClient(command string, args []string) {
	fs := flag.NewFlagSet(command, flag.ExitOnError)
	socket := fs.String("socket", "/run/radio-mode/control.sock", "control socket")
	_ = fs.Parse(args)
	if *socket == "" {
		fatal(errors.New("--socket is required"))
	}
	conn, err := net.DialTimeout("unix", *socket, 5*time.Second)
	if err != nil {
		fatal(err)
	}
	defer conn.Close()
	if _, err := fmt.Fprintln(conn, command); err != nil {
		fatal(err)
	}
	reader := bufio.NewReader(conn)
	line, err := reader.ReadString('\n')
	if err != nil {
		fatal(err)
	}
	line = strings.TrimSpace(line)
	fmt.Println(line)
	if strings.HasPrefix(line, "error:") {
		os.Exit(1)
	}
}

func usage() {
	fmt.Fprintln(os.Stderr, "usage: radio-mode {off|wifi|vr-ap|toggle|status} [--socket PATH]")
	fmt.Fprintln(os.Stderr, "       radio-mode daemon --interface IFACE [--socket PATH]")
	os.Exit(2)
}

func fatal(err error) {
	fmt.Fprintf(os.Stderr, "radio-mode: %v\n", err)
	os.Exit(1)
}
