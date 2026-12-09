# Mountain audit, Phase 1 (2026-12-09, branch mountain-rework)

**Re-based 2026-12-09:** the first pass ran on the stale `v76-iso` line. Everything here was re-checked on `origin/main` (307c158, v7.8: download gate, `mountain-gate`, `mountain-dns`). Findings 2-10 still hold, finding 1 is reshaped, and a more serious finding 0 was added.

Scope: shell scripts, systemd units, polkit, SELinux, QML, BlueBuild recipes, CI, signing and updates.
Method: shellcheck on all 78 shell scripts (stdin, CR stripped), manual reading of every unit, polkit file, libexec script that runs as root, all 5 workflows and the recipes. Graphify graph rebuilt (1182 nodes).
**Not done / not verified:** `systemd-analyze security` and SELinux runtime state need a running Linux (VM or CI), so units were judged by reading, not scored. QML was only searched, not audited line by line. No script was executed.

Result in one line: the scripts are careful (shellcheck: 0 errors, 65 minor warnings, no quoting or injection bugs found; secrets scan clean; Actions are SHA-pinned; workflow permissions are minimal). The weak points are design, not typos.

## Top 10, most serious first

**0. Medium (the documented gap is wider than written): the download gate stops a double-clicked program, not a script.** The gate (SELinux `mountain-gate.cil`, v7.7) denies execute on `mountain_download_t` for every domain, but it does not stop *relabeling* ("Trust" is `chcon -t user_home_t` run as the user, [mountain-gate](../files/system/usr/libexec/mountain-gate) `trust()`), and a copy takes its folder's label. So code that can already run (a script through an interpreter, a macro) can `chcon` the real payload or just `cp` it to a clean folder, no click and no password. I considered denying relabel to everything except a trust domain and decided **not** to: the `cp` route stays open, so it would add policy that cannot be tested here and no real protection. What helps is detection of a new executable appearing outside Downloads (Guardian persistence/file events) and keeping the claim honest: the gate protects against drive-by double-click, not against code that already runs.

