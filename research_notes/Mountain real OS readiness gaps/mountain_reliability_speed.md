# Mountain OS: reliability, speed, release process and maintainability (read-only review, 2026-11-30)

Method: graphify query, repo files, `gh` read-only calls, vm-test report artifacts 46400582531, 46276286475, 45657674448, 45549867976, build log of run 46274991336. Reviewed checkout is branch v76-iso; it differs from main (d0d0990) only in .github/workflows/iso.yml and files/iso/test.ks. Run links: https://github.com/borisalv-marinov/mountain/actions/runs/<id>. Source links are local paths relative to C:/Users/marin/Desktop/mountain. "NEW" = not found in PROBLEMS-AND-BUGS.md (first 132 lines) or docs/audit/2026-11-24-readiness.md.

## 1. Can an untested image reach users?

### Takeaway
Yes. The daily build signs and pushes `:latest` after only lint and static in-image checks; the VM boot test starts afterwards, cannot un-publish, and never covers the NVIDIA image. Installed PCs stage `:latest` automatically.

### Cited Findings
- Triggers: daily cron 06:00 UTC, every push (except *.md), PR, manual — [build.yml:1-9](.github/workflows/build.yml)
- Only gates before the push: lint/unit job and `check-image.sh` as last recipe module — [build.yml:18-86](.github/workflows/build.yml), [common.yml:119-125](recipes/common.yml)
- "Test Image" runs `needs: bluebuild` (after push) and is a container run of check-image.sh — [build.yml:121-161](.github/workflows/build.yml)
- The 29 Nov scheduled build pushed `mountain:latest`, `:20261129`, `:20261129-45`, `:45`, `:d0d0990-45` at 14:59:55 UTC — [run 46274991336](https://github.com/borisalv-marinov/mountain/actions/runs/46274991336)
- vm-test is triggered by `workflow_run` after bluebuild completes (started 15:04:08 that day; timeout 220 min; the audit's full runs took about 2 h) — [vm-test.yml:14-26](.github/workflows/vm-test.yml), [run 46276286475](https://github.com/borisalv-marinov/mountain/actions/runs/46276286475), [audit](docs/audit/2026-11-24-readiness.md)
- vm-test matrix is `[mountain]` only: "NVIDIA can't be tested without a GPU". mountain-nvidia is published daily and never booted — [vm-test.yml:33](.github/workflows/vm-test.yml), [recipe-nvidia.yml](recipes/recipe-nvidia.yml)
- vm-test on main pulls the moving tag `latest`, not the digest the triggering build made — [vm-test.yml "Find image tag"](.github/workflows/vm-test.yml)
- No step in build.yml or vm-test.yml (as read: triggers, build, tag selection) promotes or retracts a tag; vm-test has only `packages: read` — [vm-test.yml:27-29](.github/workflows/vm-test.yml)
- PCs: `AutomaticUpdatePolicy=stage`, applied at next restart — [rpm-ostreed.conf](files/system/etc/rpm-ostreed.conf); timer enabled [common.yml:73-110](recipes/common.yml)
- Flatpaks update daily (system and user), skipped offline/metered — [mountain-app-updates.service](files/system/usr/lib/systemd/system/mountain-app-updates.service). No Mountain testing of those app versions.
- The main branch has no branch protection (API 404 "Branch not protected", queried 30 Nov) — [repo](https://github.com/borisalv-marinov/mountain)
- Main vm-test history (listed up to 100 runs) shows failures, e.g. nightly security reds 22, 23, 24 Nov and a full-run failure 20 Nov (44759973556); `latest` had already been pushed in each workflow_run case — [run 44759973556](https://github.com/borisalv-marinov/mountain/actions/runs/44759973556), [run 45385211772](https://github.com/borisalv-marinov/mountain/actions/runs/45385211772)
- The most recent runs are green: full run 877 PASS / 0 FAIL (29 Nov, [46276286475](https://github.com/borisalv-marinov/mountain/actions/runs/46276286475)); security suite 228 / 0 (30 Nov, [46400582531](https://github.com/borisalv-marinov/mountain/actions/runs/46400582531))
- GitHub starts the crons many hours late: the 06:00 build ran at 14:50-16:34 UTC and the 01:30 nightly at 09:19-10:30 (25-30 Nov, `gh run list`) — [Actions](https://github.com/borisalv-marinov/mountain/actions)
- iso.yml publishes a GitHub Release by itself if its install test passes on main with `:latest`, and first deletes any same-day tag. All 3 non-skipped iso runs failed; no releases or tags listed — [iso.yml:~185-205](.github/workflows/iso.yml), [run 45549868427](https://github.com/borisalv-marinov/mountain/actions/runs/45549868427)

### Inferences
- A PC that checks for updates in the roughly 2 h between push and VM result, or any day the VM run fails, gets an unproven image. NVIDIA users always do.
- Cheapest structural fix: build to a `candidate` tag by digest, run vm-test on that digest, then `skopeo copy` to `latest`/`stable` only on success; NVIDIA needs a manual or hardware gate.

### Gaps
- GHCR tag list/retention not readable (token lacks read:packages).
- No real PC's update timer behaviour was observed.

## 2. Upstream pinning and build-time patches

### Takeaway
The base is not pinned (`stable`), so unchanged Mountain source ships changed OSes daily. Several patches edit upstream KDE files by exact text; most fail the build loudly (safe, but then no updates, including security ones), while a few can degrade silently.

### Cited Findings
- `base-image: ghcr.io/ublue-os/bazzite`(-nvidia), `image-version: stable` — [recipe.yml:6-7](recipes/recipe.yml), [recipe-nvidia.yml:6-7](recipes/recipe-nvidia.yml). The build resolves it to a digest only at run time (sha256:b0c3d992... in [46274991336](https://github.com/borisalv-marinov/mountain/actions/runs/46274991336)); nothing in the repo records it.
- NEW: BlueBuild modules are also pulled as `:latest` (dnf, script, files, systemd, signing, initramfs, default-flatpaks); only the Actions are SHA-pinned — [run 46274991336 log](https://github.com/borisalv-marinov/mountain/actions/runs/46274991336), [build.yml:105](.github/workflows/build.yml)
- Observed drift with no Mountain commit (both d0d0990): test kernel 7.3.5-ogc2.1 on [45549867976](https://github.com/borisalv-marinov/mountain/actions/runs/45549867976), 7.3.5-ogc3.1 on [45657674448](https://github.com/borisalv-marinov/mountain/actions/runs/45657674448)
- Text patches of upstream QML with exact-count asserts: lock/login screen (also deletes the qmldir `prefer` line so on-disk QML replaces compiled QML) [lock-screen.sh](files/scripts/lock-screen.sh); Task Manager tables and charts [process-table.sh](files/scripts/process-table.sh); desktop labels [mountain-desktop-labels.sh](files/scripts/mountain-desktop-labels.sh); desktop drag backport that self-skips if `dragImageBeingGenerated` already exists [desktop-drag-fix.sh](files/scripts/desktop-drag-fix.sh)
- Compiled shim: gcc installed at build, builds an LD_PRELOAD library overriding statvfs/statvfs64, moves /usr/bin/dolphin and replaces it with a shell wrapper — [explorer-free-space.sh](files/scripts/explorer-free-space.sh). gcc removal is unchecked (PROBLEMS #59).
- Also edits upstream .desktop files, translation catalogs, os-release, firewalld default zone — [windows-names.sh](files/scripts/windows-names.sh), [branding.sh](files/scripts/branding.sh), [hardening.sh](files/scripts/hardening.sh)
- Silent-degrade examples: `sed ... 2>/dev/null || true` style steps ([protection.sh:33](files/scripts/protection.sh), [app-icons.sh:31](files/scripts/app-icons.sh) "keeping the default")
- Pinned XML: `dolphinui.rc` `version="49"` (Dolphin 26.08); if Dolphin ships a newer one, KXmlGui ignores the copy and the Windows-style command bar disappears — [TESTING.md notes](docs/TESTING.md), [dolphinui.rc:3](files/system/etc/skel/.local/share/kxmlgui5/dolphin/dolphinui.rc). The image check only asserts that a version attribute and commandBar exist, not that it matches the installed Dolphin — [check-image.sh:339-340](tests/check-image.sh)
- Vendored third-party Start menu plasmoid at a fixed commit (Menu 11 Enhanced 1.1.2, GPL-2.0+), locally modified — [NOTICE](files/system/usr/share/plasma/plasmoids/menu.11.enhanced/NOTICE)
- Fedora/Bazzite major bumps break tooling: installer builder had no repo definition for "bazzite-45" — [iso.yml:~45-50](.github/workflows/iso.yml), [run 45549868427](https://github.com/borisalv-marinov/mountain/actions/runs/45549868427)

### Inferences
- Failure mode for a loud assert: daily build goes red, `latest` freezes, users silently stop receiving Bazzite kernel/browser-independent security fixes until someone (an AI session) repairs the patch. No alerting beyond GitHub's default workflow emails was found.
- A KDE change that keeps the matched text but changes semantics passes the build and, per section 1, ships before the VM sees it.

### Gaps
- Did not check whether desktop-drag-fix currently applies or self-skips.
- Did not read BlueBuild CLI version pinning inside the pinned action.

## 3. Rollback, recovery, and existing-account migration

### Takeaway
Atomic rollback is real and a strength, but greenboot only proves the sign-in screen, rollback was only tested between two copies of the same image, and per-user changes mostly reach new accounts only.

### Cited Findings
- Two required checks: display-manager active; and display-manager plus greeter/kwin process or a seat session — [10-mountain-signin.sh](files/system/usr/lib/greenboot/check/required.d/10-mountain-signin.sh), [20-mountain-greeter.sh](files/system/usr/lib/greenboot/check/required.d/20-mountain-greeter.sh). Neither looks at plasmashell after login, network, audio or GPU acceleration. The `loginctl ... | grep -q seat` branch passes on any seat session.
- Fedora default checks disabled because the DNS check would roll back offline PCs — [check-image.sh:1214-1216](tests/check-image.sh)
- NEW: the VM rollback and greenboot tests create the "new" version with `rpm-ostree kargs --append=...` (same image, extra kernel argument); the greenboot failure is a marker script keyed on that argument. No test upgrades from the previously published image to the new one, or rolls back across versions — [vm-test.yml:1657-1715](.github/workflows/vm-test.yml)
- vm-test boots a freshly built disk from the image (bootc-image-builder qcow2) — [vm-test.yml "Build qcow2"](.github/workflows/vm-test.yml). So upgrade-with-existing-home is not exercised.
- Manual recovery: Settings "Go back", boot menu, `sudo bootc rollback`; /etc edits are not reverted, `mountain-security repair-etc` exists — [OWNER-GUIDE.md](docs/OWNER-GUIDE.md). Boot menu may be hidden (hold Shift/Esc).
- No Mountain recovery media (PROBLEMS #21); installer on hold; install path is rebase from Bazzite/Fedora Atomic, first step `ostree-unverified-registry` — [README.md](README.md), [PROBLEMS-AND-BUGS.md](PROBLEMS-AND-BUGS.md)
- Migration exists but is ad hoc: once-per-account marker scripts for taskbar spacer and desktop menu [mountain-migrate.sh](files/system/etc/xdg/plasma-workspace/env/mountain-migrate.sh); a Plasma update script [mountain-keyboardlayout.js](files/system/usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/mountain-keyboardlayout.js); applet shortcuts [mountain-shortcuts](files/system/usr/libexec/mountain-shortcuts); every-login fixes for Kvantum, GTK css, keyboard variant, Dolphin HomeUrl [mountain-user-setup](files/system/usr/libexec/mountain-user-setup)
- NOT migrated: File Explorer places are written only if user-places.xbel does not exist (`[[ -e $out ]] && exit 0`) [mountain-user-setup](files/system/usr/libexec/mountain-user-setup); docs: "Desktop layout, places and the File Explorer bar apply to new users" [TESTING.md](docs/TESTING.md); anything under /etc/skel (dolphinui.rc, Desktop folders, kglobalshortcutsrc) is copied only at account creation. Existing users must re-apply the Global Theme manually.
- There is no per-account schema/version number; one unit test covers the taskbar migration [test-taskbar-migrate.sh](tests/test-taskbar-migrate.sh)

### Inferences
- A broken desktop with a working sign-in screen (black screen after login, crashing plasmashell) is "healthy" to greenboot and the user must know to roll back from the boot menu. The audit's M3 was marked fixed by the second check, but its original test ("break plasmashell start") is not met.
- After a rollback, `latest` still points at the bad image, so the automatic stage may fetch it again at the next check. NOT verified.
- /etc/skel/.local/share/kxmlgui5 per-user copies also freeze the old XML for existing users when Dolphin bumps its version.

### Gaps
- rpm-ostree behaviour on re-staging a rolled-back deployment was not verified (no source fetched, no test in repo).
- Behaviour of a user's modified /etc after multi-version upgrades untested.

## 4. Speed and resource use

### Takeaway
All numbers are from a software-rendered VM (about 6 GB RAM, 4 threads); there are none from real hardware. Desktop RAM is about 1.5 GB with plasmashell alone about 1 GB RSS (high and not decreasing); only two speed metrics can fail a run.

### Cited Findings
| Metric | 25 Nov 45549867976 | 25 Nov 45657674448 | 29 Nov 46276286475 | 30 Nov 46400582531 (security suite) |
|---|---|---|---|---|
| systemd-analyze total | 20.2 s | 27.5 s | 16.6 s | 28.8 s |
| desktop RAM used | 1489-1495 MB | 1536-1539 MB | 1530 MB | 1505-1509 MB |
| plasmashell idle RSS | 989 MB | 980 MB | 1003 MB | not measured |
| Start menu | 172 ms | 189 ms | 157 ms | not measured |
| Alt+Tab first frame | 85 ms | 126 ms | 88 ms | not measured |
| photo / PDF / text warm open | 601/686/489 ms | 852/1007/723 ms | 506/586/418 ms | not measured |
Sources: report.md of each run's vm-test-report artifact: [45549867976](https://github.com/borisalv-marinov/mountain/actions/runs/45549867976), [45657674448](https://github.com/borisalv-marinov/mountain/actions/runs/45657674448), [46276286475](https://github.com/borisalv-marinov/mountain/actions/runs/46276286475), [46400582531](https://github.com/borisalv-marinov/mountain/actions/runs/46400582531).
- Same-source variance between two runs reaches roughly 40-70 % on app opens and boot, so single-run comparisons are weak (derived from the table).
- 46276286475 perf: 2143 MB used after 38 min uptime, 109 MB swapped to zram; plasmashell 1095 MB RSS, kwin 447 MB — perf/ps1.txt, perf/mem.txt in [46276286475](https://github.com/borisalv-marinov/mountain/actions/runs/46276286475)
- `systemd-analyze blame` top entry: system-flatpak-setup.service 52 s (first-boot Flatpak install; did not block graphical.target at 12.8 s userspace) — perf/boot.txt, same run
- Only gating budgets: Start menu within 20 % of 175 ms and desktop RAM within 10 % of 1520 MB; "real-PC budgets" are INFO even when "over" (photo/PDF warm over on 29 Nov) — [vm-test.yml:863-928](.github/workflows/vm-test.yml)
- Open time = first changed frame, not fully drawn — [TESTING.md](docs/TESTING.md). The TESTING.md table is stale (v5; plasmashell 668 MB vs about 1000 MB now); the file itself says "Old record".
- PROBLEMS #11 (about 970 MB) and #12 (Alt+Tab 134 ms vs 100) are older than the table above.
- Virus scan: 12-18 s service runtime in VM (e.g. 16.6 s on 30 Nov); audit reports clamscan 658 MB while scanning; Active Protection idle 3 MB, 0.00 % CPU — [46400582531](https://github.com/borisalv-marinov/mountain/actions/runs/46400582531), [audit](docs/audit/2026-11-24-readiness.md)
- Added services: gpu-check, avatars(.path), hourly snapshot timer, flatpak-policy, signed-origin, daily virus definitions, daily app updates (system+user), root protect-guard (5 s loop, reads /sys and /proc), user protect watcher (inotify), user gamemode (pgrep every 5 s); enabled third-party scx_loader (LAVD), greenboot. Disabled: input-remapper, uupd, dnf-makecache, countme, ModemManager — [common.yml:80-115](recipes/common.yml), [mountain-protect-guard](files/system/usr/libexec/mountain-protect-guard), [mountain-gamemode](files/system/usr/libexec/mountain-gamemode)

### Inferences
- The VM data do not show that Mountain's own services are the memory cost; plasmashell (hosting Mountain's QML plasmoids and the vendored menu) is. No comparison against stock Bazzite in the same VM exists, so Mountain's overhead is unknown. That A/B is the single most useful speed measurement to add.
- Two 5-second polling loops are small but cost laptop wakeups; not measured.

### Gaps
- No real-hardware boot, RAM, battery, frame-pacing or game numbers; owner's "felt slow" report never measured (PROBLEMS #13).
- No stock-Bazzite baseline; no multi-day memory-growth test (PROBLEMS #57).

## 5. Test quality limits, crashes and crash reporting

### Takeaway
The VM suite is unusually broad (408 `chk ` occurrences, 877 PASS rows) but it is a single virtual machine, and "0 FAIL / no program crashed" hides dozens of known crashes per run. There is no crash reporting and core dumps are switched off.

### Cited Findings
- NEW (magnitude and masking): File Explorer's kioworker helper dumped core 35 times on [46276286475](https://github.com/borisalv-marinov/mountain/actions/runs/46276286475) and [45549867976](https://github.com/borisalv-marinov/mountain/actions/runs/45549867976), 52 times on [45657674448](https://github.com/borisalv-marinov/mountain/actions/runs/45657674448) (INFO rows), while "stability: no program crashed during the run" is PASS. The shorter security-only run 46400582531, which skips most GUI parts, shows 1. "kernel crash lines in dmesg" 34-48 in the three full runs. PROBLEMS #9 says only that the helper "crashes as it closes, with no visible effect" and calls it a KDE bug; the root-cause attribution was not verified here. Whether Mountain's own LD_PRELOAD shim, loaded into dolphin and removed from the environment at once, is involved in a worker thread was not tested.
- NEW (test bug): the row labelled "Edge exit-time abort (zypak), known open" prints every "known" crash, so it showed "35 /usr/libexec/kf6/kioworker" — [vm-test.yml:1576-1580](.github/workflows/vm-test.yml), [crashes.sh](tests/vm/crashes.sh)
- kioworker is whitelisted by executable path, so ANY new kioworker crash, whatever the cause, passes — [crashes.sh:11](tests/vm/crashes.sh)
- 116 INFO rows in the full run are never pass/fail, including "QA known limit: a double-click 1 s after the harmless virus file arrives opens it" = "a program opened it", and "SELinux denials this boot" 18-26 — [46276286475](https://github.com/borisalv-marinov/mountain/actions/runs/46276286475), [46400582531](https://github.com/borisalv-marinov/mountain/actions/runs/46400582531)
- Hardware is simulated (hwsim); Bluetooth virtual controller row is "SKIP bt: no btvirt" yet the run counts 0 FAIL — [45549867976 report](https://github.com/borisalv-marinov/mountain/actions/runs/45549867976). Real-hardware list entirely unproven (PROBLEMS section 5, #47-55).
- vm-test.yml is one 1749-line workflow file with inline shell, including a base64-embedded copy of hwsim.sh kept in sync by a lint step — [vm-test.yml](.github/workflows/vm-test.yml), [build.yml:66](.github/workflows/build.yml). workflow_run uses main's copy of the file — [TESTING.md](docs/TESTING.md)
- Audit-listed weak tests (T1-T5) were reported fixed as M16, except red nightly exemption: quick/security runs still print "never counts for a merge" — [audit sec. 2 and 9](docs/audit/2026-11-24-readiness.md)
- Core dumps disabled in the shipped image: `Storage=none`, `ProcessSizeMax=0` — [60-mountain.conf](files/system/usr/lib/systemd/coredump.conf.d/60-mountain.conf). Users' crashes leave metadata only; no stack to debug.
- Support/crash channel: no in-OS "report a problem" found in a grep for the repo URL/report terms (only SecurityPage.qml references the repo URL); documented method is a manual shell command writing mountain-report.txt with logs, with no stated place to send it — [PROBLEMS-AND-BUGS.md section 5](PROBLEMS-AND-BUGS.md). GitHub Issues is enabled on the public repo, 0 stars — `gh repo view`, [repo](https://github.com/borisalv-marinov/mountain)

### Inferences
- A real OS needs at minimum: a report-a-problem button producing a redacted bundle, and a known place to send it; today field failures are invisible.

### Gaps
- Did not read all 408 checks; flakiness rate not computed.
- Did not read SecurityPage.qml to see what its repo link is for.

## 6. Release process, versioning, maintainability, bus factor

### Takeaway
It is a continuous daily rolling release with a hand-set version label, no channels, changelog, release tags or documented release retraction; one human owns everything, and the maintenance capacity is AI sessions.

### Cited Findings
- `gh release list` and `git tag` returned nothing (30 Nov) — [repo](https://github.com/borisalv-marinov/mountain)
- Version: `MOUNTAIN_VERSION="7.6"` plus build date in os-release — [46276286475](https://github.com/borisalv-marinov/mountain/actions/runs/46276286475), [branding.sh:25-27](files/scripts/branding.sh)
- Immutable-looking dated tags do exist (`:YYYYMMDD`, `:YYYYMMDD-45`, `:<sha>-45`) — [46274991336](https://github.com/borisalv-marinov/mountain/actions/runs/46274991336). No documented procedure to repoint `latest` or tell users to pin; no CHANGELOG file in the repo root (listing); history lives in V7*-STATUS.md files, several declared old.
- Bus factor: 354 commits by author name variants of one person (plus 6 dependabot) over 10-25 Nov 2026 (`git shortlog -sne --all`; HEAD count 350); 323 commit bodies carry Co-Authored-By trailers — local git. docs/AI-WORKFLOW.md and START-*.md prompts are the handover material.
- Signing rests on one repository secret SIGNING_SECRET with public key cosign.pub, and PCs enforce the signature — [build.yml:110](.github/workflows/build.yml), [mountain-signed-origin](files/system/usr/libexec/mountain-signed-origin). No key backup/rotation procedure was found (not searched exhaustively).
- No branch protection on main; a push to main ships to users (section 1).
- Dependabot Action updates fail at the "Build Custom Image" step (lint passes) — [run 45548652614](https://github.com/borisalv-marinov/mountain/actions/runs/45548652614); PROBLEMS #60 says cause unchecked.
- Own code size: about 1739 lines in /usr/libexec helpers and about 8670 lines of tracked QML under files/ — local `wc`.
- Docs are inconsistent: TESTING.md says old record; audit says "no automatic Flatpak updates" in section 1 but fixed in section 9; 12 docs have uncommitted edits and PROBLEMS-AND-BUGS.md is untracked in this checkout (git status), so the "one list" of bugs is not in version control yet.
- AI first-use tools install unpinned latest from npm at click time — [mountain-ai:8](files/system/usr/libexec/mountain-ai)

### Inferences
- Likely cause of Dependabot failures: Dependabot-triggered runs do not receive the Actions secrets (signing key). Unconfirmed; the log line only shows exit code 1. If true, pinned actions will age.
- If the owner loses the GitHub account or signing key, installed PCs cannot receive updates without a manual rebase.
- Suggested minimum: `testing` and `stable` tags with promotion after VM green, a changelog per promotion, documented "retag stable to dated tag" retraction, protected main, offline key backup.

### Gaps
- Could not read secret configuration or whether account 2FA/key backup exist (deliberately not inspected).

## 7. Licensing and trademark risks (risks to check, not legal conclusions)

### Takeaway
The clearest item to check: the published public image bakes in Microsoft's VS Code binary, whose license restricts sharing. Windows look and names are a second area to have reviewed before wider distribution.

### Cited Findings
- `code` is installed into the image from Microsoft's repo and the image is pushed to a registry — [common.yml:12-18](recipes/common.yml)
- VS Code license, Scope of License: may not "share, publish, rent or lease the software" or offer it stand-alone — [VS Code license](https://code.visualstudio.com/license) (summary via WebFetch; read the full text)
- Microsoft's trademark page lists names, logos, icons, designs and trade dress as Brand Assets; logos/icons/designs need an express license; don't use Brand Assets in product names or imply affiliation; truthful word-mark references are allowed — [Microsoft Trademarks](https://www.microsoft.com/en-us/legal/intellectualproperty/trademarks). It says Windows has its own linked guidelines (not read).
- Repo describes itself as "A Windows 11-looking desktop OS" [README.md:3](README.md); Task Manager shows process names "Windows Explorer" and "Windows Logon Application" [mountain-taskmanager:140](files/system/usr/libexec/mountain-taskmanager); apps renamed to Windows names (File Explorer, Task Manager, Notepad, Snipping Tool, Phone Link), including Windows' Bulgarian names [windows-names.sh](files/scripts/windows-names.sh); "Mountain Silk" wallpaper is a self-made look-alike because the Windows picture may not be published [OWNER-GUIDE.md](docs/OWNER-GUIDE.md)
- We10X icon theme is installed and its Windows-style start logo and four-square grid are handled by [icons-finalize.sh:2](files/scripts/icons-finalize.sh)
- Edge, Brave, Discord, Firefox, OnlyOffice, Heroic etc. are installed from Flathub on the device by default-flatpaks rather than listed as image packages — [common.yml:73-86](recipes/common.yml)
- Repo is Apache-2.0 [LICENSE](LICENSE) while bundling a GPL-2.0+ plasmoid (NOTICE present) and modifying KDE (GPL/LGPL) files; no image-wide third-party notices file found in files/.

### Inferences
- Options to check: install VS Code at first use (like the AI tools or a Flatpak) or ship Code-OSS/VSCodium; review "Windows ..." strings and Fluent-style assets; add a third-party notices file; check Bazzite/Fedora naming rules for the derived image and the use of Steam/GeForce NOW/Xbox names and icons (boosteroid icon is shipped as mountain-boosteroid.svg).

### Gaps
- Not read: We10X license/asset provenance, Windows-specific brand guidelines, Flathub redistribution terms, provenance of wallpaper.svg and the SVG theme assets, Boosteroid/NVIDIA/Xbox brand terms. No source on how courts treat UI look-alikes.

## Ranked answer: what stops this being a real, reliable, fast OS

### Takeaway
1) publish-before-test with one `latest` channel; 2) unpinned upstream plus text patches; 3) zero real-hardware evidence and an untested NVIDIA image; 4) shallow health check and no cross-version upgrade/rollback test; 5) no field feedback (no reporting, dumps off, masked crashes); 6) memory/speed unbaselined; 7) bus factor, no release discipline; 8) licensing items to check; plus no installer or recovery media.

### Cited Findings
- See sections 1-7. Strengths worth keeping: atomic signed images with enforced signature, previous deployment retained, automatic greenboot rollback for sign-in failures, SHA-pinned Actions, in-build publish gate, large VM suite with screenshots and OCR, honest known-problems list — [build.yml](.github/workflows/build.yml), [OWNER-GUIDE.md](docs/OWNER-GUIDE.md), [PROBLEMS-AND-BUGS.md](PROBLEMS-AND-BUGS.md)

### Inferences
- Highest value for least work: gated promotion tag; record/pin base digest and bump it by PR that must pass vm-test; add previous-image-to-new upgrade test with an existing user; stock-Bazzite speed A/B; fix the crash rows.

### Gaps
- Not checked: every helper's source, security (covered elsewhere), live desktop, screenshots, PROBLEMS-AND-BUGS rows beyond the file read, lines of iso.yml beyond excerpts.
