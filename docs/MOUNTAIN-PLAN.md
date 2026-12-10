# Mountain rework plan (Phase 2, 2026-12-09)

Inputs: [AUDIT.md](AUDIT.md), [THREAT-MODEL.md](THREAT-MODEL.md), ADRs [0001](adr/0001-guardian-privilege-and-language.md) [0002](adr/0002-detection-only-no-kernel-hooks.md) [0003](adr/0003-rules-signing-and-feeds.md). Branch `mountain-rework-2` (worktree `C:\Users\marin\Desktop\mountain-rework`), cut from `origin/main` 307c158 (v7.8). The first branch `mountain-rework` was cut from the stale `v76-iso` and is superseded. One PR per phase against `main` (never merged by me).
Drafted on Sonnet at the owner's instruction; the owner then ordered autonomous execution, so the Guardian gate is lifted. An Opus review of section 2 is still recommended.

## 0. Reality check (changes to the original brief)
- Mountain is a config layer on Bazzite: QML, shell, systemd, YAML. "Own OS" means own *behaviour and look*, not own kernel or drivers (matches goal 5).
- "ONE unified protection system" is scoped to: one daemon, one policy decision point, one UI, one state store for **file/app threats and persistence**. Firewall and USB guard stay separate OS features (different jobs); Guardian only *shows* their state. Merging them into the engine would add code and no protection.
- No custom kernel hooks (ADR 0002). The v7.7 SELinux download gate already holds downloaded programs in the kernel; Guardian does not replace it or change its policy (AUDIT #0 explains why); it keeps the trust data root-owned and adds scanning, persistence alerts and one UI. Sandbox + SELinux + signed image stop first execution; the gate holds downloads.
- The existing owner design (memory: security-model) is kept: protection a program running as the user cannot switch off, low RAM, no stutter. fapolicyd, clamd on-access and eBPF tools were rejected by the owner and stay rejected.

## 1. Targets (each has a PASS/FAIL check, see section 4)
| Goal | Measurable target |
|------|-------------------|
| Secure | Root-service exposure score from `systemd-analyze security` drops from the Phase 3 baseline to <= 5.0 average (MEDIUM) and no unit "UNSAFE"; Guardian trust data not writable by the user |
| Fast | Boot to desktop and idle RAM measured first (Phase 7 baseline); idle RAM under 500 MB (owner's earlier goal); fix only the top 3 slowdowns |
| One protection system | Old scripts deleted: `mountain-protect-guard`, `mountain-protect`, scan parts of `mountain-security`, 3 virus-definition units |
| Secure backend | ISO and images cosign-signed, base image pinned and verified, no signing key in PR builds, zero secrets in the image |
| Wide hardware | Standard kernel, linux-firmware, Mesa from Bazzite; software decode fallback verified; written supported-hardware list |
| Looks like macOS, feels like Windows 11 | DESIGN.md tokens; KWin blur cost measured on the owner's iGPU; max 3 blurred surfaces |

## 2. Guardian design (one page)
```
 collectors (events in)            engine (one decision)          verdict out
 ---------------------             ---------------------          -----------
 file watcher: new/changed   -->   normalize to Event      -->    allow
   files in home, /tmp,            {kind, path, uid,              warn   (notify, list in UI)
   downloads, USB                   identity, ts}                 quarantine (root-owned dir)
 persistence: autostart,     -->   identity.classify()
   user units, .bashrc             policy.decide(event, id)       one store: /var/lib/mountain-guardian
 flatpak: installs, override -->   scan.yara(path) if needed        events.log (append-only), allowlist,
   changes, permissions            -> verdict                       quarantine/, state.json (root-owned)
 sandbox status (SELinux,
   firewalld, usbguard: read)
```
- **Process:** `mountain-guardian.service`, root, systemd-sandboxed, Python 3 stdlib. Socket `/run/mountain-guardian.sock` (mode 0666 for read calls; every request carries SO_PEERCRED uid; state changes go through polkit actions `org.mountain.guardian.*`, auth_admin).
- **Identity (G2):** a file/process is one of: `image` (in `/usr`, ostree-verified), `flatpak:<app-id>` (path under `/var/lib/flatpak/app` or `~/.var/app`, or `/proc/PID/root/.flatpak-info`), `user` (everything else). Policy only trusts `image` and signed rules.
- **Policy (G3):** one file `/usr/share/mountain-guardian/policy.toml`, data not code: event kind x identity x scan result -> verdict. `/etc/mountain-guardian/policy.d/` overrides, root only. Flatpak permission checks use `flatpak info --show-permissions` / `flatpak override --show`: flag `filesystem=host`, `--device=all`, session-bus talk to `org.freedesktop.Flatpak`.
- **Quarantine (G4):** root-owned dir, files moved with `os.rename` (same fs) or copy then unlink, mode 0400, name = sha256. Restore and "allow" are polkit auth_admin actions; allowlist is root-owned. **The old user-owned allowlist and quarantine are NOT imported** (they are untrusted by definition); a one-time notice tells the user to re-allow.
- **Scanner (G5):** `yr scan --output-format=ndjson --compiled-rules rules.bin FILE`, run in a transient unit (`systemd-run`): no network, read-only FS, `MemoryMax`, `RuntimeMaxSec`, unprivileged uid, only the file bound in. ClamAV is a second optional backend (off by default) in the same unit.
- **Updates (G5):** rules compiled at image build and shipped in the image. Optional bundle: `cosign verify-blob --key /usr/share/mountain/cosign.pub`; unverified = refused.
- **UI (G6):** the existing `SecurityPage.qml` calls `mountain-guardian-ctl` (JSON over the socket). A user-session `mountain-guardian-notify` only displays events for its uid; it holds no trust.
- **Overflow:** inotify overflow or watch-limit hit = log an `overflow` event and rescan watched folders by mtime. A rescan is slow but never blind.
- **Failure behaviour:** daemon down -> UI shows "Protection stopped" (not green). Scanner crash/timeout -> verdict `warn: could not scan`, never `allow`.
- **Known limits (shown in UI text):** after-the-fact detection; unknown malware is only caught by heuristics; does not read files it cannot access.

## 3. Phases, tasks, files, checks
Convention: one commit per task; TDD where there is logic; `shellcheck` and `tests/prepush.sh` before each commit; `/security-review` before commits touching permissions/Guardian; PR at the end of each phase with `gh`.

### Phase 3: fix the audit's top findings (smallest safe fix)
| Task | Fix | Files | Check |
|------|-----|-------|-------|
| P3-0 | Record baselines: `systemd-analyze security` per unit in a VM, shellcheck count | `tests/vm/` (new `unit-security.sh`) | Baseline file committed |
| P3-1 (#2) | Hardening drop-ins for the 9 root units; guard stays minimal-change (it is deleted in G7) | `files/system/usr/lib/systemd/system/*.service.d/10-hardening.conf` | Static test `tests/test-unit-hardening.sh` (every unit has the directives or a written exemption) + score gate in VM; each unit still starts (VM) |
| P3-2 (#4) | cosign-sign ISO and SHA256SUMS | `.github/workflows/iso.yml`, `README.md` verify text | Workflow run; `cosign verify-blob` documented and run once |
| P3-3 (#5) | Pin base image digest + verify signature; weekly bump PR | `recipes/recipe.yml`, new `.github/workflows/bump-base.yml` | Build passes with digest; need to confirm BlueBuild syntax with Context7 first |
| P3-4 (#6) | cloudflared checksum; generated VM password | `.github/workflows/try-mountain.yml` | Dry workflow run (manual) |
| P3-5 (#7) | PR builds are not signed with the release key | `.github/workflows/build.yml` | A PR build runs; image has no release signature |
| P3-6 (#10) | `.gitattributes` (`* text=auto eol=lf`), shellcheck in the lint job, Dependabot for pip/npm if any | `.gitattributes`, `.github/workflows/build.yml`, `.github/dependabot.yml` | CI lint job passes; `git ls-files --eol` shows 0 CRLF |
| P3-7 (#3, #9) | Owner decision on windows-boot `allow_active`; narrow the firewalld info rule to active local sessions plus the one user-service case | `files/system/usr/share/polkit-1/...` | `tests/test-windows-boot.sh` still passes; new test for the rule via `pkcheck` in VM |
| P3-8 | shellcheck cleanups worth doing (SC2010 x3, SC2174) | libexec scripts | shellcheck 0 warnings in those files |
Not in Phase 3 on purpose: audit #1 (needs Guardian; a stopgap would be thrown away). Accepted risk until Phase 4: the allowlist can be forged by user-level malware.
End of phase: `engineering:tech-debt`, `requesting-code-review` inline, PR.

### Phase 4: Guardian (order fixed by the owner: identity, permissions, quarantine, signed updates, YARA-X)
| Task | Deliverable | Files | Check |
|------|-------------|-------|-------|
| G1 | Daemon skeleton, socket, SO_PEERCRED, `guardian-ctl status`, unit with sandbox | `files/system/usr/libexec/mountain-guardian`, `.../mountain-guardian-ctl`, `.../system/mountain-guardian.service` | Python unit tests for the pure parts (`tests/guardian/`, run locally); VM test: socket answers, uid reported correctly, user cannot write `/var/lib/mountain-guardian` |
| G2 | `identity.classify` | same package | Table-driven tests: image path, flatpak path, user path, symlink-out-of-flatpak, `..` |
| G3 | `policy.decide` + `policy.toml` + Flatpak permission checks | `/usr/share/mountain-guardian/policy.toml` | Table tests: every (kind x identity x scan) row has a verdict; unknown -> `warn`; a fuzz-ish test of malformed policy files fails closed |
| G4 | Root-owned allowlist and quarantine, polkit-confirmed allow/restore (fixes AUDIT #1). **Built** in `mountain_guardian/store.py` + `server.py`. SELinux trust-domain idea dropped (AUDIT #0) | `org.mountain.guardian.policy`, rules | VM: user cannot delete or edit quarantine/allowlist; restore needs admin; EICAR-like harmless test string quarantined |
| G5 | YARA-X scanner unit, rules build step, optional ClamAV, cosign-verified bundle | recipe module + `files/scripts/guardian-rules.sh`, `files/system/usr/lib/systemd/system/mountain-guardian-scan@.service` | Own harmless test rule matches a test file; scanner unit cannot reach network (VM `curl` fails inside); tampered bundle refused; timeout -> `warn` |
| G6 | UI: `SecurityPage.qml` switched to the ctl, notifier unit | `.../org.mountain.settings/contents/ui/SecurityPage.qml`, `mountain-guardian-notify` | `tests/check-qml-syntax.sh`; VM screenshot flow in `tests/vm/` |
| G7 | Remove old pieces, migrate tests | delete `mountain-protect*`, scan parts of `mountain-security`, 3 virus-definitions units, update `tests/test-protect*.sh`, `tests/test-security-*.sh`, `vm-test.yml` blocks that grep `ap_unverified` | Whole existing suite green or replaced 1:1; nothing references deleted files (`grep`) |
| G8 | Measure: idle RAM and CPU of daemon, scan latency, rules memory | `tests/perf/guardian.sh` | Daemon idle RSS under 60 MB (assumption, to measure); if missed, only then consider Rust |
Skills here: agamm/claude-code-owasp, insecure-defaults, sharp-edges, yara-authoring, supply-chain-risk-auditor (all read first), `owasp-security-audit` once, then `ateam-security-audit` (audit, fix one at a time, verify). MILESTONE-only ones wait for the owner's "milestone check".

### Phase 5: hardware (verify, do not rebuild)
H1 In a VM and from Bazzite docs: kernel version, `linux-firmware`, Mesa version, VA-API, ffmpeg decoders (`ffmpeg -decoders`) on the built image; record in `docs/HARDWARE.md`. H2 Software decode: confirm `libdav1d` present and Haruna/mpv fall back to software when VA-API fails (VM has no GPU, so this is testable there). H3 `docs/HARDWARE.md` supported list: what Bazzite supports + what Mountain tested + what is known not to work (NVIDIA via the separate image). H4 VM test checklist (`docs/VM-CHECKLIST.md`): QEMU configs for BIOS/UEFI, virtio-gpu, no-GPU. Check: a script prints PASS/FAIL for decoders and renderer in the VM.

### Phase 6: UI
U1 `docs/DESIGN.md`: 4px grid, Fluent radii, material tokens (base, flyout, float, scrim) each with a solid fallback, motion timings, reduced motion, transparency toggle, max 3 blurred surfaces, never animate blur. U2 Token file for QML (one `Tokens.qml`) and a lint test that new QML uses tokens, not literals (extend `tests/shadowcheck.py`). U3 **Blur cost on the owner's iGPU**: `tests/perf/blur-cost.sh` runs on the real machine (inside the running OS), sampling frame time/GPU busy with blur on vs off; I cannot run this on the CI VM (no iGPU), so the owner runs it and reports numbers. U4 contrast check 3:1 on glass backgrounds (`a11y-enforcer` is for web code, so for QML this is a script over the token colours). Impeccable and frontend-design apply only to web views (`try/mountain.html`).

### Phase 7: speed
S1 `tests/perf/baseline.sh`: boot time (`systemd-analyze`), idle RAM, services at idle, Guardian cost; PASS/FAIL thresholds in a file. S2 fix only the top 3. Check: before/after table in `docs/PERF.md`.

### Phase 8: GitHub and release
R1 CodeQL for `actions` and `python` (it does not analyse shell or QML; say so). R2 secret scanning and push protection via `gh api` **after the owner confirms** (changes repo settings). R3 branch rules on `main` (owner confirms). R4 cosign-signed releases; SLSA level 2 via the official generator (verify current setup). R5 manual `@claude` job with `--max-turns` cap only if the owner wants it. R6 `engineering:deploy-checklist`.

## 4. Test strategy (short)
- Local (Windows, Git Bash): shellcheck, QML syntax stubs, Python unit tests of pure logic, workflow-pin test, `tests/prepush.sh`.
- GitHub Actions: image build + `check-image.sh` publish gate, then `vm-test.yml` boots the image in QEMU for behaviour (sockets, polkit, SELinux, sandbox).
- Owner's PC, no risk to boot setup: only read-only perf measurement scripts run inside the installed OS; nothing touches disks or boot.
- Never claimed done without a run (`verification-before-completion`). Things that cannot be run here are named as untested.

## 5. Risks and my critique of the brief
1. The brief's phases are big. Phase 4 is the real product; if usage runs short, finish G1-G4 (root-owned trust data) before anything else: that alone fixes audit #1.
2. Python for a root daemon is fine only because scanning is out-of-process and the surface is small. Any parsing of file contents in Python is forbidden by design.
3. The UI has two jobs (Windows-11 feel, macOS look). Heavy blur costs on weak iGPUs; the transparency toggle and solid fallbacks are not optional.
4. Public feeds (MalwareBazaar, VirusTotal) add network code and licence risk for little v1 value. Deferred.
5. A single signing key for images and ISO is a single point of failure. Key rotation and storage are the owner's job (never put it in the repo); noted for Phase 8.
