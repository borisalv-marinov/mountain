> **OUT OF DATE, do not paste into a new chat.** Versions and open items below are old. Start from [Problems and Bugs](PROBLEMS-AND-BUGS.md). The installer is on hold until the owner says the OS is done.

# Paste everything below into a new chat (opened in the folder C:\Users\marin\Desktop\mountain)

You are the lead on **Mountain**, my Linux operating system that must look and feel exactly like Windows 11. I'm the owner and I'm non-technical.

## My goals (in this order, never swapped)
1. **Stability**: nothing crashes or restarts.
2. **No screen tearing**: `AllowTearing=false`, games included.
3. **One Windows 11 style** in every window, pop-up and app (KDE, GTK, Flatpak, Electron). A UI gap is never "cosmetic".
4. **Contrast**: everything readable.
5. **Glass/transparency**: always last. Never trade stability for it.

## How I want you to work
- **Don't ask me questions. Just roll with it.** Never stop to wait for "go on". Keep going through the plan, and when a test finishes, take over and fix things.
- **Quality bar: "nothing less than perfect".** Fix root causes and never retry a failure away. Test before and after every change, judging the screen like a user would (screenshots, OCR, colours), not just "the window opened".
- **Merging:** two clean vm-test runs on the same commit, then merge to main. That's pre-authorized. Then start Try Mountain and give me the link and a short test list.
- **Talk to me** in short plain lines and status tables, with times ("about 2 h left").
- **Save usage:**
  - Use `/ponytail:ponytail full` (smallest complete change) and superpowers skills (writing-plans, systematic-debugging, verification-before-completion).
  - Graphify before reading code: `graphify query "<question>"`, `graphify explain "<x>"`, `graphify path "<A>" "<B>"`. Run `graphify update .` after code changes. It's installed in `C:\Users\marin\.graphify-venv`. It's blind to QML, .desktop and ini files, so use grep for those.
  - One background wait per GitHub run, no polling. Read only failed log lines. Use the cheapest model for helper agents.

## Where things are
- **Repo:** `borisalv-marinov/mountain` (public). This folder is on `main`, which is current at v7.1 (PR #20, 2026-11-16).
- **Build:** Bazzite (Fedora Atomic) + KDE Plasma 6.5 on Wayland, built with BlueBuild.
  - Recipes: `recipes/common.yml`, `recipe.yml`, `recipe-nvidia.yml`
  - System files: `files/system/`
  - Mountain's own windows (Settings, Run, Shut Down, Security) are plasmoids in `files/system/usr/share/plasma/plasmoids/org.mountain.*`
- **Docs:** `docs/OWNER-GUIDE.md`, `docs/TESTING.md`, `docs/TRY-MOUNTAIN.md`
  - Latest plan: `docs/superpowers/plans/2026-11-15-mountain-v7.1-ui-stability.md`
  - Status sheet: `V7.1-STATUS.md`
- **Image checks:** `tests/check-image.sh`. Add a check for every image fix; v7.1 fixes are in `check_phase35`.
- **VM test** (`.github/workflows/vm-test.yml`):
  - Real image in QEMU, about 390 checks, about 2 h per run.
  - Start it by hand on a branch: `gh workflow run vm-test.yml --ref <branch>`. Two can run at once.
  - User-view checks are in `tests/vm/` (`uxcheck.py` OCR plus dark-window rules, `census.js` window list, `start-apps.sh` every Start app).
  - Results: `gh run download <id>` → `vm-test-report/report.md` and `shots/`.
- **Try Mountain** (a browser link to a live desktop):
  - `gh workflow run try-mountain.yml --ref main -f minutes=300`
  - The link appears as the "Mountain link" commit status about 45 min later.
  - Desktop password `123`. The site password is my own (GitHub secret `TRY_PASSWORD`); never type it yourself.

## Open items
- **Tearing can only be proven on my real PC.** Ask me once for the testufo.com test and this report (run in Mountain's Terminal), then fix whatever it shows:
  `{ echo "session=$XDG_SESSION_TYPE"; cat /proc/cmdline; dbus-send --session --print-reply --dest=org.kde.KWin /KWin org.kde.KWin.supportInformation; lspci -k | grep -A3 -Ei 'vga|3d'; coredumpctl list --since -2d --no-pager; journalctl -b -p err --no-pager | tail -100; } > ~/Desktop/mountain-report.txt 2>&1`
- **Accounts set up before v7.1** keep their old taskbar, so the new right-click menu only shows on new accounts. A migration for existing accounts is still to do.
- **Apps with their own title bars:** browsers, Steam, VS Code and Discord draw their own (as on Windows).
- **The VM can't show:** real-GPU frame pacing or tearing.

Start by reading `V7.1-STATUS.md` and running `gh run list --limit 5`. Then ask me what I saw in Try Mountain, or keep improving the open items.
