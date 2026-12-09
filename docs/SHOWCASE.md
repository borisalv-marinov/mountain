# Mountain rework: showcase and honest status (branch mountain-rework-2, PR #44, draft)

Every row says where it was proven: **TESTED-IN-VM** (booted image in QEMU on GitHub Actions), **TESTED-IN-CI** (static or unit test on a Linux runner), **TESTED-LOCAL** (on the owner's Windows machine, static only), **NOT-TESTED**.
Evidence = run ids below. A row without evidence is NOT-TESTED.

## What the VM shows (screenshots from vm-test run 48298744206, commit 5643b06, taken with QEMU `screendump`)
| Screenshot | What it shows |
|------------|---------------|
| [06-desktop](showcase/06-desktop.png) | Windows-11 layout: centred taskbar, glass taskbar, desktop folders; macOS-like glass on shell chrome only |
| [12-security-page](showcase/12-security-page.png) | Settings > Security page |
| [15-active-protection](showcase/15-active-protection.png) | Active Protection |
| [16-settings-protection](showcase/16-settings-protection.png) | Protection page |
| [17-security-page-after-scans](showcase/17-security-page-after-scans.png) | Security page after scans |
| [20-start-power-menu-windows](showcase/20-start-power-menu-windows.png) | Start / power menu with "Restart into Windows" |
| [22-gate-blocked-message](showcase/22-gate-blocked-message.png) | The download gate message with the Trust button |

## Result table
Filled in from the CI/VM logs; see PROGRESS.md for the run ids. (Rows are updated as runs finish.)

| # | Claim | Status | Evidence |
|---|-------|--------|----------|
| 1 | Normal and NVIDIA images build; image checks pass 51 phases | TESTED-IN-CI | run 48296643117 (commit 5643b06) |
| 2 | Guardian daemon starts, answers over its socket | TESTED-IN-VM | run 48298744206: `guardian: service running` PASS, `answers over its socket` PASS |
| 3 | The user's programs cannot read or write the quarantine | TESTED-IN-VM | same run, PASS |
| 4 | The scan helper has no network | TESTED-IN-VM | same run, PASS |
| 5 | Guardian scan quarantines the self-test file | **FAIL in the first VM run** (`verdict: warn, could not scan`: the sandboxed scan did not run; a failed scan is a warning, never clean). Diagnostics added in commit a5be926; fix pending | run 48298744206 |
| 6 | Restore and allow need the admin password (polkit) | NOT-TESTED (depends on row 5; the rows ran against an empty quarantine) | |
| 7 | A real polkit prompt with an agent in a graphical session (screenshot) | NOT-TESTED | |
| 8 | mountain-security / mountain-protect go through Guardian, roll back with `MOUNTAIN_GUARDIAN=0` | TESTED-IN-CI (fake Guardian: `tests/test-security-guardian.sh`, 9 rows) after the fix in commit 0e7e1cf; NOT-TESTED against the real daemon | |
| 9 | Hardening drop-ins on the 11 root units | TESTED-IN-CI (static) + INFO scores in the VM (`mountain-guardian.service 4.4 OK`, `mountain-gate.service 7.9 EXPOSED`) | run 48298744206 |
| 10 | Audit #3 #5 #7 #9 closed by decision with guard tests | TESTED-IN-CI (`tests/test-audit-closed.sh`) | |
| 11 | ISO checksums signed with cosign | NOT-TESTED (runs on main only, at the next release) | |
| 12 | GitHub: CodeQL, secret scanning + push protection, Dependabot, main ruleset | Set and read back with `gh api` (ruleset 29105512); the first CodeQL run is not read yet | |
| 13 | Malware detection | Not claimed. No third-party rules ship (docs/RULES-LICENCES.md). Mountain does **not** detect all malware | |
| 14 | Blur cost on the owner's iGPU; boot time and idle RAM baseline | NOT-TESTED: needs the owner's laptop, see "Commands for you" | |
| 15 | Hardware: video decode (dav1d), kernel, Mesa | INFO rows added to the VM test; result pending | |
| 16 | SLSA provenance | Skipped on purpose (docs/DECISIONS.md) | |

## Not tested (honest list)
- Guardian restore, allow and the polkit prompt (rows 6, 7) until the scan sandbox is fixed.
- Anything on real hardware: boot, GPU, video decode, blur cost, battery. QEMU has no GPU.
- The old overlapping pieces (`mountain-protect-guard`, the three virus-definition units) are still present: Guardian is connected to `mountain-security` and `mountain-protect`, but they are not removed yet (removal only after a VM re-test passes).
- The Security page QML was not changed; the quarantine names it shows are now `name~id` (the id suffix is visible).
- ISO signing, the rule-update channel (not built), the first CodeQL result.

## Command for you (one, on your laptop inside the installed Mountain, in a graphical session; changes nothing on disk or boot)
```bash
cd /tmp && for f in baseline blur-cost; do curl -fsSLO https://raw.githubusercontent.com/borisalv-marinov/mountain/mountain-rework-2/tests/perf/$f.sh; done && bash baseline.sh | tee perf-result.txt; bash blur-cost.sh | tee -a perf-result.txt
```
`blur-cost.sh` asks you to drag a window in circles for 15 seconds twice. Send back `/tmp/perf-result.txt` (lines starting PASS, FAIL, INFO, RESULT). VM numbers are not a baseline; only this run is.
