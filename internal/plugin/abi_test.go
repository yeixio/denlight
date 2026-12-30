package plugin

import "testing"

// Plugins built with the SDK from before the rename export lusoria_*.
func TestABIPrefix(t *testing.T) {
	for _, c := range []struct {
		exports []string
		want    string
	}{
		{[]string{"lusoria_malloc", "lusoria_handle"}, "lusoria_"},
		{[]string{"lusoria_malloc", "lusoria_handle"}, "lusoria_"},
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
