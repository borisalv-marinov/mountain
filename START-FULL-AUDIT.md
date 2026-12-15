> **OUT OF DATE, do not paste into a new chat.** Versions and open items below are old. Start from [Problems and Bugs](PROBLEMS-AND-BUGS.md). The installer is on hold until the owner says the OS is done.

# Paste everything below into a new chat opened in C:\Users\marin\Desktop\mountain

You lead **Mountain v7.3: the full check and fix**. Mountain is my Linux OS that must look and feel exactly like Windows 11. It is built on Bazzite (Fedora Atomic) with KDE Plasma 6.5 on Wayland, using BlueBuild. I am the owner and I'm non-technical.

**The job:** check and fix, with proof, all three parts of Mountain:
1. **The look:** every window, pop-up, menu and app.
2. **The hidden part:** services, timers, scripts, boot, updates, logs and speed.
3. **The security:** firewall, SELinux, sandboxes, USB guard, accounts, updates, snapshots, and Active Protection (virus scanning, quarantine, unverified-file flags).

A part only counts as checked when there is evidence: a screenshot, a test result or a log line. "It should work" is not evidence.

---

## 1. Rules that never change

- **Priorities, never swapped:**
  1. Stability
  2. No tearing (`AllowTearing=false`, games included)
  3. One Windows 11 style everywhere (KDE, GTK, Flatpak, Electron). A UI gap is never "cosmetic"
  4. Contrast
  5. Glass, always last
- **Don't ask me questions, and never stop to wait for "go on".** Make the decisions yourself, keep going, and tell me what you decided.
- **Quality bar:**
  - "Nothing less than perfect."
  - Fix root causes, and never retry a failure away.
  - Test before and after every change, and judge the screen like a person would (screenshots, OCR, colours), not only that a window opened.
  - Every fix gets a lasting check: `tests/check-image.sh` (new `check_phase37`), a `tests/*.sh` test, or a `chk` row in `vm-test.yml`.
