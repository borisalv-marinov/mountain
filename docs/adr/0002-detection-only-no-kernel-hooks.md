# ADR 0002: Guardian orchestrates what Fedora already enforces; no custom kernel hooks

Status: decided by the owner ("do not write kernel hooks"); amended 2026-12-09 after finding the v7.7 download gate on `main`.

## Decision
The kernel-side enforcement stays the foundation: SELinux enforcing, the `mountain_download_t` download gate (a CIL policy module, not kernel code), Flatpak sandbox and portals, the signed read-only image, systemd sandboxing. Guardian is the one place that decides and reports: events in (new/changed files, persistence, Flatpak changes, gate refusals) -> one policy decision -> one verdict out: `allow`, `warn`, `hold` (gate label stays), `quarantine`.
Guardian owns the *trust decision*: it is the only thing allowed to relabel a held file (through a dedicated SELinux trust domain), after a scan and a polkit-confirmed user action.

## Trade-off we accept
Scanning is after the fact. For downloads the gate holds first and the scan happens on Trust, so the order is right. Interpreter-run scripts remain a documented gap. inotify can overflow: overflow means rescan by mtime.

## Honesty rule
UI and docs never say "detects all malware". The gate is kernel-enforced for executables from Downloads only; say that.
