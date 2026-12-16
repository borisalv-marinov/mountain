# PROGRESS (mountain-rework)

After /clear: read this file and docs/SKILLS-PLAYBOOK.md, then continue. Branch: `mountain-rework` (cut from v76-iso, 2026-12-09).

## Current step
**2026-12-15 override:** owner switched to a 1-week gaming-readiness push (burner PC test in ~7 days, VM only until then). Plan: docs/superpowers/plans/2026-12-15-gaming-readiness.md, spec beside it in specs/. Guardian (Phase 4) parked. Next: Task 1 (perf baseline). Plan awaits owner review.

**Gaming week phase 2 (2026-12-15):** Task 4 (590f0ee: static rows, gate UNTESTED, skip() change not needed) and Task 7 (879de0d: playing flag + ExecCondition on the 3 timer services). Push NOT done: a push of this branch builds and publishes an image (build.yml). Next: Phase 3 (Task 3, Task 5) after the lead decides about CI.

**Gaming week, phase D (2026-12-16, executor 2):** final head 943aa56. FULL vm-test (no parts named; gui, apps, taskmgr, security, attack, hardware, startapps, redraw, session, rollback, greenboot, stack, display, probe) run 49828729900 GREEN: 503 PASS, 135 INFO, 0 FAIL, 3 UNTESTED (vainfo on a virtual GPU, Adaptive Sync key, blur/animation cost on a real GPU). `soak perf` run 49828755882 GREEN: 300 cycles, no restart/crash; idle BOOT_S=19 IDLE_RAM_MB=1491 SERVICES=236 within thresholds.conf. bluebuild 943aa56 green on both images (Test Image both). Findings fixed this phase: (1) the perf row inside part apps measured after the UI workout, so it now has its own limits (thresholds-workout.conf, two samples x 1.15 = 2423 MB RAM, 1117 MB plasmashell; third sample 2043/909 MB passes); the fresh-idle gate stays in part perf. (2) 'User-view checks' failed in both earlier full runs (missed at first): Moonlight's shot is light only because of its own 'no hardware accelerated video decoder' message box in the VM; the rule now requires that warning (and BURNER-DAY says it must NOT appear on the RX 570). A first fix (sharing kdeglobals with Flatpaks) changed nothing and was reverted. OPEN DEFECT B1: kioworker (File Explorer helper) crashes 30/45/35 times per full run (core dumps are off in the VM, no stack readable); not fixed, no cap set (known-crashes.txt). Boot time 16-28 s over the week: record-only. Not run locally (container-only failures): test-mountain-ai, test-taskmanager, test-windows-boot (CI Lint runs these and passes), test-protect-daemon (not run in CI: not proven in CI). Opus not used.

**Gaming week, phase D follow-up (2026-12-16):** kioworker ceiling set to 52 in tests/vm/known-crashes.txt (regression ceiling = 45 x 1.15, NOT an acceptance; 53 turns 'no program crashed' red, checked locally). Cause trace (part gui alone, run 49860423463, 11 crashes, row green under the ceiling): the crashing worker is Dolphin's THUMBNAIL worker (`kioworker .../kf6/kio/thumbnail.so thumbnail`), SIGSEGV SEGV_MAPERR / general protection fault, package kf6-kio-core 6.32.0-1.fc45; every kernel line is at offset d2a07 of the same library file (a second site 58573b in a bigger one), fault addresses are garbage like ff / b9 / 0x655300666f08. This matches the Nov register B1 analysis (d2a07 = libKF6KIOCore +0xd2a07, frame genericsig_handler during exit: QApplication teardown -> QFontconfigDatabase -> FcConfigEnsure, a signal lands mid-teardown and KIO's handler reads freed state; KDE's own code). NO new stack trace could be printed: the VM keeps Storage=none and systemd-coredump logged no trace for it; I did not change that (the 'core dumps off' security row depends on it). Verdict on VM-only vs real: nothing in it needs a GPU (thumbnail worker exit path, fontconfig teardown), so it is probably NOT VM-only, but the real PC shows no crash count; UNPROVEN until test day (burner PC: `coredumpctl list kioworker` after browsing a folder of pictures in File Explorer). Not fixed (owner decides). INFO row text fixed (apps run 49860476076 green, row now shows the post-workout limits). bluebuild 4c59835 green on both images. Opus not used.

