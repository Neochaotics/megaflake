package main

import (
	"bufio"
	"bytes"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
)

var (
	ddcutilBin     = "ddcutil"
	i2cTransferBin = "i2ctransfer"
	edidDecodeBin  = "di-edid-decode"
)

type display struct {
	name string
	bus  string
}

func main() {
	outDir := "edid"
	if len(os.Args) > 1 {
		outDir = os.Args[1]
	}
	if len(os.Args) > 2 {
		fmt.Fprintln(os.Stderr, "usage: edid-dump [directory]")
		os.Exit(2)
	}
	if err := os.MkdirAll(outDir, 0755); err != nil {
		fatal(err)
	}

	displays, err := detectDisplays()
	if err != nil {
		fatal(err)
	}
	if len(displays) == 0 {
		fatal(fmt.Errorf("no DDC/DRM displays found"))
	}

	found := 0
	for _, disp := range displays {
		blob, blocks, err := readDisplay(disp.bus)
		if err != nil {
			fmt.Fprintf(os.Stderr, "edid-dump: failed to read %s: %v\n", disp.name, err)
			continue
		}
		path := filepath.Join(outDir, disp.name+".bin")
		tmp := path + ".tmp"
		if err := os.WriteFile(tmp, blob, 0644); err != nil {
			fmt.Fprintf(os.Stderr, "edid-dump: failed to write %s: %v\n", disp.name, err)
			_ = os.Remove(tmp)
			continue
		}
		if err := os.Rename(tmp, path); err != nil {
			fmt.Fprintf(os.Stderr, "edid-dump: failed to install %s: %v\n", disp.name, err)
			_ = os.Remove(tmp)
			continue
		}
		_ = decode(path, filepath.Join(outDir, disp.name+".txt"))
		fmt.Printf("%-12s %d bytes (%d block(s))\n", disp.name, len(blob), blocks)
		found++
	}
	if found == 0 {
		os.Exit(1)
	}
}

func detectDisplays() ([]display, error) {
	cmd := exec.Command(ddcutilBin, "detect", "--brief")
	out, err := cmd.Output()
	if err != nil {
		return nil, fmt.Errorf("ddcutil detect failed: %w", err)
	}
	var displays []display
	var bus string
	scanner := bufio.NewScanner(bytes.NewReader(out))
	for scanner.Scan() {
		line := scanner.Text()
		if idx := strings.Index(line, "I2C bus:"); idx >= 0 {
			bus = strings.TrimSpace(line[idx+len("I2C bus:"):])
		}
		if idx := strings.Index(line, "DRM connector:"); idx >= 0 && bus != "" {
			conn := strings.TrimSpace(line[idx+len("DRM connector:"):])
			if dash := strings.Index(conn, "-"); dash >= 0 {
				conn = conn[dash+1:]
			}
			displays = append(displays, display{name: conn, bus: busNumber(bus)})
		}
	}
	if err := scanner.Err(); err != nil {
		return nil, err
	}
	return displays, nil
}

func busNumber(path string) string {
	path = strings.TrimPrefix(path, "/dev/i2c-")
	return strings.TrimPrefix(path, "i2c-")
}

func readDisplay(bus string) ([]byte, int, error) {
	first, err := readBlock(bus, 0)
	if err != nil {
		return nil, 0, err
	}
	for len(first) != 128 {
		return nil, 0, fmt.Errorf("short read: got %d bytes, want 128", len(first))
	}
	blocks := int(first[126]) + 1
	blob := append([]byte{}, first...)
	for block := 1; block < blocks; block++ {
		part, err := readBlock(bus, block)
		if err != nil {
			return nil, 0, err
		}
		if len(part) != 128 {
			return nil, 0, fmt.Errorf("short read for block %d: got %d bytes, want 128", block, len(part))
		}
		blob = append(blob, part...)
	}
	return blob, blocks, nil
}

func readBlock(bus string, block int) ([]byte, error) {
	segment := block / 2
	offset := (block % 2) * 128
	var args []string
	if block < 2 {
		args = []string{"-y", bus, "w1@0x50", fmt.Sprintf("0x%02x", offset), "r128@0x50"}
	} else {
		args = []string{
			"-y", bus,
			"w1@0x30", fmt.Sprintf("0x%02x", segment),
			"w1@0x50", fmt.Sprintf("0x%02x", offset),
			"r128@0x50",
		}
	}
	cmd := exec.Command(i2cTransferBin, args...)
	out, err := cmd.Output()
	if err != nil {
		return nil, fmt.Errorf("i2ctransfer on bus %s: %w", bus, err)
	}
	return parseHexBytes(out)
}

func parseHexBytes(out []byte) ([]byte, error) {
	fields := strings.Fields(string(out))
	result := make([]byte, 0, len(fields))
	for _, field := range fields {
		field = strings.TrimPrefix(field, "0x")
		field = strings.TrimPrefix(field, "0X")
		value, err := strconv.ParseUint(field, 16, 8)
		if err != nil {
			return nil, fmt.Errorf("parse i2ctransfer byte %q: %w", field, err)
		}
		result = append(result, byte(value))
	}
	if len(result) == 0 {
		return nil, fmt.Errorf("i2ctransfer returned no bytes")
	}
	return result, nil
}

func decode(binPath, textPath string) error {
	cmd := exec.Command(edidDecodeBin, binPath)
	out, err := cmd.CombinedOutput()
	if writeErr := os.WriteFile(textPath, out, 0644); writeErr != nil {
		return writeErr
	}
	return err
}

func fatal(err error) {
	fmt.Fprintf(os.Stderr, "edid-dump: %v\n", err)
	os.Exit(1)
}
