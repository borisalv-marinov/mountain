# Skills playbook (saved verbatim from the owner's brief, 2026-12-09)

After any /clear, read this file and PROGRESS.md instead of asking the owner.

HOW TO WORK
- New branch `mountain-rework`. Never touch main, never force-push, never merge. Commit every small step. Push the branch and open one PR per phase with `gh` (not the GitHub MCP server).
- Test only in QEMU or a VM. Never touch my real boot setup, disks or partitions.
- Don't stop to ask questions. Use what I told you, write assumptions into the plan, keep going. Stop only for: irreversible or destructive actions, anything needing my passwords, keys or payment, or 2 failed fixes on the same problem (then tell me what you learned).
- Update PROGRESS.md after every step (checklist, current step, decisions, assumptions, open problems). After each phase tell me to run /usage and /clear, then say "continue".
- Save usage: read only what you need, use the Graphify graph before reading files, no subagents.
- MODEL ESCALATION: You run on Sonnet. You cannot switch models. Stop and tell me to switch to Opus with /model when: (1) Phase 2 design and threat model, (2) the Guardian design in Phase 4 before any code, (3) a security finding where you are not sure the fix is safe, (4) two failed fixes on the same problem, (5) the final review of Phase 4. Before stopping, write a 5-line summary of the problem in PROGRESS.md so Opus starts with little context. After Opus answers I switch back to Sonnet.

SKILL PLAYBOOK. Use a skill only in its phase. Before installing any tool, read its README, SKILL.md and hooks, tell me in one line if anything runs commands or uses the network, and skip anything unsafe. Use each README for exact install commands (use the `claude plugin` CLI and shell, not slash commands). Install a phase's tools at the start of that phase and tell me to disable them after. "MILESTONE ONLY" = run only when I say "milestone check".

ALWAYS ON
- Ponytail (DietrichGebert/ponytail): every coding task, keeps code minimal. Must be a plugin, not a copied file.
- Graphify (`uv tool install graphifyy`, double y; then `graphify install`): Phase 1 run `/graphify . --code-only`; after big changes run `graphify --update`. Use the graph before reading files.
- Context7: whenever you use a library or API (Linux, Mesa, Rust crates, YARA-X, cosign), so you don't guess.
- /usage, plus token-usage:report or explain-usage if present: end of every phase.

WORKFLOW (Superpowers)
- brainstorming + writing-plans: Phase 2 only.
- using-git-worktrees: start of each phase.
- test-driven-development: every code change in Phases 3-7.
- executing-plans: run the plan inline. NEVER use subagent-driven-development or dispatching-parallel-agents (subagents burn my Pro usage).
- systematic-debugging: on any failure, before fixing.
- verification-before-completion: before every "done".
- requesting-code-review: end of each phase, on that phase's diff, inline.
- finishing-a-development-branch: end of each phase, then open the PR.

SECURITY
- /security-review (built-in): before every commit touching C, networking, permissions or Guardian.
- agamm/claude-code-owasp: always-on reference in Phases 3-4 and for backend or update code.
- Trail of Bits (github.com/trailofbits/skills), install only these:
  c-review (Phases 1 and 3, on C files); sharp-edges and insecure-defaults (Phases 3-4, APIs and config); static-analysis (Phase 3); supply-chain-risk-auditor (Phases 4 and 8, dependencies); differential-review (on each PR diff); yara-authoring (Phase 4, rules); rust-review (when Rust code exists); zeroize-audit (Phase 4, if keys or secrets sit in memory).
- owasp-security-audit (Ayman Benmada): Phase 4, once, on the backend and update service.
- ateam-security-audit (audit, security-fix, security-verify): end of Phase 4. Audit Guardian, fix one finding at a time, rescan.
- Claude Security plugin (claude-security@claude-plugins-official): MILESTONE ONLY, `low` effort, one subsystem at a time. /claude-security:threat-model once in Phase 2; attack-surface-analysis at the end of Phase 4. Never high effort.
- finecomb: MILESTONE ONLY, once, on the Guardian directory only, after Phase 4. Heaviest skill.
- review-council: MILESTONE ONLY, once at the end of Phase 4 and Phase 8. It is multi-agent.

