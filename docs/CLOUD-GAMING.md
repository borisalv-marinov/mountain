# Cloud gaming on Mountain

Cloud gaming is the first gaming route for the burner PC (Ryzen 3 3rd gen, RX 570): the game runs on a server, the PC only decodes video.
So what matters is **video decode** (hardware if possible) and **network**, not the GPU's 3D power.

What ships (all from this repo, nothing added by hand):

| Service | How it runs on Mountain | Status |
|---|---|---|
| Xbox Cloud Gaming | Start menu entry `mountain-xboxcloud` (a Microsoft Edge web app, https://www.xbox.com/play) | shipped, opens in the VM (vm-test "Start apps" rows); streaming itself **untested** |
| GeForce NOW | **Browser route only**: `mountain-geforcenow` (Edge web app, https://play.geforcenow.com). In the VM the site answers (HTTP 302). No native app is shipped: no Flathub ID for it is proven, so nothing is guessed. | shipped as web app; streaming **untested** |
| Boosteroid | Start menu entry `mountain-boosteroid` (Edge web app, https://cloud.boosteroid.com) | shipped; streaming **untested** |
| Moonlight (streams from your own PC with Sunshine/GameStream, or a LAN host) | Flatpak `com.moonlight_stream.Moonlight`, installed at first boot with the other default Flatpaks | added in this branch; the ID is checked by `tests/check-flathub-ids.sh` in the CI lint job (see "Proof" below); streaming **untested** |
| Steam Link / Steam Remote Play | **UNVERIFIED**: not shipped, not tested. Steam itself ships on Bazzite; whether Steam Remote Play (client or host) works on this image is to be recorded on the burner day, not assumed. | unknown |

**Proof of the Moonlight ID.** This session's network cannot reach flathub.org (the proxy refuses it), so the ID could not be checked from here.
It is proven only if the CI job `Lint` (step `bash tests/check-flathub-ids.sh`, which asks `https://flathub.org/api/v2/appstream/<id>` for every ID in
`recipes/*.yml`) is green on the commit that added it. If that step fails for `com.moonlight_stream.Moonlight`, the line was removed again.

## What each service needs from the PC
- **Decode:** the stream is H.264 (all services) or H.265/HEVC (Moonlight, some services). *From the plan, not verified here:* GeForce NOW's AV1 needs a newer GPU than the RX 570, so it should be left on H.264/H.265. On an RX 570 (Polaris) VA-API usually lists H.264 and HEVC decode; **which codecs Polaris really lists is recorded by `vainfo` on the burner day**, not assumed.
- **Browser services run Edge in X11 mode.** `mountain-webapp` starts Edge with `--ozone-platform=x11` (see `tests/check-image.sh`), so web-app streams go through XWayland. Whether that costs smoothness or hardware decode is one of the things the burner day checks (compare with Moonlight, which is a native Flatpak).
- **Network:** wired or 5 GHz Wi-Fi. The Mbit/s each service wants is on its own help page (not looked up here); note the stream's own bitrate readout on the burner day.

## Exact checks on the burner day (record the result, do not judge in advance)
1. `vainfo` (the burner report has it under `DECODE`): write down which of H264, HEVC, VP9, AV1 decode are listed.
2. For each service you will use (Xbox Cloud, GeForce NOW in the browser, Moonlight if a host exists): one **1080p60 stream for 10 minutes**.
3. During the stream, note: latency **by feel** (menus and aiming), **dropped frames** from the client's own statistics (Moonlight: its performance overlay (shortcut from memory, check its settings page); GeForce NOW / Xbox: their stream-stats panel), any stutter when the taskbar or a notification appears.
4. Run `mountain-burner-report` right after the stream (the `CRASHES` and `JOURNAL_ERRORS` sections show what broke during it).
5. Repeat on plain Bazzite first (control), then on Mountain (`docs/BURNER-DAY.md`), so the difference is Mountain's, not the network's.

Not covered here: hardware-decode proof in the VM (it has no GPU), GeForce NOW's native app, Steam Link.
