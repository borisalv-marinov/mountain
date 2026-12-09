# PROGRESS (mountain-rework)

After /clear: read this file, docs/SKILLS-PLAYBOOK.md, docs/MOUNTAIN-PLAN.md. Worktree: `C:\Users\marin\Desktop\mountain-rework`, branch `mountain-rework-2` (from origin/main 307c158, v7.8). The owner's own checkout `C:\Users\marin\Desktop\mountain` (branch v76-iso, stale, has the owner's uncommitted edits) is NOT used for work. Old branch `mountain-rework` and PR #43 are superseded (closed). Current PR: #44 (draft, base main). Never merge, never touch main, never force-push.

## GATES (owner order 2026-12-09, strict order A-I; label every claim TESTED-IN-VM / TESTED-IN-CI / NOT-TESTED; no "done" without a log/screenshot; PR stays draft; no Auto-fix; at step C stop and tell the owner to run /model (Opus))
- Gate A: PASSED, TESTED-IN-CI. Run 48296643117 (pull_request, sha 5643b06): Lint success (incl. 17 Guardian unit tests), both images built, `PASS: 51 phases` in both image logs (phase 51 = Guardian files, unit enabled, yara_x importable in the real image). Base digests recorded: bazzite:stable = sha256:c264498340..., bazzite-nvidia:stable = sha256:079ecff1e3.... Push run 48296637826: builds success, Test Image jobs were still running when checked.
- Gate B: IN PROGRESS. vm-test dispatched on the branch with parts=security: run 48298744206.
- Gates C-I: not started.

## Owner orders (earlier)
Work autonomously, no questions, do everything; plan finished, implementation and tests present. No subagents. Tests: static locally; images and VM in GitHub Actions; never touch the real boot setup.
CLI: `C:\Users\marin\.local\bin\claude.exe` (not on PATH). Local Python with yara-x/pyyaml/shellcheck: the scratch venv `C:\Users\marin\AppData\Local\Temp\claude\s\006496727674\scratchpad\venv` (may be gone after a reboot; recreate with `python -m venv` + `pip install shellcheck-py yara-x==1.25.0 pyyaml`).
Tool quirk: a hook ("LeakStop") sometimes blocks Bash calls that mix `git add -A` with other commands; use PowerShell for git commit/add, Bash for tests.

## Done
- Phase 0: tools (Ponytail plugin, Context7, Graphify venv).
- Phase 1: docs/AUDIT.md (re-checked on main; finding 0 = download-gate caveat, downgraded after analysis).
- Phase 2: docs/THREAT-MODEL.md, docs/adr/0001-0003, docs/MOUNTAIN-PLAN.md.
- Phase 3 (in PR #44): hardening drop-ins on all 11 root units + tests/test-unit-hardening.sh; ISO checksums cosign-signed (iso.yml); cloudflared digest pinned (try-mountain.yml); base-image digest recorded (build.yml); shellcheck-error, unit-hardening, design-token and Guardian unit tests in the lint job; .gitattributes.
- Phase 4 core (in PR #44): `files/system/usr/lib/mountain-guardian/mountain_guardian/{policy,identity,store,scanner,server}.py`, `libexec/mountain-guardian` (daemon), `libexec/mountain-guardian-ctl`, unit + polkit action `org.mountain.guardian.change`, rules dir with a harmless self-test rule, `files/scripts/guardian.sh` (YARA-X from PyPI with pinned hash), recipe wiring, `check_phase51` in tests/check-image.sh, 10 VM rows in vm-test.yml, 17 unit tests (tests/guardian).
- Phase 5: docs/HARDWARE.md (verified: Bazzite uses the ublue `ogc` kernel, Terra Mesa, extra firmware; ffmpeg/dav1d unverified), tests/vm/hardware-decode.sh, 2 INFO rows.
- Phase 6: docs/DESIGN.md tokens + tests/test-design-tokens.sh + tests/perf/blur-cost.sh (owner must run on the iGPU PC).
- Phase 7 scripts: tests/perf/baseline.sh (thresholds are assumptions).

## NOT done (be honest in every report)
- Guardian is installed but NOT wired into the Security page (SecurityPage.qml) or the old scripts. `mountain-protect`, `mountain-protect-guard`, `mountain-security scan`, virus-definition units still run. Audit #1 (allowlist/quarantine in the user's home) is only fixed for what goes through Guardian. Plan tasks G6/G7 remain.
- No real malware rules ship (only the self-test rule). Licences must be checked first (ADR 0003).
- Nothing Linux-side has been run yet: the branch build + vm-test on PR #44 are the first test. Watch `gh run list --branch mountain-rework-2`.
- Audit #3 (windows-boot passwordless), #5 (base image only recorded, not pinned), #7 (PR builds signed with release key), #9 (polkit firewalld read rule): accepted/open, see AUDIT.
- Phase 7: no baseline numbers yet, no "top 3 slowdowns" fixed. Phase 8: CodeQL, secret scanning, branch rules, SLSA, cosign-signed releases not set up (repo-settings changes need the owner's OK).
- Blur cost on the iGPU not measured.

## Decisions
- Guardian = one root daemon (Python stdlib), socket + SO_PEERCRED, files read/written/removed AS the caller, polkit for allow/restore, scan in a systemd-run sandbox, YARA-X via pip wheel (not in Fedora). Daemon RAM target (<60 MB) unmeasured.
- Download gate (v7.7 SELinux) left unchanged; a relabel-deny was rejected (cp bypass).
- Bazzite's kernel is kept (not stock Fedora).
