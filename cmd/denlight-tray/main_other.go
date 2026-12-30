//go:build !windows

// Command denlight-tray is the Windows app that runs the Denlight server from
// the notification area. On Linux and macOS, run the server itself.
package main

import (
	"fmt"
	"os"
)

func main() {
	fmt.Fprintln(os.Stderr, "denlight-tray runs on Windows; run the denlight server here instead")
	os.Exit(1)
}
