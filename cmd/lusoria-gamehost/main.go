// Command lusoria-gamehost runs beside Steam and lets Lusoria play its
// games: see internal/gamehost. Every flag can also be set by an
// environment variable, named in its help.
package main

import (
	"cmp"
	"flag"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"strconv"
	"time"

	"github.com/yeixio/lusoria/internal/envvar"
	"github.com/yeixio/lusoria/internal/gamehost"
)

func env(name, def string) string { return cmp.Or(envvar.Get(name), def) }

func main() {
	home, _ := os.UserHomeDir()
	listen := flag.String("listen", env("LUSORIA_GAMEHOST_LISTEN", ":7174"), "address to serve Lusoria on (LUSORIA_GAMEHOST_LISTEN)")
	token := flag.String("token", env("LUSORIA_GAMEHOST_TOKEN", ""), "token Lusoria must send (LUSORIA_GAMEHOST_TOKEN)")
	steamHome := flag.String("home", env("LUSORIA_GAMEHOST_HOME", home), "the home folder Steam keeps its files in (LUSORIA_GAMEHOST_HOME)")
	display := flag.String("display", env("DISPLAY", ":0"), "X display the games show on (DISPLAY)")
	ffmpeg := flag.String("ffmpeg", env("LUSORIA_GAMEHOST_FFMPEG", "ffmpeg"), "FFmpeg (LUSORIA_GAMEHOST_FFMPEG)")
	vaapi := flag.String("vaapi", env("LUSORIA_GAMEHOST_VAAPI", "/dev/dri/renderD128"), "GPU render node to encode on; empty encodes on the CPU (LUSORIA_GAMEHOST_VAAPI)")
	audio := flag.String("audio", env("LUSORIA_GAMEHOST_AUDIO", ""), "PulseAudio source to capture; empty is the default output's monitor (LUSORIA_GAMEHOST_AUDIO)")
	steam := flag.String("steam", env("LUSORIA_GAMEHOST_STEAM", "steam"), "Steam's command (LUSORIA_GAMEHOST_STEAM)")
	desktop := flag.String("desktop", env("LUSORIA_GAMEHOST_DESKTOP", ""), "address of a web page showing this computer's screen, such as http://127.0.0.1:8083, for admins to sign in to Steam through Lusoria (LUSORIA_GAMEHOST_DESKTOP)")
	tv := flag.Bool("tv-mode", env("LUSORIA_GAMEHOST_TV_MODE", "") == "true", "keep Steam in Big Picture when a player leaves, for a computer that only runs Steam (LUSORIA_GAMEHOST_TV_MODE=true)")
	bitrate, _ := strconv.Atoi(env("LUSORIA_GAMEHOST_BITRATE", "20"))
	flag.IntVar(&bitrate, "bitrate", bitrate, "picture bitrate in megabits a second (LUSORIA_GAMEHOST_BITRATE)")
	flag.Parse()

	log := slog.New(slog.NewTextHandler(os.Stderr, nil))
	if *vaapi != "" {
		if _, err := os.Stat(*vaapi); err != nil {
			log.Warn("no GPU to encode on; encoding on the CPU", "device", *vaapi)
			*vaapi = ""
		}
	}
	if *token == "" {
		log.Warn("no token set: anyone on the network can start games here")
	}
	h := &gamehost.Host{SteamHome: *steamHome, Token: *token, Display: *display, FFmpeg: *ffmpeg, VAAPI: *vaapi,
		AudioSource: *audio, Bitrate: bitrate, Steam: *steam, Desktop: *desktop, TVMode: *tv, Log: log}
	log.Info("game host ready", "listen", *listen, "home", *steamHome, "display", *display, "gpu", *vaapi, "desktop", *desktop, "tv_mode", *tv)
	srv := &http.Server{Addr: *listen, Handler: h.Handler(), ReadHeaderTimeout: 10 * time.Second}
	if err := srv.ListenAndServe(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
