package plugin

import "testing"

// Plugins built with the SDK from before the rename export denlight_*.
func TestABIPrefix(t *testing.T) {
	for _, c := range []struct {
		exports []string
		want    string
	}{
		{[]string{"denlight_malloc", "denlight_handle"}, "denlight_"},
		{[]string{"denlight_malloc", "denlight_handle"}, "denlight_"},
		{nil, "denlight_"},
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
