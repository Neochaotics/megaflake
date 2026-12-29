package main

import (
	"crypto/sha256"
	"encoding/base64"
	"flag"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
)

var mozlz4aBin = "mozlz4a"

func main() {
	jsonPath := flag.String("json", "", "path to the input JSON")
	appName := flag.String("app-name", "Firefox", "application name")
	salt := flag.String("salt", "", "default engine salt")
	privateSalt := flag.String("private-salt", "", "private engine salt")
	flag.Parse()
	if *jsonPath == "" {
		fatal(fmt.Errorf("--json is required"))
	}
	out := os.Getenv("out")
	if out == "" {
		fatal(fmt.Errorf("out is not set"))
	}
	data, err := os.ReadFile(*jsonPath)
	if err != nil {
		fatal(err)
	}
	text := string(data)
	text = strings.ReplaceAll(text, "@appName@", *appName)
	if *salt != "" {
		s := strings.ReplaceAll(*salt, "@appName@", *appName)
		text = strings.ReplaceAll(text, "@hash@", hash(s))
	}
	if *privateSalt != "" {
		s := strings.ReplaceAll(*privateSalt, "@appName@", *appName)
		text = strings.ReplaceAll(text, "@privateHash@", hash(s))
	}

	dir, err := os.MkdirTemp(".", "firefox-search-")
	if err != nil {
		fatal(err)
	}
	defer os.RemoveAll(dir)
	input := filepath.Join(dir, "search.json")
	if err := os.WriteFile(input, []byte(text), 0644); err != nil {
		fatal(err)
	}
	cmd := exec.Command(mozlz4aBin, input, out)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	if err := cmd.Run(); err != nil {
		fatal(err)
	}
}

func hash(value string) string {
	sum := sha256.Sum256([]byte(value))
	return base64.StdEncoding.EncodeToString(sum[:])
}

func fatal(err error) {
	fmt.Fprintf(os.Stderr, "firefox-search-build: %v\n", err)
	os.Exit(1)
}
