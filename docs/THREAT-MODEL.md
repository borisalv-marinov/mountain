# Mountain threat model (Phase 2, 2026-12-09)

Drafted on Sonnet at the owner's request (no Opus switch). Re-check before Phase 4 code. Inputs: [AUDIT.md](AUDIT.md).

## What we protect
1. The user's files (home folders, snapshots).
2. The OS image integrity (what boots) and its update path.
3. The protection system itself (it must not be switchable or blind-able by what it watches).
4. Secrets: the image signing key, the repo's CI secrets. The image contains none (checked: `git log --all`, grep).

## Who attacks, and what they already have
| ID | Attacker | Starts with |
|----|----------|-------------|
| A1 | Malware run by the user (downloaded installer, script, macro, a Flatpak with broad permissions) | Code running as the user, in or out of a sandbox |
| A2 | Malicious web content / document exploiting a browser or viewer | Code in a Flatpak sandbox (Edge, Firefox) |
| A3 | Supply chain: base image, RPM repos, GitHub Actions, the ISO download, rules feed | Ability to change something we consume |
| A4 | Physical: stolen laptop, evil USB stick | Hands on the machine, powered off or on |
| A5 | Network: update MITM, hostile LAN | Packets |

Out of scope: a kernel exploit, firmware implants, a malicious Bazzite/Fedora maintainer with signing keys (we only pin and verify), nation-state targeting.

## Trust boundaries
user-session apps (untrusted) | Flatpak sandbox (stronger) | root daemons (trusted, must be sandboxed) | immutable image `/usr` (trusted, signed) | CI + registry (trusted, verified at install).

## Threats, today, and plan
| # | Threat | Today | Gap | Plan (task) |
|---|--------|-------|-----|-------------|
| T1 | A1 adds its own hash to the allowlist, empties quarantine, kills/overrides the watcher | Watcher in user unit; root guard restores service only | Trust data lives in user's home (audit #1) | Guardian: root daemon, root-owned state, user talks to it over a socket with SO_PEERCRED (G1-G3) |
| T0 | A1 script/macro un-gates its own payload (`chcon`, or `cp` to a clean folder) | Gate denies execute on download-labelled files for all domains | Code that already runs can copy or relabel; the gate cannot stop that (audit #0) | Accepted and documented. Guardian watches for new executables outside Downloads (heuristic, not a guarantee) |
| T2 | A1 persists (autostart, user service, .bashrc) | Detected and flagged (tests in vm-test.yml) | Detection is after the fact, per-user | Keep as a collector rule in the engine (G4) |
| T3 | A1 reads/encrypts user files | Nothing (kernel and user ID same) | Ransomware has no friction; snapshots are the only recovery | Keep read-only snapshots (exists); make them root-owned and not deletable by the user (verify, P3-8). Not solvable by a scanner. |
| T4 | A2 breaks out of a browser | Flatpak sandbox, SELinux, `mountain-flatpak-policy` tightens | Policy applied by a script, unverified at runtime | Guardian reports sandbox overrides; test that policy is applied (G2) |
| T5 | Root service abused after a bug | No unit sandboxing (audit #2) | All 9 units | systemd hardening drop-ins with `systemd-analyze security` score gate (P3-1) |
| T6 | A3 poisons the base image | Moving tag `bazzite:stable` (audit #5) | No pin/verify | Pin digest and verify its signature; Dependabot or scheduled bump PR (P3-4) |
| T7 | A3 tampers with the ISO | Checksum only (audit #4) | Unsigned | cosign sign ISO + SHA256SUMS (P3-3) |
| T8 | PR build signed with release key (audit #7) | Same key for PR and release | Branch image looks official | No signing on PR builds (P3-6) |
| T9 | A5 MITM on rules updates | No feed yet | Must not create one unsafely | Rules ship in the image (signed). Optional rules bundle: `cosign verify-blob` against baked-in `cosign.pub`, refuse otherwise (G5) |
| T10 | A4 evil USB | usbguard opt-in | Off by default | Keep; show state in Guardian UI (G6). Default stays a product decision. |
| T11 | A4 stolen disk | LUKS offered in ISO notes | Not enforced | Document; no engine work |
| T12 | A1 uses the Windows-boot polkit action | `allow_active=yes` (audit #3) | Passwordless root | Owner decision; recommend admin auth if it gets any wider |
| T13 | A scanner itself is the attack surface (malformed file hits YARA-X / ClamAV parser) | ClamAV runs in a sandbox helper (`sb` in mountain-security) | YARA-X not present yet | Scan only inside a transient unit: no network, read-only FS, memory and time caps, nobody uid (G5) |

## What Guardian will NOT be
- Not kernel-level and not pre-execution blocking: a file can run before the scan finishes. The defences that stop first execution are the Flatpak sandbox, SELinux and the immutable `/usr`. Guardian adds detection, quarantine, persistence alerts and honest status.
- Not "detects all malware". Rules catch what they describe; unknown threats are flagged only by the persistence and unverified-file heuristics.
- Not a replacement for updates.
