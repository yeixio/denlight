package plugin

import "testing"

// Plugins built with the SDK from before the rename export matinee_*.
func TestABIPrefix(t *testing.T) {
	for _, c := range []struct {
		exports []string
		want    string
	}{
		{[]string{"lusoria_malloc", "lusoria_handle"}, "lusoria_"},
		{[]string{"matinee_malloc", "matinee_handle"}, "matinee_"},
		{nil, "lusoria_"},
	} {
		got := abiPrefix(func(name string) bool {
			for _, e := range c.exports {
				if e == name {
					return true
				}
			}
			return false
		})
		if got != c.want {
			t.Errorf("exports %v: prefix %q, want %q", c.exports, got, c.want)
		}
	}
}
