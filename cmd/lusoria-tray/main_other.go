//go:build !windows

// Command lusoria-tray is the Windows app that runs the Lusoria server from
// the notification area. On Linux and macOS, run the server itself.
package main

import (
	"fmt"
	"os"
)

func main() {
	fmt.Fprintln(os.Stderr, "lusoria-tray runs on Windows; run the lusoria server here instead")
	os.Exit(1)
}
