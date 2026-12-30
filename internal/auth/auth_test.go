package auth

import (
	"net/http"
	"net/http/httptest"
	"testing"
)

// Sessions from before the rename keep working: the old cookie is read too.
func TestTokenReadsOldCookie(t *testing.T) {
	r := httptest.NewRequest("GET", "/", nil)
	r.AddCookie(&http.Cookie{Name: OldCookieName, Value: "old"})
	if got := Token(r); got != "old" {
		t.Fatalf("Token = %q, want old", got)
	}
	r.AddCookie(&http.Cookie{Name: CookieName, Value: "new"})
	if got := Token(r); got != "new" {
		t.Fatalf("with both cookies, Token = %q, want new", got)
	}
}
