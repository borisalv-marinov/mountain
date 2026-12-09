# PROGRESS (mountain-rework)

After /clear: read this file and docs/SKILLS-PLAYBOOK.md, then continue. Branch: `mountain-rework` (cut from v76-iso, 2026-12-09).

## Current step
Phase 0: tools. Next: Phase 1 (graph update + audit).

## Checklist
- [x] Branch `mountain-rework` created (never touch main, no force-push, no merge)
- [x] docs/SKILLS-PLAYBOOK.md saved
- [x] PROGRESS.md created
- [ ] Phase 0 tools (see below)
- [ ] Phase 1 map + docs/AUDIT.md
- [ ] Phase 2 design + docs/MOUNTAIN-PLAN.md (OPUS)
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
- Premise mismatch above: owner should confirm "no C/asm exists" (checked with git ls-files on this branch).
