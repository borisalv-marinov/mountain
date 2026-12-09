# ADR 0002: Guardian detects and quarantines after write; no kernel hooks

Status: decided by the owner ("do not write kernel hooks"). Date: 2026-12-09.

## Decision
Use what Fedora already ships: SELinux enforcing, Flatpak sandbox and portals, the signed read-only image, systemd unit sandboxing. Guardian adds events in (new/changed files via inotify, autostart/persistence changes, Flatpak installs, unit status), one policy decision, one verdict out (allow, warn, quarantine).

## Trade-off we accept
A scan can finish after the file ran. Pre-execution blocking would need fanotify permission events or fapolicyd, i.e. a kernel-facing hook; that is out of scope. inotify can overflow: the engine treats overflow as "rescan the watched folders by mtime".

## Honesty rule
UI and docs never say "detects all malware" or "kernel-level protection".
