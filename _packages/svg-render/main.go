package main

import (
	"flag"
	"fmt"
	"os"
	"os/exec"
)

var rsvgConvertBin = "rsvg-convert"

func main() {
	input := flag.String("input", "", "SVG input path")
	width := flag.String("width", "", "optional output width")
	height := flag.String("height", "", "optional output height")
	flag.Parse()
	if *input == "" {
		fatal(fmt.Errorf("--input is required"))
	}
	out := os.Getenv("out")
	if out == "" {
		fatal(fmt.Errorf("out is not set"))
	}
	args := []string{"--format=png", "--output=" + out}
	if *width != "" {
		args = append(args, "--width="+*width)
	}
	if *height != "" {
		args = append(args, "--height="+*height)
	}
	args = append(args, *input)
	cmd := exec.Command(rsvgConvertBin, args...)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	if err := cmd.Run(); err != nil {
		fatal(err)
	}
}

func fatal(err error) {
	fmt.Fprintf(os.Stderr, "svg-render: %v\n", err)
	os.Exit(1)
}
