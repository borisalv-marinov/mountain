# Gaming-readiness week: design

Date: 2026-12-15. Branch: `mountain-rework`. Approach A approved by the owner in chat ("Yeah, I agree").

## Intent
In one week the owner installs Mountain on a burner PC and tests gaming and cloud gaming. No hardware is available before then, only the QEMU VM (no GPU). Goal: **the first boot on the burner PC goes well, and every fault found there is cheap to diagnose and fix.** Not a promise that games run well: nothing GPU-related can be proven in the VM.

The owner's three pillars: (1) speed + structural integrity (fast, reliable, stable), (2) looks and smooth animations, (3) gaming performance (most important).

## Burner PC (given by the owner 2026-12-15)
Ryzen 3 3rd gen (4 cores / 8 threads, Zen 2 assumed), Radeon RX 570 (Polaris), 16 GB DDR4. Consequences:
- **AMD, not NVIDIA:** standard `mountain` image, Mesa/RADV/radeonsi, Wayland is fine. The NVIDIA image and its unproven risks are out of scope for this machine.
- **Only 4 cores:** background services and desktop overhead matter more than on a big CPU. The soak and baseline tests guard idle CPU and RAM. `scx_loader` (LAVD) is already on, which suits few cores.
- **Polaris video decode (web, dated, verify with `vainfo`):** H.264 and H.265 hardware decode likely; VP9 and AV1 hardware decode likely missing, so AV1 is software decoded (dav1d). Cloud gaming services use H.264/H.265, which is the good case. GeForce NOW has no AV1 on Linux anyway.
- **Cloud gaming path on this PC:** Moonlight (VA-API), GeForce NOW via browser (the native app may not be on Flathub, and its Polaris support is unconfirmed), Xbox Cloud via Edge (Edge hardware decode on Linux is often off by default: check).
- **Blur cost:** Polaris is a real GPU, so glass should be affordable at 1080p. Measure, don't assume.
- RX 570 VRAM (4 or 8 GB) is unknown; ask the owner when testing.

## Goals
- G1 Stability proven by a soak test that fails on any new crash, session restart or leak.
- G2 The update source cannot change under the owner during the week (pin Bazzite).
- G3 Nothing Mountain adds (download gate, Active Protection, services) can break a game launch. Tested.
- G4 Gaming stack present and configured in the image, checked by a test.
- G5 One burner-PC report script + checklist, with plain Bazzite as the control.
- G6 Display and animation settings chosen from evidence, with a one-command switch to compare (lite mode).

## Non-goals
Guardian daemon (Phase 4), installer/ISO (on hold by owner), new languages/features, security-gap fixes #1-#7, #61-#88 except where they touch gaming, NVIDIA image work before the GPU is known.

## Anti-goals
Claiming "gaming ready" from VM results. Adding tweaks without measuring (e.g. `mitigations=off`, custom kernel). Breaking the owner's rule "tearing must not be possible" (`AllowTearing=false` stays).

## Research findings that shape this
Web (community reports, not official; status of each not verified):
- Plasma 6.7.x reports FPS drops 60 to 30 (6.7.0/6.7.1) and long stutters on Bazzite 44 / Plasma 6.7.3; an Intel-iGPU 6.7 regression blames blur. Bazzite stable (Oct 2026) ships Plasma 6.7.5, kernel 7.2.x. Mountain follows `stable` (item #72), so its Plasma can change mid-week.
- KWin blur is among the most expensive effects; KDE disables it by default on Intel. Mountain forces `blurEnabled=true` and `BlurStrength=12`.
- Wayland VRR/tearing: they interact. With tearing off, games are forced to vsync. VRR bugs exist per GPU (AMD RDNA4, Intel Arc).
- NVIDIA + KDE Wayland: plasmashell file-descriptor leak (sync_file) with explicit sync, desktop freezes in older drivers. Bazzite uses negativo17 drivers.
- GeForce NOW native Linux app is a Flatpak (left beta 13 Aug 2026); NVIDIA still asks for an Xorg session on GeForce GPUs; no AV1 on Linux; needs Vulkan Video H.264/H.265. Moonlight Flatpak runs on Wayland; hardware decode can fail on the KDE runtime (AppImage worked in one report).
- Bazzite: sleep/wake and black-screen reports on 44 (AMD dGPU blank screen, wake failures).
- Wine/Proton can slow badly under kernel split-lock detection (Arch Wiki). Fix is a kernel argument that is a tradeoff: verify Bazzite's kernel first, do not add blindly.

Repo (how Mountain works today):
- Bazzite `stable` base, moving (`recipes/recipe.yml:7`). `scx_loader` (LAVD scheduler) already enabled. `mountain-gamemode` only switches the power profile (checks every 5 s); it does not wrap games.
- Heroic and Edge ship; Steam, gamescope come from Bazzite. Moonlight and GeForce NOW do not ship.
- No `tests/perf/`, no soak test; `tests/test-gamemode.sh` exists. The VM suite is `tests/vm/` (crashes, hwsim, uxcheck).
- The installer is on hold, so the burner PC must get Mountain by rebasing plain Bazzite (`bootc switch`). Item #68: that first switch has no signature check by default.
- v7.7 download gate (branch `v77-gate`) blocks programs from Downloads; Wine aborts on them (#85). Unknown: where Heroic/Lutris/Steam put games and whether the gate touches them.

## Approaches (owner chose A)
A. Gaming-readiness week: only what the VM can prove and what blocks gaming. Chosen.
B. Continue Guardian/UI plan: nothing for gaming this week. Rejected.
C. Strip Mountain to a skin on Bazzite: safest, throws away work. Kept as fallback: if Mountain fails the burner PC checks and plain Bazzite passes, we bisect Mountain's layers.

## Constraints
VM only until burner day; no real boot/disk changes; `tests/prepush.sh` before commits; one commit per task; no subagents.

## Left to the builder
Exact thresholds (set from the Task 1 baseline), exact Flathub IDs (verify with `tests/check-flathub-ids.sh`), BlueBuild digest-pin syntax (verify with Context7).
