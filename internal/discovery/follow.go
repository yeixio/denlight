package discovery

import (
	"context"
	"log/slog"
	"net"
	"net/http"
	"strconv"
	"time"
)

// Follow announces a only while serving reports that this host serves
// Denlight, asking again every interval. The Helm chart runs an announcer
// like this on every node, so only the node the server is on answers the
// apps. When Kubernetes moves the server to another node, the old node
// stops announcing and the new one starts, and the apps aren't sent to an
// address nothing listens on anymore.
func Follow(ctx context.Context, a Announcement, log *slog.Logger, serving func(context.Context) bool, every time.Duration) error {
	var servers []shutdowner
	shutdown := func() {
		for _, s := range servers {
			s.Shutdown()
		}
		servers = nil
	}
	defer shutdown()
	tick := time.NewTicker(every)
	defer tick.Stop()
	for {
		on := serving(ctx)
		switch {
		case on && servers == nil:
			// Under the old service type too, or apps from before the
			// rename don't find the server.
			s, err := registerAll(instanceName(a), a, homeInterfaces())
			if err != nil {
				log.Warn("can't announce on the local network yet; trying again", "err", err, "retry_in", every)
				break
			}
			servers = s
			log.Info("announcing on the local network: the server is on this node", "name", instanceName(a), "port", a.Port, "url", a.URL)
		case !on && servers != nil:
			shutdown()
			log.Info("stopped announcing: the server isn't on this node anymore", "port", a.Port)
		}
		select {
		case <-ctx.Done():
			return nil
		case <-tick.C:
		}
	}
}

// HomeServing reports whether Denlight answers its health check on port at
// one of this host's home network addresses, which is where the apps
// connect when they're told this host serves the home network.
func HomeServing(port int) func(context.Context) bool {
	return func(ctx context.Context) bool {
		return servingAt(ctx, homeAddresses(), port)
	}
}

// servingAt reports whether GET /healthz answers 200 at any of the hosts on
// port.
func servingAt(ctx context.Context, hosts []string, port int) bool {
	client := &http.Client{Timeout: 2 * time.Second}
	for _, h := range hosts {
		req, err := http.NewRequestWithContext(ctx, http.MethodGet, "http://"+net.JoinHostPort(h, strconv.Itoa(port))+"/healthz", nil)
		if err != nil {
			continue
		}
		resp, err := client.Do(req)
		if err != nil {
			continue
		}
		resp.Body.Close()
		if resp.StatusCode == http.StatusOK {
			return true
		}
	}
	return false
}

// homeAddresses lists the IPv4 addresses of the interfaces facing the home
// network.
func homeAddresses() []string {
	var out []string
	for _, i := range homeInterfaces() {
		addrs, err := i.Addrs()
		if err != nil {
			continue
		}
		for _, a := range addrs {
			if n, ok := a.(*net.IPNet); ok && n.IP.To4() != nil && !n.IP.IsLoopback() {
				out = append(out, n.IP.String())
			}
		}
	}
	return out
}
