# Mountain: Problems and Bugs

**Last updated:** 4 December 2026. This is the **one list** of what is still wrong or missing. Older status sheets are history only.

**How sure is each item?**
- 🔴 **Open:** the 24–25 November review or a current file shows it.
- 🟠 **Read in the code:** found by reading the code. Not tested on a running system.
- 🟡 **Not rechecked:** written down in an older list and not tested again since. It may already be fixed.

**Priority order:** stability → no screen tearing → Windows 11 look → readability → glass.

---

## 🚧 What stops Mountain from being a real OS

Full research with sources: [Mountain real OS readiness gaps](reports/Mountain%20real%20OS%20readiness%20gaps.md) (30 November 2026; 10 operating systems compared).

| Question | Short answer |
|---|---|
| Is it a real OS? | A working desktop, but **not yet one to rely on** |
| Safe enough to use? | As a **second computer or careful second system**, with files also kept elsewhere. **Not yet** as your only computer with the only copy of your files |
| Biggest blocker | New versions are **published before they are start-up tested**, and the main copy has no lock |
| Protection system | The base is reasonable. Mountain's antivirus is a download checker, **not a shield** |
| Speed | **Unknown on a real PC** |
| Reliability | Tests can pass while a File Explorer helper keeps crashing |
| Complete without an installer? | **No** |

**Before using it with important files:** back up to an external drive and restore one file; choose disk encryption when installing the base system; turn on Secure Boot; use a login password; turn on two-step sign-in for GitHub. With NVIDIA graphics, wait before making it your main system.

---

## ⏸️ On hold: the installer

**Owner's decision (30 November): no installer work until the owner is sure the OS is done.**

| State | Detail |
|---|---|
| Download | None published |
| Last test (25 November) | 9 of 10 checks passed. Failed: the sign-in screen service ("display-manager") was not active. Cause unknown |
| Unfinished fixes | On the side copy `v76-iso`, not in the main copy |
| Still automatic | The installer job on GitHub still starts after a change is merged into the main copy. If its test ever passes there, it **publishes a download by itself** |

---

## 1. Security

