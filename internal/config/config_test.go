package config

import (
	"os"
	"path/filepath"
	"testing"
)

// Settings are read under LUSORIA_* first, then the older LUSORIA_* names.
func TestLoadReadsBothNames(t *testing.T) {
	dir := t.TempDir()
	t.Setenv("LUSORIA_DATA_DIR", dir)
	t.Setenv("LUSORIA_SERVER_NAME", "Old")
	t.Setenv("LUSORIA_SERVER_NAME", "New")
	c, err := Load(nil)
	if err != nil {
		t.Fatal(err)
	}
	if c.DataDir != dir || c.ServerName != "New" {
		t.Fatalf("data %q name %q", c.DataDir, c.ServerName)
	}
}

// A data folder from before the rename keeps its matinee.db.
func TestSQLiteFileKeepsOldDatabase(t *testing.T) {
	dir := t.TempDir()
	if got := SQLiteFile(dir); got != filepath.Join(dir, "lusoria.db") {
		t.Fatalf("new folder: %s", got)
	}
	if err := os.WriteFile(filepath.Join(dir, "matinee.db"), nil, 0o600); err != nil {
		t.Fatal(err)
	}
	if got := SQLiteFile(dir); got != filepath.Join(dir, "matinee.db") {
		t.Fatalf("old folder: %s", got)
	}
	if err := os.WriteFile(filepath.Join(dir, "lusoria.db"), nil, 0o600); err != nil {
		t.Fatal(err)
	}
	if got := SQLiteFile(dir); got != filepath.Join(dir, "lusoria.db") {
		t.Fatalf("both: %s", got)
	}
}
