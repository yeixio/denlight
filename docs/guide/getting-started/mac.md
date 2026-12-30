---
title: Denlight Server for Mac
description: Run Denlight on a Mac with the menu-bar app. Download it, add folders and network shares, keep it running, and update it.
since: v0.1.8
sidebar:
  order: 1
---

**Denlight Server** is a Mac app that runs the whole Denlight server from your menu bar. FFmpeg comes inside it, so there's nothing else to install: download it, open it, and your Mac is a media server for every phone, tablet and TV in the house.

It needs macOS 13 Ventura or later and runs on Apple silicon and Intel Macs.

## Install

1. [Download Denlight Server](https://github.com/yeixio/denlight/releases/latest/download/Denlight-Server.dmg).
2. Open the disk image and drag **Denlight Server** to **Applications**.
3. Open it from Applications. A ticket appears in the menu bar and the server starts.

The app is signed and notarized by Apple, so it opens like any other app you download.

![The Denlight Server menu: the server is running, with Open Denlight, Restart, Stop, Show log, Getting started, Settings and Check for updates](../images/mac-menu.webp)

## Getting started

The first time it opens, Denlight Server shows **Getting started**:

![Getting started: create your account, add folders on this Mac, add a network share, watch everywhere](../images/mac-welcome.webp)

1. **Create your account.** **Open Denlight** opens the server in your browser, where you [make the admin account](/docs/getting-started/first-run/).
2. **Add folders on this Mac.** In Denlight, go to **Settings → Libraries** and pick a folder, such as **Movies** in your home folder, or a drive under `/Volumes`. The first time Denlight reads a folder in your home folder or on another drive, macOS asks whether **Denlight Server** may: choose **Allow**. If you said no by mistake, turn it back on in **System Settings → Privacy & Security → Files and Folders** under Denlight Server.
3. **Add a network share.** If your films live on a NAS, type the share's address, such as `smb://nas.local/Movies`, and press **Connect**. macOS asks for the share's user and password once (tick **Remember this password in my keychain**). The share then appears under `/Volumes`, and you add it in Denlight like any other folder. Denlight Server connects its shares again every time it starts, so they're there after a restart.
4. **Watch everywhere.** The Denlight apps find this Mac on your home network by themselves. When macOS asks whether Denlight Server may find devices on your local network, choose **Allow**.

You can open Getting started again from the menu at any time.

## The menu

| | |
| --- | --- |
| **Open Denlight** | Opens the server in your browser. |
| **Other devices** | The address other devices on your network can type in, such as `http://192.168.1.20:7171`. |
| **Restart**, **Stop**, **Start server** | Control the server. Quitting Denlight Server stops it too, after letting players know it's going away. |
| **Show log** | Opens the server's log in Console. |
| **Settings** | The server's name and port, open at login, keeping the Mac awake, updates and network shares. |
| **Check for updates** | Looks for a new version now. |

If the server stops on its own, Denlight Server starts it again. If it keeps stopping, the menu says why and the log has the details.

## Settings

![Denlight Server's settings](../images/mac-settings.webp)

- **Server name** is the name the apps show for this server. **Port** is where it listens, `7171` unless you change it. Restart the server after changing either.
- **Open Denlight Server when you log in** adds it to your login items, so the server comes back after the Mac restarts. To start the Mac itself after a power cut, turn on **Start up automatically after a power failure** in System Settings → Energy, where your Mac has it.
- **Keep this Mac awake while the server runs** stops the Mac from going to sleep by itself, so nobody's film stops halfway. The screen can still turn off. It's on unless you turn it off.
- **Network shares** lists the shares that are connected again at every start. Remove one you no longer use.
- **Show data folder** opens `~/Library/Application Support/Denlight Server`, which holds Denlight's database and images. [Back it up](/docs/getting-started/updating/#what-to-back-up) like any other install's data folder.
- **Edit advanced settings** opens `denlight.env` in that folder. Any setting from the [settings reference](/docs/server/configuration/) goes there, one per line, such as `DENLIGHT_TMDB_KEY=your-key`. Restart the server afterwards.

## Updates

Denlight Server checks for new versions by itself and offers to install them. Each one includes the matching server and FFmpeg, and players [wait through the restart](/docs/watching/playing/#when-the-server-restarts-or-updates). Turn automatic checks off in Settings, or check now from the menu.

## Moving from Homebrew

If you ran Denlight with Homebrew before, stop that one first, because only one server can use port 7171 (Denlight Server says **Another Denlight is using port 7171** otherwise):

```sh
brew services stop denlight
```

To keep your library, accounts and watch history, quit Denlight Server, copy the Homebrew data folder over, and open it again:

```sh
cp -R "$(brew --prefix)/var/denlight/" ~/Library/Application\ Support/Denlight\ Server/
```

Then `brew uninstall denlight` if you like.

## Hardware transcoding

When a device can't play a file as it is, Denlight converts it with the Mac's own video hardware (VideoToolbox), which it finds by itself. **Settings → Streaming → Transcoding** in Denlight shows it in use. See [Hardware transcoding](/docs/server/transcoding/).
