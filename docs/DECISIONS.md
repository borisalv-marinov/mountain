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