| # | Problem | State |
|---|---|---|
| 1 | Virus protection checks a file **after** it is saved. A bad file opened within seconds can run before it is caught. **v7.7 (branch v77-gate, in test):** the kernel now refuses to run any program that came from Downloads (even after it is moved) until you trust it; Trust scans it first. Still not stopped: scripts started with python/bash (Windows programs through Wine are stopped, see #85) | 🟠 |
| 2 | Active Protection runs under your own account. A program can block it for up to 5 seconds before the guard puts it back | 🟡 (v7.4) |
| 3 | A file bigger than 2000 MB is not scanned. You are told it is "too large to scan" | 🟡 (v7.3, a chosen limit) |
| 4 | A file you restored from quarantine is never flagged again, and neither is an identical copy | 🟡 (v7.4, by design) |
| 5 | The tighter app restrictions cover only the apps Mountain ships. Apps you install keep whatever access they ask for | 🔴 |
| 6 | The top summary on the Security page ignored backup, so it could say you are protected when you have none. **Fixed (v7.8):** the backup card follows Pika Backup's setup and the summary counts it ("Action recommended" without a backup, as Windows asks for OneDrive backup). VM runs 47462160563, 47462140424. Pika's config path and its "repo" field checked in Pika's source (pika-backup-common/src/config/backup.rs, utils/config_io.rs) | ✅ |
| 7 | The extra "kernel lockdown" protection is off, so that graphics and controller drivers keep working | 🔴 (a chosen limit) |

## 2. Stability and speed

| # | Problem | State |
|---|---|---|
| 8 | Edge sometimes crashes while closing. The cause appears to be in Edge's own packaging. You may see a crash notice | 🔴 (not ours) |
| 9 | File Explorer's picture-preview helper crashes as it closes, with no visible effect | 🔴 (a KDE bug, not ours) |
| 10 | VS Code crashed once in 4 full test runs. Cause not proven | 🟡 (v7.4) |
| 11 | High memory use: the desktop alone used about 970 MB in testing. Target: desktop under 500 MB. v7.7: two unused helpers switched off; real per-program memory now measured. The test computer has no graphics card, which inflates the number | 🔴 |
| 12 | Switching windows (Alt+Tab) was slower than its target (134 ms against 100 ms) | 🟡 |
| 13 | The owner reported the PC felt slow. Never measured on the real PC | 🟡 (v7.2) |
| 14 | Browser leftovers on screen and overlapping text in Settings. Not reproduced on the test computer | 🟡 (v7.4) |
| 15 | Taskbar icons overlap briefly, and a notification panel can be half drawn. Not reproduced on the test computer | 🟡 (v7.4) |

## 3. Missing features

| # | Missing | State |
|---|---|---|
| 16 | **More languages.** Only English and Bulgarian. Left out on purpose for now | 🔴 |
| 17 | **Live captions.** Left out on purpose for now | 🔴 |
| 18 | **Voice control.** Left out on purpose for now | 🔴 |
| 19 | High-contrast theme | 🔴 |
| 20 | "Add another user" page for family accounts | 🔴 |
| 21 | Mountain's own recovery USB (going back to the previous version does work) | 🔴 |
| 22 | A simple first-time setup of Mountain's own and a readable start-up menu | 🟡 (v7.4) |
| 23 | Opening downloaded apps with a double-click. Held back because it could also run unsafe scripts silently | 🟡 (v7.4) |
| 24 | A list of allowed (restored) files with an undo button | 🟡 (v7.4) |
| 25 | AI extras (models app, local coding helper) | 🟡 (not now) |
| 26 | Some games with anti-cheat (for example Valorant) do not run on Linux | 🔴 (not ours) |

## 4. Look and Windows 11 style

| # | Problem | State |
|---|---|---|
| 27 | Discord showed a Firefox logo on a blank page; it may not open properly. 3 Dec run 47206777665: Discord opens to its own sign-in page (the Firefox page was another window in front) | 🟡 recheck once more |
| 28 | On very small screens the taskbar icons become tiny dots | 🔴 |
| 29 | Some apps keep their Linux design (screenshot tool, scanner, file search, Kate, app store, backup, GTK apps). v7.7 (in test): GTK 4 apps (App Store, Pika Backup) now have the same square title-bar buttons as every window; Terminal is solid black like the rest (it was see-through grey); GTK style fixes now reach existing accounts | 🔴 |
| 30 | Browsers, Steam, VS Code and Discord draw their own title bars, as they also do on Windows | 🔴 (expected) |
| 31 | File Explorer: Network page shows Linux names; the C: drive looks like a folder, not a drive. v7.7 (in test): C: gets a light drive icon (still shown as a link, in italics: Dolphin draws every link so); the details-pane button is an ⓘ like Windows 11 | 🟡 |
| 32 | File Explorer: right-click menu differs from Windows; free space says "GiB" (v7.7: GB, in test); search heading breaks mid-word | 🟡 |
| 33 | Task Manager layout differs from Windows; Services shows technical names | 🟡 |
| 34 | Settings: title bar colour changed when not full screen; "Settings" appeared twice. **Fixed:** "Settings" once (v7.7); with Breeze frames (v7.8) title bar, content and sidebar are the same #121212 in a window that is not full screen (run 47492281283, measured) | ✅ |
| 35 | Settings: volume sliders have tick marks and no output picker; Language shows "en_US" and no Region section; odd icon on About. v7.7 (in test): no tick marks on any Settings slider, Mountain logo on About, "en_US" gone, version says 7.7 | 🟡 |
| 36 | Quick Settings buttons are split in two (as in Windows 11, correct), and the bottom row is incomplete. v7.7 (in test): the All settings button shows a gear (it showed two switches) | 🟡 |
| 37 | Start stays open when you right-click the taskbar. Start search has no preview pane and moves slightly. v7.7 (in test): a right-click on the taskbar closes Start; the move while searching is being measured | 🟡 |
| 38 | Sign-in screen: extra keyboard link, extra "Other…" power option, wrong-password text wraps badly. v7.7 (in test): "Other…" removed, text on one line, and the light band along the top and bottom edge is fixed in the "Hello" view, **still there in the clock-only view** (run 47221795487: +112). Two fixes tried; that view seems to be drawn in another window. Its test row is information-only until fixed | 🟡 open |
| 39 | VS Code can open with its bottom bar hidden behind the taskbar (confirmed: it opened 800 px tall on an 800 px screen). v7.7 (in test): opens maximized; a new screenshot rule fails any app window that opens under the taskbar | 🟡 |
| 40 | The Disks taskbar icon is hard to see. v7.7 (in test): an app-style disk icon | 🟡 |
| 41 | Run and Shut Down show a generic taskbar icon (v7.7: own icons, in test); Run buttons touch the window edge after an error | 🟡 |
| 42 | Alt+Tab put the app icon over the preview picture. **Fixed (v7.7/v7.8):** icon and title above each preview, the close button on the title row, titles aligned on every card, like Windows 11 (runs 47492281283, 47492265129) | ✅ |
| 43 | A "threat blocked" notice can cover the Quarantine and Delete buttons; its close button is a red circle. v7.7 (in test): close buttons are a plain × everywhere | 🟡 |
| 44 | Clicking a security notice does nothing. **Fixed (v7.8):** Security and Active Protection notices open their app on click. The v7.4 stall came from the waiting sender keeping its caller's output open; it now runs detached. Proven live after a quarantine in runs 47439859837 and 47439831671, no stall. Not yet clicked by hand on a real PC | ✅ |
| 45 | The keyboard name differs between the taskbar and Settings | 🟡 (v7.4) |
| 46 | The low-disk warning uses Linux wording and has no button to open Storage | 🟡 (v7.4, not changeable simply) |

## 5. Needs a real PC (only the owner can prove these)

None of these has been proven. The automatic tests use a simulated computer.

| # | Check |
|---|---|
| 47 | Graphics cards (NVIDIA, AMD, Intel) and games |
| 48 | Screen tearing, smoothness, high refresh rate, HDR, more than one screen |
| 49 | Sleep, wake, laptop lid, battery, brightness keys, heat and fan noise |
| 50 | Wi-Fi, Bluetooth sound and game controllers |
| 51 | Touchpad, touchscreen, pen, webcam, fingerprint reader |
| 52 | Real printers and scanners |
| 53 | Secure Boot and disk encryption |
| 54 | Start-up time, speed, animations, video playback and cloud gaming |
| 55 | Updating a real PC: it gets only signed updates, and can go back |

**How to report from your PC:** do the test at testufo.com, then run this in Mountain's Terminal and share the file it puts on your Desktop. The file contains system logs, so look through it before sharing.

```bash
{ echo "session=$XDG_SESSION_TYPE"; cat /proc/cmdline; dbus-send --session --print-reply --dest=org.kde.KWin /KWin org.kde.KWin.supportInformation; lspci -k | grep -A3 -Ei 'vga|3d'; coredumpctl list --since -2d --no-pager; journalctl -b -p err --no-pager | tail -100; } > ~/Desktop/mountain-report.txt 2>&1
```

## 6. Testing and upkeep (behind the scenes)

| # | Problem | State |
|---|---|---|
| 56 | Never tested as a user: unzipping in File Explorer by mouse, real sleep and wake, using the app store and the backup app beyond opening them | 🟡 (v7.4) |
| 57 | No long-running (many hours) stability test | 🔴 |
| 58 | No real game is played in the tests, and text contrast is not measured item by item | 🔴 |
| 59 | No check that a build tool (gcc) was removed from the finished system | 🔴 |
| 60 | Three automatic update requests for build tools (#23, #24, #25) fail their builds. Cause not checked. Do not merge as they are | 🔴 |

## 7. Found by the research (30 November 2026)

✅ = I re-checked it in the code or on GitHub. 🔴 items in this section carry that mark.

| # | Problem | State |
|---|---|---|
| 61 | **Updates are published before the start-up test.** A failed test does not take the version back, and PCs download updates by themselves. **v7.7 (in test):** builds go to a "candidate" copy; only the exact copy that passed every VM group is published to PCs | 🟠 |
| 62 | **The NVIDIA version is never started in a test** | 🔴 ✅ |
| 63 | **The main copy has no protection or rules.** Whoever controls the GitHub account can change what your PC installs | 🔴 ✅ |
| 64 | The key that signs updates is not limited to the main copy. Tools signed in to GitHub on the development PC can change code and build steps | 🟠 |
| 65 | Some build tools, including one that handles the signing key, are not fixed to an exact version | 🟠 |
| 66 | No backup or replacement plan for the signing key was found | 🟠 |
| 67 | Switching between standard and NVIDIA versions may skip the signature check. **Not confirmed** | 🟠 |
| 68 | The first switch to Mountain downloads without a signature check; the extra check is optional | 🟠 |
| 69 | A program already running as you may be able to blind or disable the antivirus. It also skips some folders and parts of very large ones. **Not tested** | 🟠 |
| 70 | No automatic backup to another disk. Snapshots stay on the same disk | 🟠 |
| 71 | The Try Mountain link is posted publicly and its password is short. Never sign in to real accounts there | 🟠 |
| 72 | **Mountain follows Bazzite's moving "stable" version**, so it can change when you change nothing | 🔴 ✅ |
| 73 | Users have reported sleep and black-screen faults in recent Bazzite versions. Not checked whether Mountain includes them | 🟡 |
| 74 | If a build keeps failing, or GitHub pauses the daily job after 60 quiet days, updates can stop. No old-system warning was found | 🟠 |
| 75 | The automatic recovery check only looks at the sign-in screen, not the desktop after sign-in | 🟠 |
| 76 | Updating an old version with an existing user, then going back, is not tested. Some desktop changes reach only new accounts | 🟠 |
| 77 | **Known File Explorer helper crashes do not fail the tests** (35 and 52 crashes in two full runs, reported by the research). The crash exception also covers new crashes of that helper | 🔴 ✅ exception confirmed |
| 78 | One test row for the Edge crash shows the wrong crash count | 🟠 |
| 79 | No "report a problem" button, and no crash records are kept | 🟠 |
| 80 | No speed comparison with plain Bazzite and no real-PC speed figures | 🟠 |
| 81 | No release notes, way to withdraw a version, or support promise was found. One person owns the project | 🟠 |
| 82 | Legal risk to check: Microsoft's VS Code is included in the public system | 🟠 needs advice |
| 83 | Legal risk to check: Windows-like look and Windows names; some icon and artwork licences not checked | 🟠 needs advice |
| 84 | Start menu: bottom corners were square and its bottom edge hid behind the floating taskbar. **Fixed (v7.7, on PCs):** Start is a floating window rounded on all four corners, about 13 px above the dock (runs 47258784620, 47266522743) | ✅ |
| 85 | Windows programs (.exe) from Downloads under Wine (Lutris, Heroic, Proton): **not a gap.** The gate refuses Wine's executable mapping and Wine aborts; proven in VM runs 47387676593 and 47387635502 with Wine 11.0 (64- and 32-bit refused, the user is told, Trust lets it run). Not yet tried: Proton inside Steam's container | ✅ |
| 86 | v7.8 (on PCs): dangerous websites blocked for every app (Quad9). First version only ADDED Quad9 next to the network's DNS (Quad9's test page said "NO", run 47221795487); redesigned so Quad9 alone answers;, switching to the network's own DNS while a Wi-Fi sign-in page is up; Firefox Safe Browsing locked on, HTTPS-Only on, add-ons only from Mozilla. Proven in run 47236042388: Quad9's page says YES, sign-in page fallback works | ✅ |
| 87 | Window frames used KDE's Aurorae engine, suspected of stutter. Measured: no faster or slower than Breeze (kwin 133% vs 138%, about 20 fps both). **v7.8 (on PCs):** Breeze frames in Mountain colours, chosen for rounded corners on all four sides; Breeze's corner radius is fixed by KDE (about 5 px) | ✅ |
| 88 | Microphone-in-use icon on the taskbar shows (run 47236042388: the taskbar got a recording icon); no camera indicator test (the VM has no camera) | 🟠 |

## 8. To-do list to make it a real OS

In priority order. Finish stages 1 and 2 before putting important files on Mountain. Size: S is about a day, M a few days, L a week or more (rough).

| ☐ | Task | Done when | Size |
|---|---|---|---|
| | **Stage 1: lock how updates are released** | | |
| ☐ 1 | Protect the main copy, limit the signing key, use two-step sign-in, give AI tools limited access | A direct change is refused; another branch cannot use the key; AI cannot release by itself | S |
| ☐ 2 | Test first, publish second | A failed test version never reaches users; the published copy is the tested one; NVIDIA waits for a real-PC pass | M |
| ☐ 3 | Check the NVIDIA signature gap; fix if real | An unsigned version is refused in both directions | S |
| ☐ 4 | Back up the signing key offline and plan for losing it | A practice key change works on a test PC | M |
| ☐ 5 | Stop the installer job publishing by itself (this is not installer work) | A merge cannot publish an installer | S |
| ☐ 6 | Check the VS Code and Windows brand risks | A written decision for each, or the item changed | S–M |
| | **Stage 2: protect your files** | | |
| ☐ 7 | Backup, encryption, Secure Boot, password | A file is restored from the external drive; both settings show on | S |
| ☐ 8 | Honest protection messages | The antivirus states its limits; "fully protected" never shows without a backup | M |
| | **Stage 3: dependable updates** | | |
| ☐ 9 | Fix Bazzite and build tools to exact versions; keep a fast path for urgent security fixes | Nothing new enters without a tested change | M |
| ☐ 10 | Test old-to-new updates and going back; check the desktop after sign-in | Files and settings survive; a broken desktop goes back and stays back | L |
| ☐ 11 | Warn about failed builds and old systems | You get the warning in a practice test | M |
| ☐ 12 | Release notes, version withdrawal, security contact, honest support statement | A practice release is withdrawn successfully | M |
| | **Stage 4: make faults visible** | | |
| ☐ 13 | Honest crash tests and a many-hour test | A new or extra crash fails the test | M |
| ☐ 14 | Private "report a problem" button | You can review a report with private data removed | M |
| | **Stage 5: prove real use** | | |
| ☐ 15 | Test on your real PC (items 47–55), at least two weeks of use | Each check has a date and result | L |
| ☐ 16 | Compare speed with plain Bazzite and fix the worst gaps | Written speed targets pass | M–L |
| ☐ 17 | Fix remaining faults, in priority order; decide which missing features are required | No open fault that matters to you; left-out items are listed | L |
| | **Stage 6: only after you say the OS is done** | | |
| ☐ 18 | Resume the installer, then recovery media | A new user installs and recovers on a real PC | L |

---

## Keeping this list right

- Add every new bug here, with what the user sees.
- Remove an item only when there is proof: a passing test, a screenshot or the owner's check. Say which in the change note.
- **The OS is not "done"** while a 🔴 item that matters to the owner is open, a 🟡 item is unchecked, or section 5 is unproven. The owner decides when it is done.

**Sources:** [readiness review](docs/audit/2026-11-24-readiness.md), [v7.3 problem list](docs/superpowers/specs/2026-11-18-v7.3-audit-register.md), the v7.1–v7.4 status sheets and [security tests](docs/SECURITY-TEST.md).

## Added by the gaming-readiness executor (2026-12-15)
- `tests/prepush.sh` is red on this PC: `recipes/common.yml` (owner's uncommitted edit) names `mountain-gate.service`, which only exists on branch `v77-gate`. Not mine; decide: commit the gate, or drop the line.
- #57 soak: `tests/vm/soak.sh` and its self-test are written; NOT run in a VM yet (needs CI: workflow_dispatch of `vm-test` with `parts=soak`). Caps in `tests/vm/known-crashes.txt` are dashes (not enforced) until a green run records them.
- Task 1: `tests/perf/thresholds.conf` is empty on purpose: limits come from the first green full VM run (measured x 1.15). It is `.conf`, not `.env`: the commit hook blocks `*.env` files as secrets.
- The plan's 4-hour / 3000-cycle soak does not fit the 220-min CI job (a cycle takes about 8 s because `closeall.sh` sleeps 4 s): ~1200 cycles max per run, or run it by hand in a local VM.
- `KWIN_CPU_PCT` in the baseline is ps's lifetime average, not a live sample (short spikes are hidden).
- Task 4 (gaming week): the plan's idea "extend `skip()` in mountain-protect for ~/Games" is NOT needed and was not shipped: the watcher never watches ~/Games (home is watched one level only), so the pattern would match nothing (Opus review, 2026-12-15). `mountain-gate` is not in `mountain-rework` (only on `v77-gate`); gate rows in `tests/vm/games-vs-gate.sh` are UNTESTED.
- Active Protection watches `~/.local/share/applications` and Desktop: a Steam/Heroic shortcut `.desktop` written there is flagged "unverified program or script" with a notification. Check on the burner PC whether installing a game triggers it (unconfirmed, not tested in a VM).
- Task 7: the three timers are SYSTEM units, so the "early exit" is an `ExecCondition=` in each `.service` reading `/run/user/*/mountain-playing` (fresh < 1 min), not an edit of the scripts (the snapshot script is also run by "Save a version now"; its condition only applies when started by the timer via `$TRIGGER_UNIT`, untested in a real systemd). The daily app-update and virus-definition runs are skipped for that day if a game is running at that moment.
- `tests/test-gamemode.sh` game rows need `pgrep` (Linux): they fail on this Windows PC before and after the change; the lint job runs them on Linux.
- Pushing `mountain-rework` triggers `bluebuild` (build.yml: `push` on any branch, builds, cosign-signs and pushes an image to ghcr) so it cannot be pushed to run the VM suite without publishing an image (#61).
- Game Mode flag limit: `/run/user/UID/mountain-playing` is user-writable, so a program running as the user can pause snapshots and app updates by touching it every <1 min (virus-definition updates do not read it, on purpose). The app-update timer is `OnCalendar=daily` +2 h random delay: a game running then skips that whole day (next try tomorrow).
