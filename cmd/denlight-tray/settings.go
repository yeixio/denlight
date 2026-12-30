package main

import (
	"bufio"
	"net"
	"os"
	"path/filepath"
	"strings"

	"github.com/yeixio/denlight/internal/envvar"
)

// readEnvFile reads denlight.env: KEY=value lines handed to the server, the
// same settings as the Linux packages' /etc/denlight/denlight.env. Blank lines
// and lines starting with # are skipped. A missing file is no settings.
func readEnvFile(path string) []string {
	f, err := os.Open(path)
	if err != nil {
		return nil
	}
	defer f.Close()
	var env []string
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if line == "" || strings.HasPrefix(line, "#") || !strings.Contains(line, "=") {
			continue
		}
		k, v, _ := strings.Cut(line, "=")
		v = strings.TrimSpace(v)
		if len(v) >= 2 && (v[0] == '"' && v[len(v)-1] == '"' || v[0] == '\'' && v[len(v)-1] == '\'') {
			v = v[1 : len(v)-1]
		}
		env = append(env, strings.TrimSpace(k)+"="+v)
	}
	return env
}

// lookupEnv finds a setting in env, the last one winning as it does for the
// server, under its DENLIGHT_* name or else its older DENLIGHT_* one.
func lookupEnv(env []string, key string) string {
	for _, name := range envvar.Names(key) {
		v := ""
		for _, kv := range env {
			if k, val, _ := strings.Cut(kv, "="); k == name {
				v = val
			}
		}
		if v != "" {
			return v
		}
	}
	return ""
}

// localURL is where this computer reaches a server listening on addr
// (DENLIGHT_ADDR, such as :7171 or 0.0.0.0:8080).
func localURL(addr string) string {
	if addr == "" {
		addr = ":7171"
	}
	host, port, err := net.SplitHostPort(addr)
	if err != nil {
		return "http://localhost:7171"
	}
	if host == "" || host == "0.0.0.0" || host == "::" {
		host = "localhost"
	}
	return "http://" + net.JoinHostPort(host, port)
}

const envFileTemplate = `# Denlight server settings, one KEY=value per line. Quit Denlight from the
# tray icon and open it again after changing them.
# All settings: https://denlight.yeix.io/docs/server/configuration/
#
# DENLIGHT_ADDR=:7171
# DENLIGHT_SERVER_NAME=Denlight
`

func exists(path string) bool {
	_, err := os.Stat(path)
	return err == nil
}

// moveOldDataDir moves the data folder from before the project was renamed
// (%LOCALAPPDATA%\Matinee) to its new place, with its settings file, when
// there's no new folder yet. The database keeps its matinee.db name, which
// the server still opens (config.SQLiteFile).
func moveOldDataDir(old, dir string) {
	if _, err := os.Stat(dir); err == nil {
		return
	}
	if _, err := os.Stat(old); err != nil {
		return
	}
	if err := os.Rename(old, dir); err != nil {
		return
	}
	oldEnv, env := filepath.Join(dir, "matinee.env"), filepath.Join(dir, "denlight.env")
	if _, err := os.Stat(env); os.IsNotExist(err) {
		os.Rename(oldEnv, env)
	}
}
