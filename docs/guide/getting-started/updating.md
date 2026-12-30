---
title: Updating and backups
description: Keep Denlight up to date, see which version you run, and back up what matters.
sidebar:
  order: 6
---

## Which version am I running?

The bottom of **Settings** shows the server's version, such as `Denlight server v0.1.0 · API v1`. Each release has notes under **Release notes** in this guide and on [GitHub](https://github.com/yeixio/denlight/releases).

## Updating

| How you installed | How to update |
| --- | --- |
| Docker | `docker pull ghcr.io/yeixio/denlight:latest`, then recreate the container |
| apt | `sudo apt-get update && sudo apt-get upgrade` |
| dnf | `sudo dnf upgrade denlight` |
| Homebrew | `brew upgrade denlight && brew services restart denlight` |
| Mac app | It offers each new version by itself; **Check for updates** in its menu looks now |
| Helm | `helm upgrade denlight oci://ghcr.io/yeixio/charts/denlight --version <new version> -f my-values.yaml` |

<!-- since: v0.1.8 -->
On Windows, Denlight updates itself from its icon next to the clock. See [Windows](/docs/getting-started/windows/#updates).
<!-- /since -->

Updates move your database forward by themselves on the first start. Going back to an older version after that isn't supported, so take a backup first if you might want to.

<!-- since: v0.2.0 -->
With SQLite (the default), Denlight backs up the database by itself before an update changes it, so you can go back. See [Backups](/docs/server/backups/).
<!-- /since -->

Docker images are tagged by version (`0.1.0`, `0.1`) as well as `latest`, so you can pin a version and move up on your own schedule.

<!-- since: v0.1.4 -->
### Updating while people are watching

You don't need to wait for everyone to finish. When Denlight stops, it first tells every open player that it's restarting, lets requests in flight finish, and only then exits. Players say **The server is restarting**, wait for it, and [pick up where they were](/docs/watching/playing/#when-the-server-restarts-or-updates), so an update is a pause of however long the new version takes to start.

With Helm, the chart replaces the pod by stopping the old one before starting the new one (`strategy: Recreate`), because the home network port, remote access and the volumes it uses all belong to one pod at a time. With the bundled database and Denlight pinned to a node (`nodeSelector` or `affinity`), the chart's setup step pulls the new image onto that node before the old pod stops, which keeps the pause short. If your install uses none of those (`discovery.homePort: 0`, `remoteAccess.enabled: false`, and volumes two pods can mount at once), set `strategy.type: RollingUpdate` so the new pod starts first and the pause is only a few seconds. `shutdown.drainDelaySeconds` and `shutdown.timeoutSeconds` tune how long the old pod keeps serving.

Outside Kubernetes, `DENLIGHT_DRAIN_DELAY` and `DENLIGHT_SHUTDOWN_TIMEOUT` (or `--drain-delay` and `--shutdown-timeout`) do the same.

<!-- /since -->

## What to back up

Everything Denlight knows lives in its data folder (`DENLIGHT_DATA_DIR`):

| Install | Data folder |
| --- | --- |
| Docker | whatever you mounted at `/data` |
| apt, dnf | `/var/lib/denlight` |
| Homebrew | `$(brew --prefix)/var/denlight` |
| Helm | the bundled PostgreSQL database, plus the downloads volume |

<!-- since: v0.2.0 -->
Denlight backs up its SQLite database by itself every day and before each update, and an admin can download or restore a backup from **Settings → Server health → Backups**. See [Backups](/docs/server/backups/). To keep copies off the server too, copy the `backups` folder in the data folder somewhere else.
<!-- /since -->

What matters is the database: accounts, watch history, watch lists, collections and settings. With SQLite (the default) that's `denlight.db` in the data folder; stop Denlight before copying it, or copy it with `sqlite3 denlight.db ".backup backup.db"`. With PostgreSQL, use `pg_dump`.

The image cache and transcode scratch space in the data folder can be skipped; Denlight rebuilds them. Your media files are never changed by Denlight, so back those up however you already do.