**Gaming week, phase C (2026-12-16, executor 2):** Task 8: Moonlight (`com.moonlight_stream.Moonlight`) added to the default Flatpaks in recipes/common.yml; flathub.org is blocked from the executor's network, so the ID was proven by CI: bluebuild run 49693995086 Lint log `OK: com.moonlight_stream.Moonlight` (tests/check-flathub-ids.sh). The VM first-boot list, check-image and the stack test now include it (streaming/launch itself UNTESTED). GeForce NOW = browser route only (no native ID proven, nothing shipped); Steam Link/Remote Play UNVERIFIED, not shipped. docs/CLOUD-GAMING.md. Task 9: `mountain-burner-report` (standalone; sections SESSION KWIN GPU DECODE POWER CRASHES JOURNAL_ERRORS PERF; `--animation-probe [--seconds N] [--profiles]`), tests/test-burner-report.sh (fake commands, 50+ checks incl. the CPU maths on moving counters, lint job), vm-test part `probe` (checks the Overview call `kglobalaccel /component/kwin invokeShortcut Overview` really changes the screen and runs the report + a 3-profile probe in the VM), docs/BURNER-DAY.md (order, commands with their verification state in bold, checklist). The owner's PROBLEMS-AND-BUGS.md is not in this checkout, so the plan's 'section 5 command' was replaced by the sections above. Opus not used. **VM proof (vm-test `probe`, run 49729024024, green):** the Overview call is accepted and the screen changes (mean difference 0.28 > 0.02); the report has all 9 sections; three profile probes ran with real windows (`windows=2`) and no program crashed. **What the VM cannot say:** it has no real GPU, so `gpu_busy` is n/a and KWin CPU was about the same in all three profiles (on 82.0 %, snappy 77.5 %, off 82.5 % of one core, noise) - the profile comparison happens on the burner PC. Four bugs of mine found and fixed on the way (the script never reached the VM: sparse checkout; a comment read as part of the checkout path; the probe counted a window although the app died on start; a helper left behind by the app kept the caller waiting for an hour - reproduced by a new test row first).

