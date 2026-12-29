package main

import "testing"

func TestMetricLine(t *testing.T) {
	lines := []string{
		"  Float compute: 22523.0 GFLOPS",
		"  glmark2 Score: 11562",
	}
	if got := metricLine(lines, "glmark2 Score"); got != "11562" {
		t.Fatalf("got %q, want 11562", got)
	}
	if got := metricLine(lines, "missing"); got != "0" {
		t.Fatalf("got %q, want 0", got)
	}
}
