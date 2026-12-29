package main

import (
	"path/filepath"
	"testing"
)

func TestSafeJoin(t *testing.T) {
	root := t.TempDir()
	got, err := safeJoin(root, "lib/firmware/edid/DP-2.bin")
	if err != nil {
		t.Fatal(err)
	}
	want := filepath.Join(root, "lib/firmware/edid/DP-2.bin")
	if got != want {
		t.Fatalf("safeJoin = %q, want %q", got, want)
	}
	for _, bad := range []string{"/etc/passwd", "../escape", "a/../../escape"} {
		if _, err := safeJoin(root, bad); err == nil {
			t.Fatalf("safeJoin accepted %q", bad)
		}
	}
}
