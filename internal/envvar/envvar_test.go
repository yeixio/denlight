package envvar

import (
	"slices"
	"testing"
)

func TestLookupPrefersNewName(t *testing.T) {
	t.Setenv("DENLIGHT_TEST_A", "new")
	t.Setenv("MATINEE_TEST_A", "old")
	for _, key := range []string{"DENLIGHT_TEST_A", "MATINEE_TEST_A"} {
		if got := Get(key); got != "new" {
			t.Errorf("Get(%s) = %q, want new", key, got)
		}
	}
}

func TestLookupFallsBackToOldName(t *testing.T) {
	t.Setenv("MATINEE_TEST_B", "old")
	t.Setenv("DENLIGHT_TEST_B", "")
	if got := Get("DENLIGHT_TEST_B"); got != "old" {
		t.Errorf("Get = %q, want old", got)
	}
	if !slices.Contains(OldNamesUsed(), "MATINEE_TEST_B") {
		t.Errorf("OldNamesUsed = %v, want MATINEE_TEST_B in it", OldNamesUsed())
	}
}

func TestOr(t *testing.T) {
	if got := Or("MATINEE_TEST_UNSET", "def"); got != "def" {
		t.Errorf("Or = %q, want def", got)
	}
	t.Setenv("DISPLAY_TEST", "x")
	if got := Get("DISPLAY_TEST"); got != "x" {
		t.Errorf("other names read as is: got %q", got)
	}
}
