# Decisions made without asking (owner order: unattended, decide and write it down)

Format: date, decision, reason, how to undo. Newest last.

## 2026-12-09
1. **Work on `mountain-rework-2`, cut from `origin/main`**, not `v76-iso`. Reason: `v76-iso` was 71 commits behind the real main (v7.8 with the download gate). Undo: none needed; PR #43 closed.
2. **Keep the v7.7 SELinux download gate unchanged.** Reason: a relabel-deny does not stop `cp` to a clean folder (AUDIT #0); extra untestable policy, no real gain.
3. **Guardian is Python (stdlib) in one root daemon.** Reason: already in the image, readable by the owner, scan work stays in separate sandboxed processes (ADR 0001). Rust only if measured RAM/CPU misses the goal.
4. **YARA-X comes from PyPI with a pinned sha256 (wheel `cp39-abi3-manylinux_2_28_x86_64`).** Reason: not in Fedora repos (404 on packages.fedoraproject.org). The build fails if it does not import.
5. **ClamAV stays as a scan backend inside Guardian (deep scan only).** Reason: YARA-X with no shipped rules detects nothing real; removing ClamAV would lower protection. Guardian orchestrates both; the user-facing "scan" goes through Guardian.
6. **Bazzite's kernel is kept** (ublue `ogc`, not stock Fedora). Reason: handheld/controller support, akmods; replacing it is a large, unmaintained fork.
7. **No cosign signing of PR builds with a separate key (audit #7).** See AUDIT; decided in gate D.
8. **No Auto-fix**, no repo settings beyond the owner's pre-approved list.

## Audit items closed by a decision (each has a guard test in tests/test-audit-closed.sh)
- **#3 Windows boot without a password: kept.** Reason: it is the "Restart into Windows" convenience of a Windows-11-feel dual-boot PC; the root part only sets the one-time BootNext to the existing Windows entry and never reboots. Guard: it must stay the only passwordless polkit action. Undo: set `<allow_active>auth_admin</allow_active>` in org.mountain.windows-boot.policy.
- **#5 Base image tag moves: kept on purpose.** Reason: pinning a digest would freeze Bazzite's security updates; BlueBuild does not document digest pinning for `image-version` (unverified, so not tried). Control instead: each build records the base digest, and `:latest` is only published after the candidate passes the VM tests.
- **#7 PR builds signed with the release key: accepted.** Reason: the BlueBuild action requires `cosign_private_key`; a second key needs the owner's secret (not allowed to touch). Fork PRs get no secrets by GitHub default; the guard test forbids `pull_request_target` and `contents: write`.
- **#9 firewalld read-only grant: kept.** Reason: the Security page runs in a systemd --user service that is in no login session, so "active session" cannot be required; the grant covers read-only info actions only. Guard: the rules file may name exactly three action ids.
- **#6 Try-Mountain VM password `123`:** the owner's choice, left alone; it is a throw-away runner VM. The cloudflared download is now checked against its published digest.

## Gate H: GitHub settings (owner approved the list on 2026-12-09; nothing else was changed)
- Done and checked with `gh api`: CodeQL default setup (actions, python; no JS/TS: the repo's JS is a demo page), secret scanning and push protection (were already enabled), Dependabot alerts (HTTP 204) and security updates, version updates now also for the pip requirements of Guardian, and ruleset 29105512 on the default branch: no deletion, no force-push, a pull request is required (0 approvals, a solo owner cannot approve their own PR), the `Lint` check must pass, repository admins can bypass (so the owner is never locked out).
- Signed releases: images were already cosign-signed by the BlueBuild action; the ISO release now carries cosign-signed `SHA256SUMS` (iso.yml, runs on main only: NOT-TESTED until the next release).
- SLSA provenance: skipped. Reason: it needs the container build to run in slsa-github-generator's reusable workflow; the BlueBuild action builds the image, so this is a rewrite of the build, not a simple add. Revisit if the build moves to plain `docker build`.

## Old protection pieces: what is removed, what stays (audit #8, decided 2026-12-09, before the VM re-test)
- **Stays: `mountain-protect-guard`.** It is not an antivirus. It is the root watchdog that puts the user-level watcher (`mountain-protect daemon`) back when a program of the user stops, freezes or overrides it. Guardian answers requests; it does not watch folders. Removing the guard would let any user-level program switch Active Protection off, which is a loss of protection, so it is kept.
- **Stays: the three virus-definition units.** ClamAV is still the detector that finds real malware (Guardian's YARA-X ships only a self-test rule: docs/RULES-LICENCES.md). They keep ClamAV's signatures current.
- **Moved to Guardian (done, TESTED-IN-CI with a fake Guardian; VM proof pending):** the quarantine, the allowlist ("keep this file", restore) and the "is this content allowed" check. The old per-user folder and `allowed` file are no longer trusted while Guardian is up and are NOT imported.
- **Kept on purpose as the rollback:** the old per-user code paths in `mountain-security` and `mountain-protect` (used when `MOUNTAIN_GUARDIAN=0` or the daemon is not running). Removing them is a later cleanup, after the owner has used Guardian for a release.
- Result for audit #8: one policy and one store (Guardian) instead of four trust stores; the processes that still exist each have one job (watch, scan with ClamAV, keep it alive, decide and store).
