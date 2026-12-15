> **Old record, kept for history.** "Running", "to do" and "open" below are not current. See [Problems and Bugs](PROBLEMS-AND-BUGS.md).

# Mountain v7: status sheet (Sunday 15 Nov, about 01:20)

## ✅ Done (built, tested in the VM or by self-tests)

| Area | What changed |
|---|---|
| Glass | macOS-style black frosted glass with blur on the taskbar, Start, pop-ups and notifications (85% black); odd pop-up corners fixed; Win+X, Run and Shut Down are clean frameless windows |
| One Settings app | 23 pages built into Mountain Settings (Display, Sound, Bluetooth, Night light, Language, Typing, Notifications, Mouse, Default apps, Power, About, Storage, Startup apps, Date & time, Lock screen, Colors, Controllers, Printers, Account…); nothing opens KDE windows any more; black-and-white sidebar icons |
| Sound | Volume slider no longer jumps, unmutes when dragged, shows % |
| Languages | Keyboard is only ENG and БГ (Phonetic); "Add a language" in Settings |
| File Explorer | This PC shows Local Disk (C:) = your users folder, D:, E: for other drives; no more "0 B free"; desktop apps show plain names and open with no "trust?" prompt; status bar fixed; nicer folder and Photos icons |
| Start menu | 18 pins, Welcome removed, proper VS Code and Notepad icons |
| Task Manager | MB/GB everywhere, Windows-style process names, merged duplicates, clean Apps list, Services in plain words, memory graph fixed; **can't end processes that would break the desktop, password prompts or sound** |
| Active Protection | Restarts itself if stopped and tells you; watches 8 more places malware uses to start itself; catches links in the startup folder, files made runnable later, folders moved in; big files can't blind it; never scans Steam folders; **zips are checked on extract with one clear result**; Mountain's own files are no longer flagged |
| Security page | Windows Security-style home ("Your device is protected"), banner and cards always agree, Protection history, real virus definitions download, first boot is yellow (not red) |
| Pop-ups | No security pop-up stays stuck; the Bazzite "0 Flatpaks" message is off |
| Reliability | Every change has an image check plus a VM check with a screenshot; about 324 VM checks pass per run |

## ⏳ Running now (overnight, no action needed)

1. Image build of the latest version (`e4c59a5`)
2. VM test run 1, then VM test run 2 (about 1.5 h each)

## 🕓 Still to do (I do it while you sleep)

1. If a run fails: fix only that (cheap helpers), rerun
2. When **2 runs are clean in a row**: merge "Mountain v7" to main
3. Start Try Mountain from main, check the link opens
4. Leave you the **link and a short test list** here

**Expected ready:** about 05:00 best case, 07:00–08:00 likely.

## ⚠️ Known limits (honest)

- **Discord, VS Code and browsers:** stay solid, not glass; the glass theme can't reach those apps.
- **Settings, Run, Win+X and Shut Down windows:** solid, because the system gives them no blur. They looked worse see-through.
- **Drives in This PC:** show as folder icons, not drive icons; File Explorer doesn't allow drive icons there.
- **Sign-in wallpaper:** some banding, which comes from KDE's own blur.
- **Not testable in the VM:** speed, screen tearing, real games and real hardware. Please check these on your PC.

## 📋 After you wake up

- **First:** test with the link and list I'll leave.
- **After the Sunday 16:00 reset:** optionally add the Cognee Memory plugin and I'll build a project memory map.
