# Gaming-readiness week Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (inline; the owner forbids subagents). Steps use checkbox (`- [ ]`) syntax.

**Goal:** In 7 days, make Mountain fast, stable and gaming-safe as far as a GPU-less VM can prove, and hand the owner a kit to test the burner PC.

**Architecture:** Measure first (baseline + soak), freeze what can drift (Bazzite pin), prove Mountain's own layers do not break games, check the gaming stack by test, then ship one report script and a plain-Bazzite-vs-Mountain checklist.

**Tech Stack:** bash, Python 3 (stdlib), BlueBuild YAML, QEMU VM tests in `tests/vm/`, GitHub Actions (`vm-test.yml`).

**Spec:** `docs/superpowers/specs/2026-12-15-gaming-readiness-design.md`

## Global Constraints
- Branch `mountain-rework`; never touch `main`; no force-push; no merge.
- VM only. Nothing touches the owner's real boot setup, disks or partitions.
- `AllowTearing=false` stays (owner rule).
- No `mitigations=off`, no custom kernel, no new kernel args without a measured gain and the owner's yes.
- Run `tests/prepush.sh` before each commit; one commit per task; commit messages end with the attribution line from the session.
- Never say "gaming ready" from VM results; each report names what is untested.
- Update `PROBLEMS-AND-BUGS.md` (item states, with proof) and `PROGRESS.md` after each task.

## How the executor works (safety protocol)
Read this before every task. It exists because earlier runs lost track and broke the UI through backend changes.

1. **Start point.** Before Task 0: `git tag pre-gaming-week` on the current commit (rollback = `git reset --hard` is never used; instead `git revert` the task commit). Work only on `mountain-rework`.
2. **One source of truth.** The plan file and `PROGRESS.md`. At the start of every task, and after any `/clear` or context compaction: read that task, read `PROGRESS.md`, run `git status`. At the end: tick the checkbox, write "Current step" in `PROGRESS.md`.
3. **Scope fence.** Each task lists its Files. Before committing run `git diff --stat`; any file not in the task's list means stop: either revert it, or add it to the plan with a one-line reason first. No refactors, renames or deletions this week. No edits on branch `v77-gate`.
4. **UI-backend contract (the "lost UI function" rule).** The QML pages call `mountain-*` scripts and read their output. Before changing a script, list its callers with `grep -rn "<name>" files tests` and keep its command line and output format unchanged (add, never change or remove). After changing it run: its own test, `tests/check-qml-syntax.sh`, and `tests/test-ui-backend-contract.sh` (Task 0). If a change would alter output the UI reads, stop and ask the owner.
5. **Test-first, one task at a time.** Failing test, then the change, then pass. `tests/prepush.sh` before every commit. A red row blocks the next task. The full VM suite runs at the end of each day, and its screenshots are looked at for the pages the day touched.
6. **Stop rules.** Two failed fixes on one problem: stop, write what was learned in `PROGRESS.md`, tell the owner. Anything not in this plan (new idea, new bug): add one line to `PROBLEMS-AND-BUGS.md` and carry on with the plan.
7. **Never weaken a check to get green.** No deleting, skipping or loosening a test, threshold or allowlist entry to pass. If a check looks wrong, write why in `PROGRESS.md` and ask. Baselines (`thresholds.env`, `known-crashes.txt`) are recorded only from a run where every other row was green.
8. **Keep the map fresh.** After code changes run `graphify update .`. Mark anything not run as untested in the report; never say "done" without the command output (`superpowers:verification-before-completion`).

## Review Focus
- Game library on a second disk or non-default path (Steam/Heroic): must not be treated as Downloads by the gate.
- Game started while Active Protection is scanning: no stall or kill.
- Sleep then wake during a game: Game Mode returns the power profile to the user's value.
- Controller plugged in before Steam starts: udev rules already present.
- Burner PC is AMD (RX 570, 4C/8T): `mountain-gpu-check` must say "nothing to do" and never offer the NVIDIA image; `lspci -k` must show `amdgpu` in use.
- Hardware decode may be missing for VP9/AV1 on Polaris: video must still play (software fallback) without freezing the 4-core CPU or the desktop.
- Edge (Xbox Cloud) with hardware decode off: stream must still start; record the setting.

