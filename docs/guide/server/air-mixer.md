---
title: Air-Mixer
description: Play your music on every speaker in the house with Air-Mixer, and use a TV or a phone with Denlight open as one of Air-Mixer's speakers.
since: v0.2.3
sidebar:
  order: 9
---

[Air-Mixer](https://github.com/yeixio/air-mixer) is a small self-hosted server that puts every speaker you own behind one app: AirPlay speakers, the computer it runs on, and more. Connect it to Denlight and the two work together both ways:

- **Denlight plays on Air-Mixer's speakers.** Each Denlight input you add in Air-Mixer shows up in Denlight as a player, like a TV or a phone, and in [Home Assistant](/docs/server/home-assistant/) as a media player. Start an album on it and Air-Mixer plays it on whichever speakers its routes send it to: the kitchen, the patio, or all of them at once.
- **Denlight players become Air-Mixer speakers.** A TV, phone or browser with Denlight open can be one of Air-Mixer's outputs. Anything Air-Mixer plays, such as an iPhone playing to it over AirPlay, comes out of that TV too.

## Setting it up

You need a Denlight admin account and Air-Mixer on the same network as Denlight.

1. **Point Air-Mixer at Denlight.** In Air-Mixer's web page, scroll to **Denlight**, type the address you open Denlight at, such as `http://192.168.1.20:7171`, and click **Save**.
2. **Sign in.** Click **Sign in**. Air-Mixer shows a code and a link to your server's **/link** page. Open it as an admin, check that it says **Air-Mixer**, and click **Sign in**. Air-Mixer carries on by itself, and appears under **Settings → You → Your devices**, where you can sign it out.

## Playing Denlight on Air-Mixer's speakers

1. In Air-Mixer, add an **input server** with the protocol **Denlight** and a name, such as _Whole house_.
2. Add a **route** from it to the speakers you want.
3. In Denlight, the new player is there with the others.<!-- since: v0.2.15 --> Start a song in the web player, press **Play on** in the music player (the screen with waves, next to the volume) and pick it: the song carries on from the same place on Air-Mixer's speakers, and the browser pauses.<!-- /since --> Home Assistant, and anything else that controls Denlight players, can start music on it too.

The player takes play, pause, seek, stop, previous, next and volume. A song goes on to the next song of its album when it ends, and Denlight remembers where you were in audiobooks and podcasts, as on any other player.

Denlight sends Air-Mixer the audio ready to play, so every file Denlight plays works, whatever its format: FLAC, MP3, AAC, Opus, a podcast episode or a radio station.

## Using a Denlight player as a speaker

1. Open Denlight on the TV, phone or browser you want to use. It has to be open to show up.
2. In Air-Mixer, click **Add Client**, then **Discover Devices**. Denlight players are listed with the AirPlay speakers. Pick one and click **Add Client**.
3. Add it to a route.

Air-Mixer adds a radio station named **Air-Mixer · _the speaker's name_** to your first music library and starts it on the player. You can play that station yourself on any player too. If the TV is switched off, Air-Mixer starts the station again when the TV comes back with Denlight open.

A few things to know:

- **There's a delay.** Players buffer a few seconds of a station, so a Denlight player plays a little after Air-Mixer's AirPlay speakers. It's fine for background music, not for a party in two rooms at once.
- **Denlight has to reach Air-Mixer.** Denlight fetches the station from Air-Mixer's web port (9001). Air-Mixer gives Denlight its own address on your network; if that's wrong, for example when Air-Mixer runs in Docker or Kubernetes, set `AIRMIXER_SERVER_PUBLIC_URL` to the address Denlight should use, such as `http://192.168.1.10:9001`.
- **Only admins** can add a station on the home network. Air-Mixer is signed in as the admin who approved it.

## For developers

Air-Mixer uses Denlight's public API, so anything else can do the same:

- `GET /api/items/{id}/audio?startMs=` sends an item's audio as an endless WAV of 16-bit stereo at 44.1 kHz, for speakers that play what they're sent without decoding it.
- `POST /api/stations` with `"home": true` lets an admin add a station on the home network. Denlight otherwise only fetches stations from the internet. A station that streams WAV plays to players as AAC.
- Players come and go through `/api/clients`, as described in [Remote control](https://github.com/yeixio/denlight/blob/main/docs/remote-control.md).