UI (Phase 6)
- frontend-design (official): start of Phase 6, before writing DESIGN.md.
- Impeccable (pbakaus/impeccable): run `npx impeccable detect src/` after every UI change (free, no tokens). Use critique or polish on one component at a time. No live or overdrive modes.
- emilkowalski/skills: motion (window open/close, snap, menus).
- make-interfaces-feel-better: final pass per component (radii, shadows, hit areas, alignment).
- Dammyjay93/interface-design: optional, records design decisions across sessions.
- VectorLab (VectorLabAU/skills): ONLY spacing, typography, motion, reduced-motion, keyboard, colour-palette, surfaces. NOT its anti-slop skill (it bans glass blur, which I want on shell chrome).
- a11y-enforcer and design:accessibility-review (if installed): before each UI PR (3:1 contrast on glass, keyboard, reduced motion). design:design-system and design:design-handoff keep DESIGN.md consistent.
- perf-profiler and snagly:performance-audit: only for web-view parts of the UI.
- References, not installs: daedalOS (MIT) for Windows 11 shell behaviour; microsoft/fluentui-system-icons (MIT); Fluent 2 spacing and radii. Puter is AGPL: look, don't copy. wmkit (snap layouts): test before depending on it.

PROTECTION ENGINE (Phase 4)
- YARA-X is the main scanner. ClamAV is optional, off by default, in a sandboxed process. Signed updates with Sigstore cosign. MalwareBazaar and VirusTotal feeds only after checking the licence (the VirusTotal free API is not for commercial use). Never claim it detects all malware or does kernel-level protection.

SPEED (Phase 7)
- My own PASS/FAIL script, with perf, systemd-analyze and Tracy for profiling.

GITHUB (Phase 8)
- `gh` CLI. Plain Actions for tests and linting. claude-code-action@v1 only as a manual @claude job with a --max-turns cap, never on every push. Dependabot, secret scanning, CodeQL (verify the setup), branch rules, cosign signed releases, SLSA level 2 as the target.

ENGINEERING (if installed)
- engineering:architecture (one ADR per big decision, Phase 2), engineering:testing-strategy (Phase 2), engineering:tech-debt (end of Phase 3), engineering:deploy-checklist (Phase 8).

DO NOT USE unless I ask: CodeGraph, code-review-graph, Serena, Repomix (duplicates of Graphify); taste-skill, ui-ux-pro-max, sumi (landing-page tools); the GitHub MCP server.

## Phases (from the same brief)
0 Install the tools above. 1 Map the repo and audit; write the top 10 problems with file and line to docs/AUDIT.md. 2 Design and plan (Opus): docs/MOUNTAIN-PLAN.md with architecture, the one protection engine (events in, one policy decision, one verdict out), small tasks, files and tests. 3 Fix the audit's top security problems, smallest safe fix with a test or sanitizer build; new code in Rust where practical; cut assembly where C or Rust can replace it. 4 Guardian (design on Opus first): one daemon, one policy engine, one UI; order: app identity, permissions, quarantine, signed updates, then YARA-X scanning; merge or remove the old antivirus pieces. 5 Hardware: standard kernel, firmware, Mesa, a supported-hardware list, software decode fallback (dav1d), a VM test checklist. 6 UI: write DESIGN.md first (4px grid, Fluent radii, material tokens base/flyout/float/scrim each with a solid fallback, motion timings, reduced-motion and a transparency toggle); Windows 11 behaviour, Mac-style glass on shell chrome only, solid surfaces for content, max 3 blurred surfaces at once, never animate blur. 7 Speed: baseline first, then fix only the top 3 slowdowns. 8 GitHub and release.

GOAL: Rework Mountain into its own OS that (1) feels like Windows 11 but looks like macOS (glossy, polished, not AI-slop); (2) is fast and secure above all; (3) has ONE unified protection system replacing the old overlapping antivirus pieces; (4) has a secure backend (signed updates, no secrets in the image); (5) runs on as many machines as possible using the standard Linux kernel, linux-firmware and Mesa, no drivers of my own, with a software video-decode fallback; (6) uses GitHub efficiently.
