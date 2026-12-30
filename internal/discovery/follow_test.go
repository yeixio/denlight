package discovery

import (
	"context"
	"errors"
	"log/slog"
	"net"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strconv"
	"sync"
	"sync/atomic"
	"testing"
	"time"
)

// The announcement follows the server: it starts when this node serves
// Denlight, stops when the server leaves, and starts again when it's back.
func TestFollowAnnouncesOnlyWhileServing(t *testing.T) {
	oldReg := register
	t.Cleanup(func() { register = oldReg })

	var mu sync.Mutex
	var live []*fakeServer
	registered := make(chan struct{}, 10)
	failFirst := true
	register = func(string, string, string, int, []string, []net.Interface) (shutdowner, error) {
		mu.Lock()
		defer mu.Unlock()
		if failFirst {
			failFirst = false
			return nil, errors.New("no multicast interface")
		}
		s := &fakeServer{shut: make(chan struct{})}
		live = append(live, s)
		registered <- struct{}{}
		return s, nil
	}

	var serving atomic.Bool
	checks := make(chan struct{}, 100)
	check := func(context.Context) bool {
		checks <- struct{}{}
		return serving.Load()
	}
	waitChecks := func(n int) {
		t.Helper()
		for range n {
			select {
			case <-checks:
			case <-time.After(5 * time.Second):
				t.Fatal("Follow stopped checking")
			}
		}
	}
	wait := func(ch <-chan struct{}, what string) {
		t.Helper()
		select {
		case <-ch:
		case <-time.After(5 * time.Second):
			t.Fatal(what)
		}
	}

	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan error)
	go func() {
		done <- Follow(ctx, Announcement{Port: 7172, Home: true}, slog.New(slog.DiscardHandler), check, time.Millisecond)
	}()

	waitChecks(3)
	mu.Lock()
	if len(live) != 0 {
		t.Fatal("announced while the server is on another node")
	}
	mu.Unlock()

	serving.Store(true) // the first try fails, the next works
	wait(registered, "never announced once the server came to this node")

	serving.Store(false)
	mu.Lock()
	first := live[0]
	mu.Unlock()
	wait(first.shut, "kept announcing after the server left this node")

	serving.Store(true)
	wait(registered, "didn't announce again when the server came back")

	cancel()
	if err := <-done; err != nil {
		t.Fatal(err)
	}
	mu.Lock()
	second := live[1]
	mu.Unlock()
	wait(second.shut, "left the announcement up after stopping")
}

func TestServingAt(t *testing.T) {
	ok := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/healthz" {
			http.NotFound(w, r)
			return
		}
		w.Write([]byte("ok"))
	}))
	defer ok.Close()
	host, port := hostPort(t, ok.URL)

	if !servingAt(context.Background(), []string{"192.0.2.1", host}, port) {
		t.Fatal("missed the server at the second address")
	}

	notDenlight := httptest.NewServer(http.NotFoundHandler())
	defer notDenlight.Close()
	host, port = hostPort(t, notDenlight.URL)
	if servingAt(context.Background(), []string{host}, port) {
		t.Fatal("took a server without /healthz for Denlight")
	}

	closed := httptest.NewServer(http.NotFoundHandler())
	host, port = hostPort(t, closed.URL)
	closed.Close()
	if servingAt(context.Background(), []string{host}, port) {
		t.Fatal("found a server on a closed port")
	}
	if servingAt(context.Background(), nil, port) {
		t.Fatal("found a server with no addresses to ask")
	}
}

func hostPort(t *testing.T, raw string) (string, int) {
	t.Helper()
	u, err := url.Parse(raw)
	if err != nil {
		t.Fatal(err)
	}
	p, err := strconv.Atoi(u.Port())
	if err != nil {
		t.Fatal(err)
	}
	return u.Hostname(), p
}

// A following announcer uses the old service type as well as the new one,
// so apps from before the rename still find the server.
func TestFollowAnnouncesEveryServiceType(t *testing.T) {
	oldReg := register
	t.Cleanup(func() { register = oldReg })

	var mu sync.Mutex
	got := map[string]bool{}
	both := make(chan struct{})
	register = func(_, service, _ string, _ int, _ []string, _ []net.Interface) (shutdowner, error) {
		mu.Lock()
		defer mu.Unlock()
		got[service] = true
		if len(got) == len(services) {
			close(both)
		}
		return &fakeServer{shut: make(chan struct{})}, nil
	}

	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan error)
	go func() {
		done <- Follow(ctx, Announcement{Port: 7172, Home: true}, slog.New(slog.DiscardHandler), func(context.Context) bool { return true }, time.Hour)
	}()
	select {
	case <-both:
	case <-time.After(5 * time.Second):
		mu.Lock()
		defer mu.Unlock()
		t.Fatalf("announced as %v, want %v", got, services)
	}
	cancel()
	if err := <-done; err != nil {
		t.Fatal(err)
	}
}