**Gaming week, phase B (2026-12-16, executor 2):** Task 5: `tests/test-gaming-stack.sh` (+ fake-command self-test, lint job) and vm-test part `stack`; first run 49675818244 (image from d543cc2) gave 12 PASS, 2 FAIL that were test mistakes: `gamemoderun` (Bazzite removes gamemode on purpose: now INFO, documented in docs/HARDWARE.md) and `vainfo` (a VM has a virtio render node but no VA-API: a virtual GPU is UNTESTED). Re-run of the fixed script (run 49688272543, green): 11 PASS, 2 INFO (gamemoderun, split-lock), 1 UNTESTED (vainfo, virtual GPU), 0 FAIL. NOT tested: the `mountain-nvidia` image (all rows), VA-API/Vulkan on the real RX 570, Steam launching a game. Split-lock recorded only (kernel.split_lock_mitigate=0, no cmdline argument). Task 6: `mountain-lite-mode --force on|snappy|off` (on = blur+contrast off, animations 0; snappy = blur+contrast off, animations shipped; off = the three keys deleted so /etc/xdg decides; --force ignores the once-per-account mark and the hardware check and writes the mark with the profile name so the automatic run never undoes it); failing rows first (20 red) in tests/test-lite-mode.sh, now 38 ok. `tests/vm/display-config.sh` + part `display`: run 49682818127 on the image with --force: 11 rows PASS (Wayland, AllowTearing false, atomic modesetting, each profile's values, KWin pid unchanged for each profile and both glass toggles), 2 UNTESTED (Adaptive Sync: config key kwinoutputconfig.json vrrPolicy NOT verified, so not set; GPU cost of blur/animations: burner PC). Work-day row proven in run 49675429685: 4/4 apps, WORK_RAM_MB=2868, SWAP_USED_MB=1042, ZRAM=1. BOOT_S and KWIN_CPU_PCT limits are WARN_ (record-only) until a second measurement (reviewer decision); the 2nd perf run measured BOOT_S=18, IDLE_RAM_MB=1488, PLASMASHELL_RSS_MB=584, another run's systemd-analyze said 23.8 s, so boot time is noisy.

**Gaming week, phase A close-out (2026-12-15, executor 2):** vm-test run 49661544538 (`perf startapps soak`, 300 cycles, head 19818c7, job 152961209839, ~80 min) = SUCCESS. Base: Plasma 6.8.4, kernel 7.3.6-ogc4.1.fc45, Kinoite 45.20261207. Idle: BOOT_S=17 (systemd-analyze 16.7 s: 1.1 kernel + 2.4 initrd + 13.2 userspace), IDLE_RAM_MB=1496/1489 (two samples), SERVICES_ACTIVE=236, KWIN_CPU_PCT=8.9 (lifetime average), PLASMASHELL_RSS_MB=583. Soak: 300 cycles over 49 apps, shell/KWin pids unchanged, plasmashell fds 83->91 (limit +50), used RAM 2059->1610 MB (limit +150), no crash (kioworker 0, Edge zypak none, dmesg 0). `tests/perf/thresholds.conf` now holds MAX_* = measured x 1.15. Known-crash caps stay `-`: this run had 0 of each and does not include the `gui` part where they occur. BUG found: work-day row read 0/4 apps running (WORK_RAM_MB=1103 < idle, meaningless) because work-day.sh started apps with a bare `&` (no display environment); fixed to start them through `systemd-run --user` and to name missing apps; NOT yet re-run in CI. Not measured: work-day numbers, swap 685 MB at that point.

**Task 3 (2026-12-15, pushed in 19818c7):** cb98024 pins both recipes to `stable-45.20261207` (the tag whose digests match what green bluebuild 49574072141 pulled); recipe v1 cannot take a digest. Static rule 4 in check-image-static.sh (dated tag, equal in both recipes) failed before, passes after. Details and open items (Plasma/kernel version unknown, CI build with the tag not run, daily builds no longer pick up Bazzite updates) in docs/BASE-PIN.md. e8e8976: perf part prints base versions. bluebuild 49659032492 green on both images with the pin; vm-test 49661544538 (`perf startapps soak`) green, see the next entry.

**Gaming week, VM report (2026-12-15, executor 2):** vm-test run 49577662127 (parts: soak startapps session, 300 cycles, image from cc6e053) = SUCCESS, job 152660066095, 77 min. Soak row PASS ("no restart, no new crash, no fd or RAM growth"); stability rows PASS (shell/KWin never restarted, no new crash); Wayland + no-tearing rows PASS. NOT recorded: the idle baseline (its rows sit in the `gui` part, skipped) and the work-day numbers (`baseline.sh` was never copied to the VM in that run: "No such file"); soak fd/RAM deltas and crash counts are in the report artifact, which this session cannot download (proxy blocks the blob host), so `thresholds.conf` and the known-crash caps stay empty. Fix committed locally (CI: new part `perf`, work-day row copies baseline.sh, soak.log + report.md printed into the job log) but NOT pushed: git push to origin is refused with 403 (Claude GitHub App has no access for this session). Next: owner reconnects GitHub, push, run vm-test with parts `perf startapps soak`.

**Gaming week, executor phase 1 (2026-12-15):** Task 0 done (4b2672f), Task 1 done (72ad52a; limits still empty, need a green VM run), Task 2 script + self-tests written, VM run pending (CI `parts=soak`). Next: Phase 2 = Task 4, Task 7 (wait for the lead).

(previous:) Phase 2 done on Sonnet (owner said continue, no Opus switch): docs/THREAT-MODEL.md, docs/adr/0001-0003, docs/MOUNTAIN-PLAN.md. Next: Phase 3 (P3-0 baselines first). GATE: no Guardian code (Phase 4) until the owner has read plan section 2.

## Checklist
- [x] Branch `mountain-rework` created (never touch main, no force-push, no merge)
- [x] docs/SKILLS-PLAYBOOK.md saved
- [x] PROGRESS.md created
- [x] Phase 0 tools (see below)
- [x] Phase 1 map + docs/AUDIT.md
- [x] Phase 2 design + docs/MOUNTAIN-PLAN.md (done on Sonnet by owner's choice; Opus review of plan section 2 still recommended)
- [ ] Phase 3 fix top security problems
- [ ] Phase 4 Guardian (design on OPUS first; final review on OPUS)
- [ ] Phase 5 hardware
- [ ] Phase 6 UI (DESIGN.md first)
- [ ] Phase 7 speed
- [ ] Phase 8 GitHub + release

## Key finding (changes the plan)
The brief says "about 40k lines of C and assembly". `git ls-files` shows ZERO .c/.h/.S/.rs files.
Mountain is a BlueBuild image on Bazzite (Fedora Atomic, KDE Plasma 6, Wayland): 82 QML, 55 .desktop, 50 shell, 13 systemd services, 8 YAML recipes, 8 Python, SVG, i18n.
Consequences, as assumptions:
- "Cut assembly / write new code in Rust" has nothing to cut. New Guardian code in Rust is a real new choice, not a rewrite. Decide in Phase 2.
- c-review, zeroize-audit, rust-review (until Rust exists) are not useful now. Audit targets are shell scripts, systemd units, polkit/permissions, QML, recipes, CI.
- "Own OS with its own kernel layer" is not what exists. It stays an image on the standard Fedora/Bazzite kernel (matches goal 5).

## Phase 0 decisions
- Playbook says "install a phase's tools at the start of that phase", so Phase 0 = always-on tools only.
- Ponytail: installed as plugin (ponytail@ponytail 5.3.3). OK.
- Context7: MCP connected. OK.
- Graphify: already installed in `C:\Users\marin\.graphify-venv` (graphifyy 0.9.109). Not using `uv` (not on PATH, would duplicate). Not running `graphify install` (it hooks/edits CLAUDE.md; project CLAUDE.md already has the graphify rules). Existing graph is from 2026-11-25; Phase 1 rebuilds with `graphify update .`.
- Already present as plugins/skills: superpowers, frontend-design, vectorlab-ux-skills, a11y-enforcer, design, engineering, perf-profiler, snagly, ateam-security-audit, owasp-security-audit, finecomb, review-council, token-usage.
- Not installed yet (install at their phase, after reading README/hooks): Trail of Bits skills, agamm/claude-code-owasp, claude-security plugin, Impeccable, emilkowalski/skills, make-interfaces-feel-better, interface-design.
- `claude` CLI is not on PATH in this shell, so `claude plugin ...` cannot run from here yet. Open problem for Phase 1/3 installs.

## Working tree note
The branch started with uncommitted owner edits (README, V7.x-STATUS, docs/*, recipes/common.yml) and untracked files. They are NOT part of my commits. I commit only my own files with explicit paths.

## Assumptions
- Phase work happens on this one branch; one PR per phase uses `gh`.
- VM tests: QEMU only; there is an existing tests/vm directory to reuse.

## Open problems
- Premise mismatch resolved: owner confirmed (2026-12-09) Mountain is a BlueBuild/Bazzite image, no C/asm/Rust.

## Owner update after Phase 0 (applied 2026-12-09)
- Dropped: c-review, zeroize-audit, rust-review (revisit only if Rust is added). Keep: /security-review, agamm/claude-code-owasp, insecure-defaults, sharp-edges, supply-chain-risk-auditor, differential-review, yara-authoring. "Cut assembly" is void.
- Phase 3: fix top audit findings (shell/systemd/polkit/SELinux/QML/recipes/CI/signing), smallest safe fix, each with a check.
- Phase 4 Guardian: NO kernel hooks. Orchestrate SELinux, Flatpak sandbox/portals, signed image updates + YARA-X scanning behind one policy engine and one UI. Simplest language first; Rust only if needed. One-page design, then STOP for Opus.
- Phase 5: verify what Bazzite already does for drivers and video decode; do not rebuild.
- Phase 6: DESIGN.md tokens; Impeccable/frontend-design only for web views; for QML measure KWin blur cost on the owner's iGPU.
- Testing: static checks locally, image builds in GitHub Actions, boot the ISO in a VM. Never touch the real boot setup.
- claude CLI: `C:\Users\marin\.local\bin\claude.exe` (v2.1.332), not on PATH; call by full path, do not change PATH.
- shellcheck-py lives in a scratch venv (session scratchpad), not in the repo or system.

## Phase 1 result
docs/AUDIT.md has the top 10 and what was NOT verified (systemd-analyze security, SELinux runtime, QML line by line). Biggest: #1 protection trust data lives in the user's home, #2 no sandboxing on root services.

## Phase 2 decisions (2026-12-09)
- One Guardian = one root daemon (Python stdlib), socket + SO_PEERCRED + polkit, root-owned state, YARA-X via `yr scan --ndjson --compiled-rules` in a sandboxed transient unit (ADR 0001-0003).
- "ONE protection system" scope: file/app threats + persistence. Firewall and USB guard stay separate, only displayed.
- Old user-owned allowlist/quarantine is NOT imported into Guardian (untrusted).
- Audit #1 stays an accepted risk through Phase 3 (a stopgap would be thrown away); G1-G4 fix it.
- If usage runs short: finish G1-G4 first.
## Assumptions to confirm
- Daemon idle RSS < 60 MB (to measure in G8). BlueBuild digest-pin syntax unverified (check with Context7 in P3-3). Windows-boot polkit `allow_active` is the owner's call (P3-7).
