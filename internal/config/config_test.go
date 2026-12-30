package config

import "testing"

// Settings are read under LUSORIA_* first, then the older MATINEE_* names.
func TestLoadReadsBothNames(t *testing.T) {
	dir := t.TempDir()
	t.Setenv("MATINEE_DATA_DIR", dir)
	t.Setenv("MATINEE_SERVER_NAME", "Old")
	t.Setenv("LUSORIA_SERVER_NAME", "New")
	c, err := Load(nil)
	if err != nil {
		t.Fatal(err)
	}
	if c.DataDir != dir || c.ServerName != "New" {
		t.Fatalf("data %q name %q", c.DataDir, c.ServerName)
	}
}