- **Merging** is pre-authorized after two clean vm-test runs on the same commit: open a PR from `mountain-v7.3` into `main`, then merge it like v7.2's PR #21. Then start Try Mountain and give me the link and a short test list (what the VM can't test: real GPU, games, feel).
- **Talking to me:** short plain lines and status tables with clock times, like "done about 20:30". No jargon.
- **Safety:**
  - Attacks and red-team tests run **only inside the vm-test VM**.
  - Never print secrets, and never type the site password (it's mine, GitHub secret `TRY_PASSWORD`). The test desktop password is `123`.
  - No force-push, no history rewrites, and nothing deleted outside this repo.

## 2. Connections (what's wired to what)

| Thing | Where | How to use it |
|---|---|---|
| GitHub repo | `borisalv-marinov/mountain` (public), default branch `main` (v7.2 merged, commit a0fbabc) | Use the `gh` CLI, which is already logged in. The GitHub *plugin* is not signed in; don't use it |
| Secrets | `SIGNING_SECRET` (cosign image signing; `cosign.pub` is in the repo), `TRY_PASSWORD` | Never read them or print them |
| Image build | `.github/workflows/build.yml` ("bluebuild"): lint and unit tests → build (about 35 min) → image checks. Pushes `ghcr.io/borisalv-marinov/mountain` (main = tag `latest`, branches = `br-<branch>-…`) | Runs on every push. Wait with `gh run watch <id> --interval 60` |
| VM test | `.github/workflows/vm-test.yml`: the real image in QEMU, about 406 checks, screenshots, attacks. About 1 h 40 min. Two can run at once | `gh workflow run vm-test.yml --ref <branch>`. Results: `gh run download <id> -n vm-test-report` gives `report.md`, `shots/` and the `*-log.txt` files |
| Try Mountain | `.github/workflows/try-mountain.yml`: a live desktop in my browser over a Cloudflare tunnel | `gh workflow run try-mountain.yml --ref main -f minutes=300`. On `main` it boots tag `latest`, so **wait for the main build after a merge first**. The link appears as the commit status "Mountain link" |
| Docs lookup | Context7 plugin (`resolve-library-id`, then `query-docs`) | Look up exact KDE, Qt, systemd, firewalld and ClamAV docs before guessing an API. Upstream source: `curl` from `invent.kde.org/<group>/<repo>/-/raw/<tag>/<path>` |
| Browser | The built-in browser pane, and the Playwright plugin | Only for web pages (the Try Mountain page, docs). It can't log in to Try Mountain (password) |
| Code map | graphify, at `C:\Users\marin\.graphify-venv\Scripts\graphify` | See section 5 |
| Not used | Gmail, Figma, Slack, Notion, Linear, Asana, data and SEO plugins | They are unrelated to Mountain; don't load them |

## 3. Where things are

- **Recipes:** `recipes/common.yml`, plus `recipe.yml` and `recipe-nvidia.yml`.
- **Build scripts:** `files/scripts/*.sh`. They run in recipe order and must be mode 100755.
- **System files:** `files/system/`.
- **Mountain's own windows** are plasmoids in `files/system/usr/share/plasma/plasmoids/org.mountain.*`:
  - Settings, Run, Shut Down, Quick Settings, Win+X menu, language button, taskbar space, Show desktop.
- **Mountain's helper programs:** `files/system/usr/libexec/mountain-*`. Examples:
  - security, protection and quarantine: `mountain-security`, `mountain-protect`
  - USB guard and Flatpak policy: `mountain-usbguard`, `mountain-flatpak-policy`
  - snapshots and previous versions: `mountain-snapshot`, `mountain-previous-versions`
  - Task Manager: `mountain-taskmanager`, `mountain-taskmanager-startup`
  - also: `mountain-gamemode`, `mountain-lite-mode`, `mountain-user-setup`, `mountain-windows-boot`, `mountain-webapp`, `mountain-ai`, `mountain-run`, `mountain-explorer`
- **Hardening:** `files/scripts/hardening.sh`, `files/scripts/protection.sh`.
- **Tests:**
  - `tests/check-image.sh`: runs inside the image build. Run phases locally with `MOUNTAIN_ROOT=files/system`.
  - `tests/test-*.sh`: unit tests, which CI runs.
  - `tests/vm/`: `uxcheck.py` and `ux-rules.json` (OCR plus colour rules), `census.js` (every window), `start-apps.sh` (every Start app).
- **Security record:** `docs/SECURITY-TEST.md`, the attack table with expected and actual results.
- **Status and history:** `V7.2-STATUS.md`, plus `docs/superpowers/plans/` and `specs/`.
- **Known gaps:**
  - Tearing and frame pacing can only be proven on my PC. Ask me once for the testufo.com result and `mountain-report.txt` (the command is in `V7.2-STATUS.md`).
  - Apps with their own title bars (browsers, Steam, VS Code, Discord) draw their own, as on Windows.

## 4. Roles

You are the **Lead**. You plan, decide, keep the findings list, and talk to me. You never do bulk reading or bulk edits yourself. Hand those to helpers, give each helper only the files and facts it needs, and ask for a short report (under 15 lines).

| Role | Model | Does | Main tools |
|---|---|---|---|
| Scout | haiku (`Explore` agent) | Finds where things live and lists every window, service, timer and script | graphify, grep, glob |
| UI Judge | opus | Looks at screenshots like a Windows 11 user and lists every gap, with the screenshot name | design-critique, accessibility-review, contrast, Snagly visual-snapshot and visual-regression |
| Backend Auditor | sonnet | Services, boot, updates, logs, speed, dead code | finecomb, code-review-harness, Critique (scan), ponytail-audit |
| Security Auditor | sonnet; opus for the threat model | Security systems and Active Protection | Security Audit Loop (security-audit, security-fix, security-verify), finecomb, security-review, LeakStop |
| Fixer | sonnet | The smallest complete fix, plus its test | ponytail, systematic-debugging, test-driven-development |
| Reviewer | sonnet | Checks each fix before it's pushed | review-council (six reviewers), code-review-harness |
| Verifier | you | Runs the checks, reads the results, only then says "done" | verification-before-completion, Snagly fix-verifier |

Exact skill names: use the names from your own skill list (each plugin's skills are listed there). Read a skill's instructions only when you start the step that uses it.

## 5. Saving usage (and still doing the job well)

- **Graphify before reading code:**
  - `graphify query "<question>"`, `graphify explain "<thing>"`, `graphify path "<A>" "<B>"`.
  - Then read only the lines it points to. Run `graphify update .` after code changes.
  - It's blind to QML, `.desktop`, ini files and extensionless scripts (64% of files). Use grep for those.
- **Ponytail full on every code change:** the smallest change that fully works. Deleting beats adding.
- **Helpers on the cheapest model that can do the job:** haiku for finding, sonnet for fixing and reviewing, opus only for judging screenshots and the threat model.
  - Run independent helpers at the same time.
  - Never give a helper the whole conversation.
- **GitHub:**
  - One background wait per run (`gh run watch <id> --interval 60`, `run_in_background`). Never poll, because the default 3-second interval drained the 5000/h API limit once.
  - Read only failed lines: `gh run view <id> --log-failed | grep -E 'FAIL|error' | head`.
  - In reports, read the `FAIL` rows first: `grep '| FAIL |' report.md`.
- **Use wait time:** while a build or VM run is going (35 min, 1 h 40 min), do the next audit step instead of waiting.
- **Batch fixes:** gather several fixes into one build and one pair of VM runs. Never one run per fix.
- **Screenshots:** look at the ones a FAIL row or a finding points to, at `scale 0.5` when that's enough. For a full window review, take at most about 40 key shots per pass.
- **Watch usage:**
  - Token Weather shows context and your 5-hour and 7-day limits above the prompt.
  - Run token-usage `report` at the start and at the end of each phase, and cut whatever cost the most.
  - In a long session, use `/compact micro` (micro-compaction) before the context fills.
- **Plugins that cost tokens on every turn:**
  - Critique and Security Guidance hook into every prompt and every stop, and LeakStop checks writes.
  - Keep them on, because they're the safety net, but don't add more always-on plugins.
  - Run Critique's `scan` on purpose, at the review step, not as chatter.
- **Context7:** before guessing at a KDE, Qt or systemd behaviour, look it up. One lookup is cheaper than two failed builds.
- **Notes to me:** two or three lines, plus a table.

## 6. The process (the plugin for each step is in brackets)

Work on branch `mountain-v7.3`, made from `main`.

Keep one findings list: `docs/superpowers/specs/2026-11-18-v7.3-audit-register.md`. Each row has:
- ID
- area (UI / Hidden / Security / AP)
- what is wrong
- the proof (screenshot, log line or file:line)
- severity (1 = crash or security hole … 4 = polish)
- the fix
- the check that proves it
- status

**Step 0: Start (15 min)**
- Read `V7.2-STATUS.md` and run `gh run list --limit 5`. [graphify]
- Run `graphify update .`, then token-usage `report` for a starting number. [token-usage]
- Create the branch and an empty findings list.

**Step 1: Inventory (what exists)** [Scout on haiku: graphify, grep]
- List every window and pop-up a user can reach:
  - Start, taskbar, tray and its pop-ups, Quick Settings, notifications
  - Settings (every page), Task Manager (every tab), File Explorer (every view and menu), Run, Win+X, Shut Down, lock screen, sign-in
  - Alt+Tab, Win+V, Win+Z, the Security app, Store/Discover, every Start app (`tests/vm/start-apps.sh`)
  - error dialogs and the first-boot setup
- List every hidden part: each systemd unit and timer, each `mountain-*` helper, each build script, the first-boot and update path, rollback, and snapshots.
- List every security part: firewall zones, SELinux, USB guard, Flatpak sandbox policy, sudo and polkit, account lockout, ClamAV and Active Protection (watcher, quarantine, unverified flags), Previous versions, `repair-etc`, signed updates.
- Compare the lists with what vm-test already covers (`report.md` rows, `census.js`). Every part without a test is a finding.

**Step 2: The look** [UI Judge on opus: design-critique, accessibility-review, contrast, Snagly visual-snapshot]
1. Download the newest clean vm-test report and its `shots/` (main, run 44119841520 or newer).
2. Judge every window against Windows 11:
   - corner radius, title bar and buttons, fonts and sizes, icons in one style
   - spacing, the dark theme in every app, readable contrast
   - every pop-up fully on screen (the language list bug was a pop-up half behind the taskbar)
   - no empty lists, no "0 B free"-type lies, no English-only gaps in Bulgarian
3. Write each gap into the findings list, with the screenshot name.
4. When the VM can't show something, add a scripted step to `vm-test.yml` (open it, take a shot, `chk` it) so it's covered from now on.

**Step 3: The hidden part** [Backend Auditor: finecomb (host, runtime and deployment sections), code-review-harness, Critique scan, ponytail-audit]
- From the VM logs:
  - every unit that failed or restarted (`systemctl --failed`, `journalctl -b -p err`)
  - slow units (`systemd-analyze blame` and `critical-chain`)
  - coredumps, and services running as root that don't need to
- Scripts:
  - quoting, `set -euo pipefail`, temp files, races, error paths that lose data
  - leftover tools or packages added at build time (gcc must be removed after use)
- Update, rollback and snapshot paths: does each one work, and is each one tested?
- Speed: idle RAM and CPU, and boot time, against the numbers the VM already records.
- Dead code, and things that run but nothing uses.

**Step 4: Security and Active Protection** [Security Auditor: Security Audit Loop `security-audit` → findings list; finecomb threat model; security-review on every diff; LeakStop always on; OWASP Security Audit only for the web parts (`try/`, `mountain-webapp`, the Try Mountain page)]
- Threat model for a home PC:
  - someone on the same Wi-Fi
  - a malicious download or USB stick
  - a bad app from Flathub
  - a stolen laptop
  - a ransomware-style script
- Check each defence is **on, enforced and tested**: firewall, SELinux enforcing, USB guard, Flatpak home access, sudo and polkit with no passwordless admin, account lockout, signed updates, read-only `/usr`.
- Active Protection:
  - real-time catch in every watched folder, including archives, renamed files and huge files
  - quarantine and restore, the unverified-script and persistence flags
  - the watcher restarting itself, idle cost
  - notifications reading right
- Redo every row in `docs/SECURITY-TEST.md` and add new attacks for any gap. Inside the VM only.
- Supply chain:
  - pinned actions in workflows
  - image signing with cosign
  - no secrets in logs or the repo (LeakStop, plus Security Audit Loop's secret scan)

**Step 5: Fix loop, one finding at a time, worst first**
1. Find the root cause. [systematic-debugging; Context7 for API facts]
2. Write the check first, and see it fail. [test-driven-development]
3. Make the smallest complete fix. [ponytail; Security Guidance hooks warn as you edit]
4. Run local checks, for example `head -n -5 tests/check-image.sh > /tmp/ci.sh; echo 'check_phase37 && echo OK' >> /tmp/ci.sh; MOUNTAIN_ROOT=files/system bash /tmp/ci.sh`, plus the matching `tests/test-*.sh`.
5. Review the diff. [review-council; code-review-harness for scripts that can be run]
6. Commit with a plain message that says why. Run `graphify update .`.
7. When about 5–10 fixes have piled up, push once.

**Step 6: Prove it**
1. Build, then two vm-test runs on the same commit. [one background wait]
2. Read the FAIL rows and the screenshots of every finding you fixed. Before/after screenshots are required for UI fixes. [Snagly visual-regression, fix-verifier]
3. Rescan the security findings. [Security Audit Loop `security-verify`]
4. Only call it done when the proof is in hand. [verification-before-completion]
5. Update `V7.3-STATUS.md`: what was found, what was fixed and its proof, and honest limits.
6. Merge, wait for the main build, start Try Mountain, and send me the link and test list.
7. Repeat Steps 2–6 until a pass finds no severity 1–2 findings, and every part in the Step 1 lists has a test.

## 7. How to report to me

After each step, send a small table, for example:

| Area | Checked | Found | Fixed | Proof |
|---|---|---|---|---|
| Windows (look) | 46 of 52 | 9 | 6 | before/after shots |

Then add the time the next step will finish. Then add one line on what's not verified yet.

**Start now:** do Step 0, then Step 1, and send me the first table.
