# Burner-PC day: Bazzite control vs Mountain

PC: Ryzen 3 (3rd gen), RX 570, 16 GB DDR4. Goal: numbers for plain Bazzite and for Mountain, taken the same way, so the difference is Mountain's.
Everything here was written without access to that PC. Each command says how far it was checked. **"Not verified in VM" means exactly that: nobody
has run it yet. Read those lines twice before you press Enter.**

## Before the day (on another PC)
1. Put on a USB stick: `files/system/usr/libexec/mountain-burner-report` (one standalone file, runs on plain Bazzite too) and this file.
2. Have a plain **Bazzite** installer USB ready (last resort for step 5 and the control in step 1).
3. Back up anything on the burner PC you want to keep. Installing Bazzite wipes the chosen disk.
4. Check the Mountain image you want exists: the branch build `ghcr.io/borisalv-marinov/mountain:br-mountain-rework-45` was in the registry with a cosign signature
   tag on 2026-12-16 (checked through the registry API; the digest moves with each build). `:latest` is the `main` build and does **not** contain this week's work.

## 1. Control: plain Bazzite
Install plain Bazzite (the KDE, AMD/Intel variant), update it, reboot. Then, in this order, with the report **last** so its journal and crash sections cover the session:
1. Play one game for about 10 minutes (Steam). Note the game and settings.
2. Open https://testufo.com (frame-skipping and tearing tests) in the browser for a minute; write down what you see.
3. Suspend and wake once.
4. Plug in a controller; confirm it works in Steam.
5. A cloud stream for 10 minutes at 1080p60 (`docs/CLOUD-GAMING.md`): note latency by feel and dropped frames from the client's stats.
6. Optional but wanted: one MangoHud log of the game for 2 minutes. *The exact variable names are from memory, check MangoHud's own documentation:* `MANGOHUD=1 MANGOHUD_CONFIG="output_folder=$HOME/mango,log_duration=120,autostart_log=1"` in the game's Steam launch options (`... %command%`). Average FPS and 1 % low come from the log's summary.
7. `bash mountain-burner-report --out ~/bazzite-control.txt`
8. `bash mountain-burner-report --animation-probe --seconds 30 --out ~/bazzite-control-probe.txt` (Bazzite has no lite-mode profiles: one run, "current").
   Copy both files to the USB stick.