## Day map
The owner will game AND work on this PC, so snappy desktop + smooth animations + no game stutter all count. The VM has no GPU, so smoothness itself cannot be measured here: this week prepares safe changes and the means to measure on the real PC. Tiers, in order of value:

- **MUST (days 1-5):** Task 4 (games vs gate and Active Protection), Task 7 (background work pauses while gaming), Task 3 (pin), Task 1 (baseline), Task 6 (lite switch + display checks), Task 9 (kit with smoothness probes), Task 10.
- **SHOULD:** Task 0 (contract check, quick), Task 5 (stack test), Task 2 (soak; the 4-hour run goes in the background from day 1).
- **COULD, cut first if time runs out:** Task 8 beyond adding Moonlight.

Day map: D1 Tasks 0, 1, start the Task 2 soak. D2 Tasks 4, 7. D3 Tasks 3, 5. D4 Task 6. D5 Tasks 9, 8. D6 Task 10 and the full VM suite. D7 buffer and handoff.

**After burner day** there is a tuning loop (see Task 9): the kit's A/B profiles tell us what to change; expect a second short round. This plan does not promise final animation tuning; it makes the first real measurement possible and safe.

---

### Task 0: UI-backend contract check
**Files:** Create `tests/test-ui-backend-contract.sh`, `docs/UI-BACKEND-CONTRACT.md` (generated); Modify `tests/prepush.sh` (call it).
**Interfaces:** Produces the table "QML file -> `mountain-*` commands it runs -> test that covers it". Consumed by every later task via protocol rule 4.
- [ ] Write the test: for every `mountain-*` name found in `files/**/*.qml` (and `.desktop`, `.service`), assert the executable exists in `files/system/usr/libexec/` or `/usr/bin` listings, and that at least one file in `tests/` mentions it. Run it: it lists today's gaps; record them (do not fix them this task).
- [ ] Generate `docs/UI-BACKEND-CONTRACT.md` from the same scan (table only, regenerated by `tests/test-ui-backend-contract.sh --write`).
- [ ] Add to `tests/prepush.sh`. Commit.

