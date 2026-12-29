package main

import (
	"bytes"
	"testing"
)

func TestParseHexBytes(t *testing.T) {
	got, err := parseHexBytes([]byte("0x00 0x7f ff\n"))
	if err != nil {
		t.Fatal(err)
	}
	want := []byte{0x00, 0x7f, 0xff}
	if !bytes.Equal(got, want) {
		t.Fatalf("got %v, want %v", got, want)
	}
	if _, err := parseHexBytes([]byte("not-hex")); err == nil {
		t.Fatal("parseHexBytes accepted invalid input")
	}
}

func TestBusNumber(t *testing.T) {
	if got := busNumber("/dev/i2c-5"); got != "5" {
		t.Fatalf("got %q, want 5", got)
	}
	if got := busNumber("i2c-7"); got != "7" {
		t.Fatalf("got %q, want 7", got)
	}
}