## 2. Switch to Mountain
**Not verified in VM: the rebase from plain Bazzite itself.** What the VM has rows for (all on a Mountain image; I did **not** run those parts this week, so check the last full vm-test before relying on them): signature enforcement
(`bootc upgrade --check` accepts the signed image, refuses an unsigned one under Mountain's name), `mountain-signed-origin` rewriting an unverified origin to a signature-enforced one
after a reboot, and Mountain's "go back to the previous version" after an update.
Command source: the README's own rebase commands, with the branch tag instead of `latest`.

```
rpm-ostree rebase ostree-unverified-registry:ghcr.io/borisalv-marinov/mountain:br-mountain-rework-45
systemctl reboot
```
- **The first switch is unsigned, and that is a risk the owner accepts knowingly.** A plain Bazzite has no Mountain signing policy yet, so nothing checks that the first image really comes from this repository (the known first-switch gap, #68). If the owner does not want to accept it, use the signed path below (the second command) from the start, if it works on the day; if it refuses, stop (see below). It downloads several GB.
- **The `br-` tag is a moving branch build, not a release.** It changes with every push to `mountain-rework`, so what you pull on the day can differ from what was tested, and by 2026-12-22 it will have moved unless the owner stops pushing. Best: point at the build of the final pushed head and say which head that is (the last green bluebuild run for that commit). `latest` is the main-branch build and is a different thing.
- **On the day, record the digest you actually pulled:** after the reboot run `rpm-ostree status` and copy the `Digest:` and version lines into a note next to `~/mountain.txt` (and do the same on plain Bazzite for the control files), so each report can be matched to the exact build later.
- After the reboot, check: `rpm-ostree status`. Mountain's `mountain-signed-origin.service` should have turned the origin into `ostree-image-signed:docker://ghcr.io/borisalv-marinov/mountain:...` (the VM has a row for this, but there the origin came from `bootc switch`; **not verified in VM: after a rebase from plain Bazzite**).
- If it still says `ostree-unverified-registry`, run the README's second step: `rpm-ostree rebase ostree-image-signed:docker://ghcr.io/borisalv-marinov/mountain:br-mountain-rework-45` then `systemctl reboot`. **Not verified in VM with a `br-` tag** (the VM checked `:latest` only). If it refuses with a signature error: stop, do not force it, keep the control system, tell the owner.
- The plan said `bootc switch`; the README uses `rpm-ostree rebase`; both ought to do the same job, only the README form is the owner's documented one. **Not verified in VM: `bootc switch` from plain Bazzite.**
- Unknown, so check before you start: free disk space for a second system image, and whether Secure Boot is on (**not verified**).

## 3. Same steps on Mountain
Repeat step 1 exactly (same game, same settings, same stream). Then:
1. `mountain-burner-report --out ~/mountain.txt`
2. `mountain-burner-report --animation-probe --profiles --seconds 30 --out ~/mountain-probe.txt` — runs the probe under `mountain-lite-mode --force on`, `snappy`, `off` and puts your own settings back afterwards (put-back checked with fake tools and in the VM; **not verified on real hardware**).
3. MangoHud log of the same game under each profile: run `mountain-lite-mode --force on|snappy|off`, wait 3 seconds, play the same 2 minutes.
   Afterwards `mountain-lite-mode --force off` returns to the shipped look.
4. The Overview call used by the probe (`kglobalaccel /component/kwin invokeShortcut Overview`) was checked in the VM (vm-test part `probe`, run 49729024024: accepted, screen changed); on a real GPU it is untested. If `overview_toggles=0` in the probe line, the call did not work on this PC and only the window open/close part measured anything.

## 4. Compare
`diff -u bazzite-control.txt mountain.txt | less`, then fill this table by hand:

| Item | Bazzite | Mountain on | Mountain snappy | Mountain off |
|---|---|---|---|---|
| Game average FPS / 1 % low | | | | |
| Probe: GPU busy avg / max | | | | |
| Probe: kwin CPU avg / max | | | | |
| Probe: total CPU avg / max | | | | |
| Idle RAM (PERF section) | | | | |
| Boot seconds (PERF section) | | | | |
| Cloud stream: dropped frames, latency by feel | | | | |

Do not read `KWIN_CPU_PCT` in PERF as a measurement of the animation work: it is a lifetime average.

## 5. Roll back
- Mountain's own way: Settings > Security > "Go back to the previous version" (runs `rpm-ostree rollback`; vm-test part `rollback` has rows for it, not run by me this week), or by hand `rpm-ostree rollback` then `systemctl reboot`. **Not verified in VM on real hardware.**
- From the boot menu: pick the previous deployment (plain Bazzite) when the boot entries are shown. **Not verified: how to show the menu on this PC** (on many PCs hold or tap Shift or Esc at power-on).
- Last resort: boot the plain Bazzite USB and reinstall.
- Greenboot is on: a Mountain boot that fails its health checks repeatedly should roll back by itself (vm-test part `greenboot` tests it with a forced failing marker; not run by me this week; **not verified on real hardware**).

## Burner checklist: things nobody has verified (write the result next to each)
- [ ] Rebase from plain Bazzite works, origin ends up signature-enforced (section 2).
- [ ] `vainfo`: which of H264, HEVC, VP9, AV1 decode Polaris lists (the report's DECODE section).
- [ ] Driver in use is `amdgpu`, Vulkan is RADV (the report's GPU section).
- [ ] Adaptive Sync / VRR: is it Automatic in Settings > Display? Config key believed to be `vrrPolicy` in `kwinoutputconfig.json`, **not verified**, so Mountain sets nothing. Read the `kscreen-doctor -o` line in the report.
- [ ] Blur and animation profiles: does `--force on` visibly stop animating, and what do the probe numbers say? Pick the default from the table (plan rule: glass stays on until you decide).
- [ ] `scx_loader` (the scheduler) helps or not: only "active" is checked, not frame times.
- [ ] Steam launches a game; Wine/Proton games start (`reaper` wrapper survives Active Protection scans: untested).
- [ ] Controller, sleep/wake, testufo, a 10-minute cloud stream on both systems.
- [ ] Moonlight: open it. The message "No functioning hardware accelerated video decoder was detected" must **not** appear. In the VM it always does (no decoder there; the VM screen check expects it), so on the RX 570 it is the quick sign that video decoding works. If it appears, decoding is not working: read the report's DECODE section. Streaming itself is untested.
- [ ] File Explorer helper crash (B1): browse a folder of pictures in File Explorer, then run `coredumpctl list kioworker`. The VM shows 11-45 crashes of the thumbnail worker per run; if the count is 0 on the burner PC the VM is the cause, if not it is real (KDE's own bug, not fixed).
- [ ] Steam Link / Steam Remote Play: unknown on this image (`docs/CLOUD-GAMING.md`).
- [ ] The `mountain-nvidia` image has had **zero** gaming-stack rows (every row UNTESTED). The burner PC is AMD, so this does not block the day.
- [ ] The report contains journal errors and crash lists: read it before sharing it.
