---
title: Renamed from Matinee
description: Lusoria used to be called Matinee. What changed, what keeps working, and the few things to do when you update.
since: v0.2.19
sidebar:
  order: 2
---

Lusoria used to be called Matinee. Version 0.2.19 is the first under the new name. It's the same server and the same apps, with your libraries, accounts, watch history and settings as they were.

## What keeps working

- **Your data.** The database, pictures and settings stay where they are. A data folder with `matinee.db` in it keeps using that file.
- **Settings.** Settings named `MATINEE_…` still work. Each also has a `LUSORIA_…` name, such as `LUSORIA_ADDR`, which wins when both are set. The server's log lists any old names it read, so you can change them when it suits you.
- **The apps.** Phones, tablets and TVs update as usual from their stores, and keep their downloads and sign-ins. The app you bought is the same app, with its new name.
- **Finding the server at home.** Servers announce themselves under both names on the home network, so apps that haven't updated yet still find them.
- **Links.** Old links to the guide, and friend links and QR codes already sent, keep working.
- **Remote access.** A Lusoria Connect subscription carries on as it is.
- **Plugins.** Plugins made for Matinee keep loading.

## Updating

### apt and dnf

Install updates as usual (`sudo apt upgrade`, `sudo dnf upgrade`, or **Settings → Updates**). The `matinee` package is replaced by `lusoria`, which moves its data to `/var/lib/lusoria`, copies `/etc/matinee/matinee.env` to `/etc/lusoria/lusoria.env`, and starts `lusoria.service` in place of `matinee.service`. Afterwards, `sudo apt remove matinee` takes away the empty package left behind.

### Homebrew

```sh
brew update
brew upgrade
brew services stop matinee
brew services start lusoria
```

The `matinee` formula is now `lusoria`. Its data moves to `$(brew --prefix)/var/lusoria`, and its settings to `$(brew --prefix)/etc/lusoria/lusoria.env`.

### Docker and Compose

Change the image to `ghcr.io/yeixio/lusoria`. Nothing new is published under `ghcr.io/yeixio/matinee`. Keep the same volumes; nothing else needs to change.

### Helm

The chart is now `oci://ghcr.io/yeixio/charts/lusoria`. For an install made with the old chart, set these values so its Deployment, volumes and bundled database keep their names:

```yaml
nameOverride: matinee
postgresql:
  auth:
    username: matinee
    database: matinee
```

Without them, the upgrade would create new, empty volumes.

### Mac app

**Matinee Server** updates itself into **Lusoria Server**, and moves its data to `~/Library/Application Support/Lusoria Server`. You can rename the app in Applications if it still shows the old name.

### Windows

The Windows app updates itself as usual. The installer replaces Matinee with Lusoria, and the first start moves the data folder to `%LOCALAPPDATA%\Lusoria`.

## Other changes

- Prometheus metrics start with `lusoria_` instead of `matinee_`. Update dashboards and alerts that use the old names. The Helm chart's dashboard and alert rules already have the new names.
- The command is `lusoria` (for example `lusoria database move`), and the helper programs are `lusoria-gamehost`, `lusoria-plugin` and so on.
- The website is [lusoria.yeix.io](https://lusoria.yeix.io) and the source is at [github.com/yeixio/lusoria](https://github.com/yeixio/lusoria).
