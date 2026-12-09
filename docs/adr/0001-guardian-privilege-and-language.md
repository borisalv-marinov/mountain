# ADR 0001: Guardian runs as one root daemon, written in Python first

Status: proposed (Sonnet draft, owner to confirm; Opus review recommended before Phase 4 code). Date: 2026-12-09.

## Context
Active Protection runs as the user it protects and keeps its trust data in that user's home (AUDIT #1). Five scripts decide threats independently (AUDIT #8). RAM goal is under 500 MB for the whole OS.

## Decision
One systemd system service `mountain-guardian`, sandboxed (no new privileges, read-only `/usr`, own state dir `/var/lib/mountain-guardian`, only the capabilities it needs). Users reach it through a Unix socket; the daemon identifies the caller with SO_PEERCRED and polkit for changes. Language: Python 3 standard library (already in the image, readable by the owner, no build step). Scanning stays in separate processes (`yr`), so Python is only glue.

## Alternatives
- Rust daemon: faster and smaller, but adds a toolchain, a build step in BlueBuild and code the owner cannot easily read. Revisit only if measured memory or CPU misses the goal.
- Keep the user-level watcher and harden it: cannot fix the same-UID problem.
- D-Bus service: nicer integration, more moving parts. Socket + CLI is enough for one UI.

## Consequences
`mountain-protect-guard` is deleted (a root daemon needs no watchdog). The user-session part shrinks to a notifier that only displays. The migration must keep the existing VM tests passing or replace them with equal ones.
