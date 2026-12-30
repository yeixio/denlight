// Package envvar reads the server's settings from the environment under
// either of the project's names: DENLIGHT_* first, then the older MATINEE_*.
// Installs set up before the rename keep their settings without changes.
package envvar

import (
	"os"
	"sort"
	"strings"
	"sync"
)

const (
	// Prefix is the current name settings are read under.
	Prefix = "DENLIGHT_"
	// OldPrefix is the name settings had before the rename. It's still
	// read, after Prefix.
	OldPrefix = "MATINEE_"
)

var (
	mu   sync.Mutex
	used = map[string]bool{} // old names a setting was read under
)

// Names is the setting's name under the current prefix, then the old one.
// key is either name, such as DENLIGHT_ADDR or MATINEE_ADDR; any other key
// is returned alone.
func Names(key string) []string {
	suffix, ok := strings.CutPrefix(key, Prefix)
	if !ok {
		suffix, ok = strings.CutPrefix(key, OldPrefix)
	}
	if !ok {
		return []string{key}
	}
	return []string{Prefix + suffix, OldPrefix + suffix}
}

// Lookup is os.LookupEnv for a setting under either name. A setting set to
// "" counts as not set, and a name set to "" doesn't hide the other.
func Lookup(key string) (string, bool) {
	names := Names(key)
	for i, name := range names {
		if v, ok := os.LookupEnv(name); ok && v != "" {
			if i > 0 {
				mu.Lock()
				used[name] = true
				mu.Unlock()
			}
			return v, true
		}
	}
	return "", false
}

// Get is the setting under either name, or "".
func Get(key string) string {
	v, _ := Lookup(key)
	return v
}

// Or is the setting under either name, or def when neither is set.
func Or(key, def string) string {
	if v, ok := Lookup(key); ok {
		return v
	}
	return def
}

// OldNamesUsed lists the settings read so far under their old MATINEE_*
// names, so the server can suggest the new ones.
func OldNamesUsed() []string {
	mu.Lock()
	defer mu.Unlock()
	out := make([]string, 0, len(used))
	for name := range used {
		out = append(out, name)
	}
	sort.Strings(out)
	return out
}