| # | Severity | Finding | Where |
|---|---|---|---|
| 1 | High (design) | **Active Protection runs as the user it protects, and keeps its trust data in that user's home.** The allowlist (`allowed`, sha256 of "trusted" files), the quarantine, and the unverified list live in `~/.local/share/mountain/`. Any program running as the user can append its own hash to `allowed` and is never flagged, or empty the quarantine. The root guard only restores the service being stopped, not this data. The watcher is `inotifywait`; there is no handling for watch limits or event overflow (grep finds none), so a flood of file events can hide a drop. | [mountain-protect:11-16](../files/system/usr/libexec/mountain-protect), [mountain-protect-guard](../files/system/usr/libexec/mountain-protect-guard), [mountain-protect.service](../files/system/usr/lib/systemd/user/mountain-protect.service) |
| 2 | High (design) | **Every root service has zero sandboxing.** None of the 9 system units sets NoNewPrivileges, ProtectSystem, ProtectHome, PrivateTmp, CapabilityBoundingSet or similar. Worst: `mountain-protect-guard` is a root bash loop that runs forever and `runuser`s into user sessions; `mountain-virus-definitions` runs freshclam from the network as root (it drops to `clamupdate` by config, but the unit does not enforce that). Needs `systemd-analyze security` in a VM to score. | [system/*.service](../files/system/usr/lib/systemd/system) |
| 3 | Medium | **Windows boot: root action with no password.** `org.mountain.windows-boot` has `allow_active=yes`, so any process in the signed-in session can set the one-time EFI BootNext as root. Impact is small (boots Windows once, no reboot by itself), but it is a passwordless root action on firmware variables. Product choice: keep for the "restart into Windows" convenience, or require admin. | [org.mountain.windows-boot.policy](../files/system/usr/share/polkit-1/actions/org.mountain.windows-boot.policy), [mountain-windows-boot](../files/system/usr/libexec/mountain-windows-boot) |
| 4 | Medium | **The installer ISO is not signed.** Images are cosign-signed, but the ISO release has only `SHA256SUMS` published in the same release, so it proves nothing against a tampered release. Anyone installing from the ISO starts from an unauthenticated file. | [iso.yml:150-155](../.github/workflows/iso.yml) |
| 5 | Medium | **Base image is a moving tag.** `ghcr.io/ublue-os/bazzite:stable` is not pinned to a digest and its signature is not checked in the recipe, so the daily 06:00 build ships whatever upstream pushed, signed with your key afterwards. | [recipe.yml:6-7](../recipes/recipe.yml) |
| 6 | Medium | **"Try Mountain" runner VM.** `cloudflared` .deb is downloaded with curl and no checksum; the VM is reachable through a public quick-tunnel protected only by a VNC password cut to 8 characters; the guest user `mountain` is in `wheel` with password `123`. Throwaway VM with KVM isolation, but it runs inside a CI runner that holds `packages: read`. | [try-mountain.yml:50-54, 75, 107, 156](../.github/workflows/try-mountain.yml) |
| 7 | Low-Med | **Pull-request builds sign and push with the release key.** `build.yml` runs on `pull_request` with `packages: write`, `id-token: write` and `SIGNING_SECRET`. Fork PRs get no secrets (GitHub default), but same-repo branches produce `br-*` images carrying the production signature, which the signed-image policy trusts the same as `latest`. | [build.yml:11, 91-116](../.github/workflows/build.yml) |
| 8 | Design debt (goal 3) | **Five overlapping protection pieces, no single policy.** `mountain-protect` (user watcher + heuristics), `mountain-protect-guard` (root watchdog, polls every 5 s and spawns `loginctl` each loop despite its "no process started" comment), `mountain-security scan` (clamscan CLI), `mountain-virus-definitions` x3 units (ClamAV updates), `mountain-usbguard`, plus firewall and flatpak-policy scripts. Each has its own state and its own decisions. This is the input to the Phase 2 single-engine design. | libexec/mountain-{protect,protect-guard,security,usbguard,firewall,flatpak-policy}, units above |
| 9 | Low | **Polkit rule is broader than its comment.** Read-only firewalld info is granted to any account with uid 1000-59999 even when not in an active local session (by design for the user service), via `polkit.spawn("id -u")` per request. Read-only, but it is a standing grant. | [60-mountain.rules:5-12](../files/system/usr/share/polkit-1/rules.d/60-mountain.rules) |
| 10 | Low | **Repo hygiene.** No `.gitattributes` while the dev machine has `core.autocrlf=true`: a CRLF script slipping in breaks its shebang on Linux (index is clean today, 0 CRLF files). Dependabot covers only GitHub Actions (not the base image or npm/pip). One 1749-line `vm-test.yml` is hard to review. CodeQL / secret scanning / branch rules not verified (needs `gh` repo settings check in Phase 8). | [.github/dependabot.yml](../.github/dependabot.yml), [vm-test.yml](../.github/workflows/vm-test.yml) |

## Checked and fine
- No secrets or private keys tracked (cosign.pub only; `cosign.key` ignored). `git log --all` shows no key file ever added.
- `files/iso/test.ks` (password 123, NOPASSWD sudo) is test-only; the release ISO uses `post-signed.ks` only.
- Root scripts that take input validate it (`mountain-security repair-etc` rejects `..` and requires an image default; on/off args are regex-checked; `PKEXEC_UID` is checked numeric).
- Actions pinned by commit SHA; `iso.yml` and `vm-test.yml` use minimal permissions.
- Sysctl and kargs hardening (ptrace, kptr, bpf, kexec, slab_nomerge...) is sound and documented.
- `mountain-signed-origin` converts a rebase-installed PC to a signature-enforced origin; the first rebase must be unverified (trust on first use, unavoidable, documented in the README).

## shellcheck summary
0 errors. 65 warnings: SC2034 x23 unused vars, SC1007 x18 (`VAR= cmd` style), SC2206 x4 (hwsim.sh test), SC2164 x4 (`cd` without `|| exit` in tests), SC2010 x4 (`ls | grep` in mountain-previous-versions, -security, -snapshot), SC1090 x4, SC2155 x2, SC2088 x2, SC2174 x1 (mountain-protect:131 `mkdir -m -p`), SC2062 x1. None security-relevant.

## Phase 3 candidates (smallest safe fix, each with a check)
1. #2: add a common hardening drop-in set to the root units, verified by `systemd-analyze security` in the VM/CI (exposure score before/after).
2. #1 stopgap before Guardian: keep the allowlist and quarantine hash list root-owned (written only through the pkexec path) and make the watcher handle event overflow. Full fix belongs to the Phase 4 design.
3. #4: cosign-sign the ISO and SHA256SUMS in `iso.yml`.
4. #5: pin the base image digest and verify its signature in the build.
5. #6: verify the cloudflared checksum; replace the fixed `123` password with a generated one.
6. #7: stop signing PR builds with the release key (build, do not sign, or use a separate key).
7. #10: add `.gitattributes` (`* text=auto eol=lf`).
