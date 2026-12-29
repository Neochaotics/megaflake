package main

import (
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"
)

func main() {
	out := os.Getenv("out")
	if out == "" {
		fatal(fmt.Errorf("out is not set"))
	}
	if err := os.MkdirAll(out, 0755); err != nil {
		fatal(err)
	}

	args := os.Args[1:]
	for len(args) > 0 {
		flag := args[0]
		args = args[1:]
		if len(args) == 0 {
			fatal(fmt.Errorf("%s needs a value", flag))
		}
		value := args[0]
		args = args[1:]
		switch flag {
		case "--dir":
			target, err := safeJoin(out, value)
			if err != nil {
				fatal(err)
			}
			if err := os.MkdirAll(target, 0755); err != nil {
				fatal(err)
			}
		case "--file":
			parts := strings.SplitN(value, "=", 2)
			if len(parts) != 2 {
				fatal(fmt.Errorf("invalid --file value %q", value))
			}
			target, err := safeJoin(out, parts[0])
			if err != nil {
				fatal(err)
			}
			if err := copyFile(parts[1], target); err != nil {
				fatal(err)
			}
		default:
			fatal(fmt.Errorf("unknown argument %q", flag))
		}
	}
}

func safeJoin(root, rel string) (string, error) {
	if filepath.IsAbs(rel) {
		return "", fmt.Errorf("path %q must be relative", rel)
	}
	clean := filepath.Clean(rel)
	if clean == "." || clean == ".." || strings.HasPrefix(clean, ".."+string(os.PathSeparator)) {
		return "", fmt.Errorf("path %q escapes the output", rel)
	}
	return filepath.Join(root, clean), nil
}

func copyFile(src, dst string) error {
	if err := os.MkdirAll(filepath.Dir(dst), 0755); err != nil {
		return err
	}
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	out, err := os.OpenFile(dst, os.O_CREATE|os.O_TRUNC|os.O_WRONLY, 0644)
	if err != nil {
		return err
	}
	if _, err := io.Copy(out, in); err != nil {
		_ = out.Close()
		return err
	}
	if err := out.Chmod(0644); err != nil {
		_ = out.Close()
		return err
	}
	return out.Close()
}

func fatal(err error) {
	fmt.Fprintf(os.Stderr, "install-tree: %v\n", err)
	os.Exit(1)
}