### Task 1: Performance baseline
**Files:** Create `tests/perf/baseline.sh`, `tests/perf/thresholds.env`; Modify `.github/workflows/vm-test.yml` (call it).
**Interfaces:** Produces `tests/perf/baseline.sh` printing `KEY=value` lines (`BOOT_S`, `IDLE_RAM_MB`, `SERVICES_ACTIVE`, `KWIN_CPU_PCT`, `PLASMASHELL_RSS_MB`) and exit 1 when any exceeds `thresholds.env`.
- [ ] Write `tests/perf/test-baseline-parse.sh`: feed canned `systemd-analyze`/`free` output, assert the parsed `BOOT_S` and `IDLE_RAM_MB`; run, expect FAIL.
- [ ] Implement the script (`systemd-analyze time`, `free -m`, `systemctl list-units --state=active --no-legend | wc -l`, `ps` for kwin_wayland and plasmashell). Test passes.
- [ ] Add a "work day" row: start Edge, VS Code, Discord and Vesktop together (`tests/vm/start-apps.sh`), record `WORK_RAM_MB` and whether swap or zram is in use (`swapon --show`); Bazzite is expected to ship zram, but this repo does not configure it, so record, do not add.
- [ ] Run once in the VM; copy the numbers into `thresholds.env` as limit = measured x 1.15 (first run records; it fails only on regression). Note: VM has no GPU, so RAM and CPU are inflated (#11); thresholds guard regressions, not the 500 MB goal.
- [ ] Commit.

### Task 2: Soak and stability test (#57, #77)
**Files:** Create `tests/vm/soak.sh`; Modify `tests/vm/crashes.sh` (new crashes of the Explorer helper must fail, known ones counted but capped).
**Interfaces:** `tests/vm/soak.sh [cycles=300]` exit 0 only if all asserts hold.
- [ ] Asserts: `plasmashell` and `kwin_wayland` PIDs identical before and after; `coredumpctl list --since` shows no entry outside an allowlist file `tests/vm/known-crashes.txt` and the allowlisted count does not exceed its recorded cap; `ls /proc/$(pidof plasmashell)/fd | wc -l` grows by at most 50 over the run (catches the sync_file leak class); `free -m` used grows by at most 150 MB.
- [ ] Loop body: open and close each app from `tests/vm/start-apps.sh` via `closeall.sh`; every 50 cycles lock then unlock the screen.
- [ ] Test the asserts themselves with a fake `coredumpctl` (`MOUNTAIN_COREDUMPCTL`) returning one unknown crash: expect FAIL; known crash only: expect PASS.
- [ ] Run a 300-cycle pass in the VM, then one 4-hour pass with `cycles=3000` in the background. Record results in `PROBLEMS-AND-BUGS.md` #57.
- [ ] Commit.

### Task 3: Pin Bazzite (#72)
**Files:** Modify `recipes/recipe.yml`, `recipes/recipe-nvidia.yml`; Create `docs/BASE-PIN.md`.
**Interfaces:** `image-version` becomes a pinned tag or digest of the Bazzite image that passed the full VM suite.
- [ ] Look up BlueBuild's current pin syntax with Context7 first; write what it says into `docs/BASE-PIN.md`.
- [ ] Pick the pin: the image the latest green `vm-test.yml` run built on (record its Plasma and kernel versions; Plasma 6.7.x has FPS-regression reports, so also record whether it is 6.7.0/6.7.1, which we avoid).
- [ ] Add a static check in `tests/check-image-static.sh`: both recipes must contain a pin, not `stable`. Expect FAIL before, PASS after.
- [ ] Build in CI; the VM suite must stay green. Commit. Weekly bump stays off until after burner day.

### Task 4: Mountain must not break games (#85, #1, review focus)
**Files:** Create `tests/vm/games-vs-gate.sh`; Modify the gate's allow rules only if the test shows a real block.
**Interfaces:** Consumes the v7.7 gate (branch `v77-gate`) and Active Protection. Produces PASS/FAIL per launcher.
- [ ] First find, by reading `mountain-gate` and each launcher's default install paths (Steam `~/.local/share/Steam`, Heroic `~/Games/Heroic`, Lutris `~/Games`), which paths count as "from Downloads". Record in the test header.
- [ ] Test rows: a harmless ELF in each launcher path runs; the same file in `~/Downloads` is refused; a Wine `.exe` in `~/Games` starts (needs Wine in the image, else mark untested); Steam's `reaper SteamLaunch` wrapper is not killed by Active Protection during a scan of its folder.
- [ ] Found in `files/system/usr/libexec/mountain-protect` (`skip()`): Active Protection already ignores `*/steamapps/*`, `*/compatdata/*`, `*/shadercache/*`, but not Heroic or Lutris folders (`~/Games`). Add a failing row: a file written under `~/Games/x/` is not scanned; then extend `skip()` by that pattern. Downloads stays never-skipped.
- [ ] Fix only what fails, smallest change, with its own failing row first.
- [ ] Commit.

### Task 5: Gaming stack by test
**Files:** Create `tests/test-gaming-stack.sh`.
**Interfaces:** Consumes the built image/VM. Prints one `PASS|FAIL <item>` per check; `UNTESTED <item>` where the VM has no GPU.
- [ ] Rows: `steam`, `gamescope`, `mangohud`, `gamemoderun` present (`command -v`); `steam-devices` udev rules present (controllers); `vulkaninfo --summary` and `vainfo` run (software ok in VM); `ffmpeg -decoders` lists `libdav1d` and `h264`; Heroic Flatpak installed; `scx_loader.service` active; `mountain-gamemode.service` active in a user session; `nvidia-smi` present only on the NVIDIA image.
- [ ] Expect FAIL on any missing piece first; for each missing one decide add vs document by checking Bazzite docs (do not rebuild what Bazzite ships). Record the answer in `docs/HARDWARE.md`.
- [ ] Verify the kernel's split-lock behaviour (`cat /proc/cmdline`, Arch Wiki note); record only, do not add the karg.
- [ ] Commit.

### Task 6: Display and animation settings from evidence
**Files:** Modify `files/system/etc/xdg/kwinrc` only if evidence demands; Create `tests/vm/display-config.sh`.
**Interfaces:** Consumes `mountain-lite-mode on|off` (existing, `tests/test-lite-mode.sh`).
- [ ] VM rows: session is Wayland; `AllowTearing=false`; atomic modesetting shown by KWin `supportInformation`; blur and lite mode both toggle without a `kwin_wayland` restart (PID check).
- [ ] Correction found while reviewing: `mountain-lite-mode` is automatic only (software rendering or under 4 GB RAM) and runs once per account; it has no manual switch. Add `--force on|off` (new flag only; the existing no-argument behaviour stays). `on` = blur and contrast effects off + `AnimationDurationFactor=0`, `off` = blur on + the shipped `0.75`. Failing rows first, in `tests/test-lite-mode.sh`. Animations are already 0.75 (`kdeglobals`); do not change that without burner-day data.
- [ ] Add a third profile `--force snappy`: blur off, animations kept at 0.75 (the likely best trade for gaming plus work). Same tests.
- [ ] Decide blur default by written rule: keep glass on; the burner kit (Task 9) measures GPU busy and CPU with the three profiles on the real GPU, and the owner picks after.
- [ ] Set Adaptive Sync to Automatic for new users only if it is not already; check where kscreen stores it and add a migration row to `tests/test-user-setup.sh`. If unsure of the config key, leave it and list it in the burner checklist.
- [ ] Commit.

### Task 7: Game Mode pauses Mountain's background work (the real stutter risk on 4 cores)
**Files:** Modify `files/system/usr/libexec/mountain-gamemode`, `tests/test-gamemode.sh`, and the scripts run by `mountain-snapshot.timer`, `mountain-app-updates.timer`, `mountain-virus-definitions-auto.timer` (find them with grep; each gets one early-exit line, no CLI or output change).
**Interfaces:** Produces the flag file `$XDG_RUNTIME_DIR/mountain-playing`, created when `mountain-gamemode watch` sees a game and removed in `restore()`. Consumers: the three timer scripts exit 0 when it exists (the timer fires again later). System-level timers (`rpm-ostreed-automatic`) are not touched this week.
- [ ] Failing rows: with the flag present each timer script exits 0 without doing work; without it, behaviour is unchanged (existing tests stay green). Flag is removed when the game ends and when the watcher restarts after a crash or wake.
- [ ] Sleep/wake row: saved power mode exists and the watcher restarts: the user's mode is restored (this is `restore()` on start; if it already passes keep it as a regression row).
- [ ] Row: `performance` is never left set when no game has run for 10 s (`MOUNTAIN_GAMEMODE_ONCE`).
- [ ] Do not add a gamemoded wrapper (YAGNI): record only whether Steam launches through Bazzite's own.
- [ ] Commit.

### Task 8: Cloud gaming
**Files:** Modify `recipes/common.yml` (flatpaks), `tests/check-flathub-ids.sh` input; Create `docs/CLOUD-GAMING.md`.
- [ ] Add Moonlight (`com.moonlight_stream.Moonlight`); run `tests/check-flathub-ids.sh` to prove the ID exists. Edge already ships for Xbox Cloud. Steam Link: record how it runs on Bazzite (do not guess).
- [ ] GeForce NOW: the GPU is AMD, so the Xorg warning does not apply. One report says the native app is not on Flathub; check `tests/check-flathub-ids.sh` for an ID, and if none exists, ship nothing and document the browser route (Edge, already shipped). Polaris support for the native app is unconfirmed: the burner day tests it, not this week.
- [ ] `docs/CLOUD-GAMING.md`: per service, what it needs (H.264/H.265 hardware decode, no AV1 for GeForce NOW), the exact check on burner day (`vainfo` lists H264/HEVC decode, a stream test at 1080p60 for 10 minutes, note latency by feel and dropped frames in the client stats).
- [ ] Commit.

### Task 9: Burner-PC kit
**Files:** Create `files/system/usr/libexec/mountain-burner-report`, `docs/BURNER-DAY.md`, `tests/test-burner-report.sh`.
**Interfaces:** `mountain-burner-report [--out FILE]` writes one text file to `~/Desktop` (default), no network, nothing private beyond logs; prints where it saved.
- [ ] Test: run with fake commands (`MOUNTAIN_*` overrides, as other scripts do); assert the file has the sections `SESSION`, `KWIN`, `GPU`, `DECODE`, `POWER`, `CRASHES`, `JOURNAL_ERRORS`, `PERF`.
- [ ] Content: the section 5 command from `PROBLEMS-AND-BUGS.md`, plus `lspci -k` (driver in use must be `amdgpu`), `vainfo` (record which of H264, HEVC, VP9, AV1 decode are listed on Polaris), `vulkaninfo --summary` (RADV), `powerprofilesctl get`, GPU busy once (`radeontop`/`intel_gpu_top`/`nvidia-smi` if present), `tests/perf/baseline.sh` output, VRR state from `kscreen-doctor -o`.
- [ ] Smoothness probes (the only objective numbers we can get): a mode `--animation-probe` that, for 30 s, toggles Overview (KWin D-Bus call, exact name verified in the VM) and opens/closes one window in a loop while sampling `/sys/class/drm/card*/device/gpu_busy_percent` (amdgpu), `kwin_wayland` CPU%, and total CPU per second; it prints averages and peaks. Run it under the three profiles (`mountain-lite-mode --force on|snappy|off`) and record the table in the report. Games: one MangoHud log (`MANGOHUD_LOG`) for 2 minutes of one game under each profile (average FPS, 1% low). Cloud: Moonlight or browser stream stats for 10 minutes.
- [ ] `docs/BURNER-DAY.md` order: (1) install plain Bazzite, run the report, play one game, testufo, sleep/wake once, controller, cloud stream; save as `bazzite-control.txt`. (2) rebase to Mountain (`bootc switch`, with signature check on; #68 warns the first switch is unchecked, so use the signed-origin path and write the exact command in the doc after verifying it in the VM). (3) repeat identical steps, save `mountain.txt`. (4) diff the two. (5) rollback: previous deployment from the boot menu; a plain-Bazzite USB as last resort.
- [ ] Commit.

### Task 10: Full run and handoff
- [ ] Push the branch; run the full VM suite in CI. Read every failing row; fix or list in `PROBLEMS-AND-BUGS.md` with state.
- [ ] Update `PROBLEMS-AND-BUGS.md` (#57, #72 and others touched, with run IDs as proof), `PROGRESS.md`, and `MOUNTAIN-STATUS.html`.
- [ ] Write `docs/BURNER-HANDOFF.md`: what passed, what is untested (all GPU items), what to do first on the burner PC.
- [ ] Commit.

## Self-review
- Spec coverage: G1 Task 2; G2 Task 3; G3 Tasks 4 and 7; G4 Task 5; G5 Task 9; G6 Task 6; cloud gaming Task 8; handoff Task 10.
- Open at write time (not verified): BlueBuild pin syntax, GeForce NOW Flathub ID, where Heroic/Lutris install games, Adaptive Sync config key, whether the v7.7 gate is on the branch that will ship.
- Risk: the week is VM-only; Tasks 4 and 6 depend on `v77-gate`, which is not merged here. If it is not in `mountain-rework`, Task 4 first tests the branch it lives on, and the owner decides whether the gate ships for burner day.
