---
title: Install Lusoria
description: Run Lusoria with the Windows installer, the Mac app, Docker, a Debian, Ubuntu or Fedora package, Homebrew, Helm on Kubernetes, or from source.
sidebar:
  order: 1
---

Lusoria runs on Linux, macOS and Windows, on amd64 and arm64 (and armv7 for older NAS boxes and Raspberry Pis). Pick whichever way of installing suits the machine. Every option ends the same way: open `http://<your server>:7171` in a browser and [finish setup](/docs/getting-started/first-run/).

On Unraid, TrueNAS SCALE or ZimaOS, see [Install on a NAS](/docs/getting-started/nas/).

<!-- since: v0.2.1 -->
:::tip[Just want the installer?]
The [Download page](https://lusoria.yeix.io/download/) has the Mac app, the Windows installer and the Linux packages for the newest release, and points out the one for the computer you're on.
:::
<!-- /since -->

<!-- since: v0.1.8 -->
On a Mac, the easiest way is the [Lusoria Server app](/docs/getting-started/mac/): download it, drag it to Applications, and it runs the server from the menu bar with FFmpeg built in and updates itself.

## Windows

Download the installer for [most PCs](https://github.com/yeixio/lusoria/releases/latest/download/Lusoria-Setup-x64.exe) or [Arm PCs](https://github.com/yeixio/lusoria/releases/latest/download/Lusoria-Setup-arm64.exe) and open it. It runs Lusoria from an icon next to the clock, with FFmpeg included. See [Windows](/docs/getting-started/windows/).
<!-- /since -->

## Docker

```sh
docker run -d --name lusoria -p 7171:7171 \
  -v ./data:/data \
  -v /path/to/movies:/media/movies:ro \
  -v /path/to/tv:/media/tv:ro \
  -v /path/to/music:/media/music:ro \
  ghcr.io/yeixio/lusoria:latest
```

- `/data` holds Lusoria's database, its image cache and scratch space for converting video. Keep it on a local disk.
- Mount each media folder read-only under `/media`. You pick these folders in Lusoria later.
- The image includes FFmpeg with every Linux hardware backend. To use a GPU, see [Hardware transcoding](/docs/server/transcoding/).

There's a [`docker-compose.yml`](https://github.com/yeixio/lusoria/blob/main/docker-compose.yml) in the repository if you prefer Compose.

:::tip[Let the apps find the server]
A container on Docker's default bridge network can't announce itself on your home network, so the phone and TV apps won't list it by themselves. Run it with `--network host` (instead of `-p 7171:7171`) and they will. See [Your home network](/docs/server/home-network/).
:::

## Debian and Ubuntu

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://raw.githubusercontent.com/yeixio/lusoria/packages/lusoria.asc | sudo tee /etc/apt/keyrings/lusoria.asc > /dev/null
echo "deb [signed-by=/etc/apt/keyrings/lusoria.asc] https://raw.githubusercontent.com/yeixio/lusoria/packages/apt stable main" | sudo tee /etc/apt/sources.list.d/lusoria.list
sudo apt-get update && sudo apt-get install lusoria
```

## Fedora, RHEL and friends

```sh
sudo curl -fsSL https://raw.githubusercontent.com/yeixio/lusoria/packages/lusoria.repo -o /etc/yum.repos.d/lusoria.repo
sudo dnf install lusoria
```

Fedora's own `ffmpeg-free` satisfies the FFmpeg dependency. On RHEL, Rocky and Alma, enable [EPEL and RPM Fusion](https://rpmfusion.org/Configuration) first.

### What the packages set up

Both packages (amd64 and arm64, plus armhf for apt) install a `lusoria` service that starts right away and on every boot.

| | |
| --- | --- |
| Runs as | the `lusoria` user, which is also in the `render` and `video` groups for hardware transcoding |
| Data | `/var/lib/lusoria` |
| Settings | `/etc/lusoria/lusoria.env`, then `sudo systemctl restart lusoria` |
| Logs | `journalctl -u lusoria` |

If the `lusoria` user can't read a network share, mount the share with that user's permissions or add the user to the share's group.

The repositories and packages are signed with the key "Lusoria packages &lt;hello@yeix.io&gt;", fingerprint `4EE3 3F8C EE07 6BB0 C9A7  C559 21F5 BE9F 726A 2895`.

<!-- since: v0.1.8 -->
## Mac app

[Download Lusoria Server for Mac](https://github.com/yeixio/lusoria/releases/latest/download/Lusoria-Server.dmg) (macOS 13 or later, Apple silicon and Intel), open it and drag **Lusoria Server** to **Applications**. [Lusoria Server for Mac](/docs/getting-started/mac/) walks through the rest.

<!-- /since -->
## macOS and Linux with Homebrew

```sh
brew tap yeixio/lusoria https://github.com/yeixio/lusoria
brew install yeixio/lusoria/lusoria
brew services start lusoria
```

Then open http://localhost:7171. Settings go in `$(brew --prefix)/etc/lusoria/lusoria.env` (then `brew services restart lusoria`), and data lives in `$(brew --prefix)/var/lusoria`.

## Kubernetes

```sh
helm install lusoria oci://ghcr.io/yeixio/charts/lusoria -f my-values.yaml
```

The chart bundles PostgreSQL and generates its password on first install, so there's nothing to set up and it works the same under Argo CD or Flux. Mount your media read-only through `media:` in your values. [Kubernetes](/docs/server/kubernetes/) has the details.

## From source

You need Go 1.26 or newer, Node 22 with pnpm, and FFmpeg.

```sh
git clone https://github.com/yeixio/lusoria
cd lusoria
make run    # builds the web player and the server, then serves on :7171
```

## Next

[Create the admin account and add your libraries](/docs/getting-started/first-run/).
