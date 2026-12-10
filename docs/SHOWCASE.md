# Mountain rework: showcase and honest status (branch mountain-rework-2, PR #44, draft)

Labels: **TESTED-IN-VM** (booted image in QEMU on GitHub Actions), **TESTED-IN-CI** (static/unit test on a Linux runner), **TESTED-LOCAL** (owner's Windows machine, static only), **NOT-TESTED**.
A claim without a run id is NOT-TESTED. Screenshots are real `screendump`s from the VM runs named below.

## Screenshots (docs/showcase/)
| Screenshot | What it shows | Run |
|------------|---------------|-----|
| [06-desktop](showcase/06-desktop.png) | Windows-11 layout: centred taskbar, glass taskbar, desktop folders | 48298744206 |
| [12-security-page](showcase/12-security-page.png), [17-security-page-after-scans](showcase/17-security-page-after-scans.png) | Settings > Security | 48298744206 |
| [15-active-protection](showcase/15-active-protection.png), [16-settings-protection](showcase/16-settings-protection.png) | Active Protection / Protection page | 48298744206 |
| [20-start-power-menu-windows](showcase/20-start-power-menu-windows.png) | Start / power menu with "Restart into Windows" | 48298744206 |
| [22-gate-blocked-message](showcase/22-gate-blocked-message.png) | The download gate message with the Trust button | 48298744206 |
| [guardian-polkit-prompt](showcase/guardian-polkit-prompt.png) | **The real polkit prompt** for Guardian restore: "Enter your admin password to allow or restore a flagged file" ("Authenticating as root"), shown by Plasma's own agent | 48340527668 |
| [guardian-polkit-after](showcase/guardian-polkit-after.png) | Same session after the password: the prompt is gone; the Protection card reads "Definitions: 2026-12-09 17:08" (the virus-definition fix works) | 48354015240 |
| [taskbar-transparency-off](showcase/taskbar-transparency-off.png) | Taken after `glass off`, **but not conclusive**: the Settings window covers the screen and looks the same as with glass on. It proves the switch runs (`glass=off`), not that the solid fallback is legible | 48354015240 |

## Result table
| # | Claim | Status | Evidence |
|---|-------|--------|----------|
| 1 | Normal and NVIDIA images build; the image check passes 51 phases | TESTED-IN-CI | run 48364271533 (commit f2868c1), earlier 48296643117 |
| 2 | Guardian daemon starts and answers; users cannot read or write the quarantine; the scan helper has no network | TESTED-IN-VM | runs 48340527668, 48354015240 (PASS rows) |
| 3 | A scan quarantines the self-test file and removes it; a clean file is allowed | TESTED-IN-VM | run 48340527668 (scan sandbox used: `uid-drop`) |
| 4 | Restore and allow without the admin password are refused | TESTED-IN-VM | run 48340527668 |
| 5 | A real polkit prompt appears and, with the password, the file is restored | TESTED-IN-VM | prompt: run 48340527668 (screenshot); restore after the password: run 48354015240 `{"ok": true, "restored": ...}` |
| 6 | The preferred scan sandbox (`systemd-run`) | **Does not work inside the daemon's own sandbox** ("Connection reset by peer"). The fallback (unprivileged user `nobody`, limits) is what runs. Weaker; documented in the code and ADR | runs 48311914027, 48340527668 |
| 7 | Virus-definition units start | TESTED-IN-VM after removing `NoNewPrivileges` from them (my hardening had broken them; cause suspected as an SELinux domain transition) | run 48354015240: failed units none, definitions date shown |
| 8 | `mountain-security` / `mountain-protect` use Guardian, roll back with `MOUNTAIN_GUARDIAN=0` | TESTED-IN-CI (fake Guardian, `tests/test-security-guardian.sh`) and TESTED-IN-VM through the old rows (216 PASS, 3 FAIL in run 48354015240; the 3 were the content-key flaw, fixed in f2868c1) | |
| 9 | Two files with identical bytes are two restorable items | TESTED-LOCAL (25 unit tests) and TESTED-IN-VM (the old restore rows pass) | run 48383198631 |
| 9b | **Full VM test, all 6 groups, image of f2868c1** | **TESTED-IN-VM: 1,318 PASS, 0 FAIL** (490+153+219+124+247+85) | run 48383198631 on commit 6f60b37; the run before it (48367337395) had 6 failures from a test-order artifact (Guardian's allowlist kept EICAR after a restore), fixed in the test, not hidden |
| 9c | **Final daemon code (root path refusal, scanner process group): full VM test** | **TESTED-IN-VM: 1,318 PASS, 0 FAIL** | run 48397878478 on f290a97 |
| 9d | macOS-style title bar dots on KDE windows (Klassy, compiled from pinned commit ab86a633), no menu bar in Calculator and Media Player | **TESTED-IN-VM: 1,320 PASS, 0 FAIL**, dots seen in screenshots | run 48459277740 on b950edd; showcase/titlebar-dots-calculator.png, titlebar-dots-notepad.png. GTK apps (Disks, Lutris, Pika Backup, Bazaar) show the same dots since 927b133: full run 48469222139, 1,318 PASS, 0 FAIL (showcase/titlebar-dots-gtk-lutris.png). Apps that draw their own buttons (Edge, Brave, VS Code) keep them. A PC that saved its own decoration setting keeps the old one |
| 10 | Hardening drop-ins on the 11 root units | TESTED-IN-CI (static) + VM exposure scores (INFO) | |
| 11 | Audit #3 #5 #7 #9 closed by decision with guard tests | TESTED-IN-CI (`tests/test-audit-closed.sh`) | docs/DECISIONS.md |
| 12 | ISO checksums signed with cosign | NOT-TESTED (runs on main only, at the next release) | |
| 13 | GitHub: CodeQL, secret scanning + push protection, Dependabot, ruleset on main | Set, read back with `gh api` (ruleset 29105512); CodeQL's first alert (Lint job permissions) fixed on the branch, closes when it reaches `main` | |
| 14 | Malware detection | Not claimed. No third-party rules ship (docs/RULES-LICENCES.md). Mountain does **not** detect all malware | |
| 15 | Blur cost on the owner's iGPU; boot time and idle RAM baseline | NOT-TESTED: needs the owner's laptop, command below | |
| 16 | Hardware: video decode (dav1d), kernel, Mesa | INFO rows in the VM test; result in the final full run | |
| 17 | SLSA provenance | Skipped on purpose (docs/DECISIONS.md) | |

## What the reviews found (and what was done)
Two read-only reviewers ran on the Guardian code (security and correctness). Findings fixed in b8e0e16: admin password on every change (no 5-minute keep window), no cross-account record takeover, atomic store with hash check, size quota and log rotation, polkit subject pinned at accept time, bounded concurrency and a request deadline, restore trusts content only after the write, ClamAV keeps its sandbox in Guardian mode, a failed removal is a failure. Accepted: the unauthenticated `is_allowed` hash check, the weaker scan fallback. The `/security-review` skill embedded the wrong checkout's diff; the review was done on the real diff instead.

## Not tested (honest list)
- Anything on real hardware: boot, GPU, video decode, blur cost, battery. QEMU has no GPU.
- Solid-fallback legibility with transparency off (the screenshot above is not conclusive), reduced motion, contrast on glass, the "max 3 blurred surfaces" rule (cannot be counted statically).
- ISO signing, the rule-update channel (not built), nothing else about the final VM run: it is green (run 48383198631).
- The old overlapping pieces: `mountain-protect-guard` and the virus-definition units stay on purpose (they watch the watcher and feed ClamAV); only the quarantine and allowlist moved. The old per-user code paths are the rollback.
- The Security page QML shows Guardian items with the id suffix hidden; no other QML change.

## Command for you (one, inside the installed Mountain, in a graphical session; changes nothing on disk or boot)
```bash
cd /tmp && for f in baseline blur-cost; do curl -fsSLO https://raw.githubusercontent.com/borisalv-marinov/mountain/mountain-rework-2/tests/perf/$f.sh; done && bash baseline.sh | tee perf-result.txt; bash blur-cost.sh | tee -a perf-result.txt
```
`blur-cost.sh` asks you to drag a window in circles for 15 seconds twice. Send back `/tmp/perf-result.txt` (lines starting PASS, FAIL, INFO, RESULT). VM numbers are not a baseline; only this run is.

## Security review of the final Guardian code (read-only subagent)
No privilege escalation, polkit bypass, cross-account tampering or injection found. Fixed: root can no longer use the path operations; the fallback scanner dies as a process group. Accepted, not fixed:
- The fallback scanner runs every user's scan as `nobody`, without `NoNewPrivileges`. It matters only if yara-x has a parser bug. Proper fix: a working `systemd-run` sandbox or a socket-activated unit.
- A folder swapped during a scan can make a file count as part of the system image (warn instead of quarantine). The program doing it already runs as the user.

## Final review of the diff (2026-12-10)
- finecomb: **quick targeted pass only**, not the full checklist (267 files, about 8,300 lines against main). Searched added lines for password-less rules, loose permissions, download-and-run, disabled verification and secrets; the only hits are in the VM test and the never-shipped test ISO. Found and removed: compiled Python files committed from local test runs (6 would have shipped in the image).
- Those files stay in this branch's history and contain a local Windows folder path. **Squash-merge** the PR so they do not reach main.
- review-council: **not run** (the plugin refuses this branch because it changes governance files).
- Known risk: the Klassy build stage is fixed to Fedora 45. When Bazzite moves to Fedora 46 the image check fails and no new image is published until the `from:` line in both recipes is updated.
