# ADR 0002: Guardian orchestrates what Fedora already enforces; no custom kernel hooks

Status: decided by the owner ("do not write kernel hooks"); amended 2026-12-09 after finding the v7.7 download gate on `main`.

## Decision
The kernel-side enforcement stays the foundation: SELinux enforcing, the `mountain_download_t` download gate (a CIL policy module, not kernel code), Flatpak sandbox and portals, the signed read-only image, systemd sandboxing. Guardian is the one place that decides and keeps trust data: events in (files, persistence, Flatpak changes) -> one policy decision -> one verdict out: `allow`, `warn`, `quarantine`. Its allowlist and quarantine are root-owned; changing them needs polkit.

## What it does not do
It does not change the gate's SELinux policy. A denial of relabel to everything except a trust domain was considered and rejected (AUDIT #0): a script can still `cp` a held file to a clean folder, so the extra policy would not add protection and cannot be tested without a VM cycle.

## Trade-off we accept
Scanning is after the fact. For downloads the gate holds first and the scan happens on Trust, so the order is right. Interpreter-run scripts remain a documented gap. inotify can overflow: overflow means rescan by mtime (not built yet, see the plan).

## Honesty rule
UI and docs never say "detects all malware". The gate is kernel-enforced for executables from Downloads only; say that.
