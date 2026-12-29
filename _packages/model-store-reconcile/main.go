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
	"sort"
	"strings"
	"syscall"
)

type model struct {
	ExpressionFile string `json:"expressionFile"`
}

type manifest struct {
	Root     string           `json:"root"`
	StoreURI string           `json:"storeUri"`
	Nix      string           `json:"nix"`
	Models   map[string]model `json:"models"`
}

func main() {
	configPath := flag.String("config", "", "path to the model manifest")
	flag.Parse()
	if *configPath == "" {
		fmt.Fprintln(os.Stderr, "model-store-reconcile: --config is required")
		os.Exit(2)
	}
	data, err := os.ReadFile(*configPath)
	if err != nil {
		fatal(err)
	}
	var m manifest
	if err := json.Unmarshal(data, &m); err != nil {
		fatal(err)
	}
	if m.Root == "" || m.StoreURI == "" || m.Nix == "" {
		fatal(errors.New("manifest is missing root, storeUri, or nix"))
	}

	logger := slog.New(slog.NewJSONHandler(os.Stderr, nil))
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()
	if err := reconcile(ctx, m, logger); err != nil {
		if errors.Is(err, context.Canceled) {
			return
		}
		logger.Error("model store reconcile failed", "error", err.Error())
		os.Exit(1)
	}
	logger.Info("model store converged", "models", len(m.Models))
	<-ctx.Done()
}

func reconcile(ctx context.Context, m manifest, logger *slog.Logger) error {
	current := filepath.Join(m.Root, "current")
	if err := os.MkdirAll(current, 0755); err != nil {
		return err
	}
	entries, err := os.ReadDir(current)
	if err != nil {
		return err
	}
	for _, entry := range entries {
		if _, wanted := m.Models[entry.Name()]; wanted {
			continue
		}
		if entry.Name() == "" || entry.Name() == "." || entry.Name() == ".." || strings.ContainsRune(entry.Name(), os.PathSeparator) {
			continue
		}
		if err := os.RemoveAll(filepath.Join(current, entry.Name())); err != nil {
			return fmt.Errorf("remove stale model %s: %w", entry.Name(), err)
		}
		logger.Info("removed stale model", "model", entry.Name())
	}

	names := make([]string, 0, len(m.Models))
	for name := range m.Models {
		names = append(names, name)
	}
	sort.Strings(names)
	for _, name := range names {
		if name == "" || strings.ContainsRune(name, os.PathSeparator) || name == "." || name == ".." {
			return fmt.Errorf("invalid model name %q", name)
		}
		expr, err := os.ReadFile(m.Models[name].ExpressionFile)
		if err != nil {
			return fmt.Errorf("read expression for %s: %w", name, err)
		}
		args := []string{
			"build",
			"--store", m.StoreURI,
			"--option", "substituters", "",
			"--option", "use-cgroups", "false",
			"--option", "auto-allocate-uids", "false",
			"--option", "sandbox", "false",
			"--expr", string(expr),
			"--out-link", filepath.Join(current, name),
		}
		cmd := exec.CommandContext(ctx, m.Nix, args...)
		cmd.Env = append(os.Environ(), "HOME="+m.Root)
		output, err := cmd.CombinedOutput()
		if err != nil {
			return fmt.Errorf("fetch model %s: %w: %s", name, err, strings.TrimSpace(string(output)))
		}
		logger.Info("model reconciled", "model", name)
	}

	if err := run(ctx, m.Nix, "store", "gc", "--store", m.StoreURI); err != nil {
		return err
	}
	return nil
}

func run(ctx context.Context, name string, args ...string) error {
	cmd := exec.CommandContext(ctx, name, args...)
	output, err := cmd.CombinedOutput()
	if err != nil {
		return fmt.Errorf("%s %s: %w: %s", name, strings.Join(args, " "), err, strings.TrimSpace(string(output)))
	}
	return nil
}

func fatal(err error) {
	fmt.Fprintf(os.Stderr, "model-store-reconcile: %v\n", err)
	os.Exit(1)
}
