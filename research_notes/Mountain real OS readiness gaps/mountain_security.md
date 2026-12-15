# Mountain OS security review (read-only, 30 Nov 2026)

Method: static reading of the working tree (branch v76-iso, HEAD e91ab83), read-only `gh api` GETs, a few upstream docs and sources. Nothing was executed against a live Mountain system, so every "bypass" below comes from reading the code and is untested. No secret values were read. Local sources are links to repo-relative paths; line numbers refer to this tree. "NEW" means not found by keyword search in PROBLEMS-AND-BUGS.md or docs/audit/2026-11-24-readiness.md (those were searched by keyword, not read in full). Abbreviations: AP = Active Protection.

## Is it secure enough for daily use? Verdict, threat table and ranked fixes

### Takeaway
Conditional yes for a careful home user: the base protections (image-based Fedora/Bazzite, SELinux, closed firewall zone, signed updates of the main image, tightened browser sandboxes) are reasonable, and I found no local root escalation in Mountain's own code. Before trusting it with passwords and the only copy of personal files, fix or accept: the unprotected path from the owner's GitHub account to root on the PC, the unverified NVIDIA switch (non-NVIDIA installs that switch), off-machine backup, and disk encryption; AP must not be counted as an antivirus boundary.

### Cited Findings
Threat-by-threat (evidence is in the later sections):

| Threat | Verdict | Confidence |
|---|---|---|
| Unsolicited network attack, public Wi-Fi | Good: default zone allows only DHCPv6 client, mDNS, Samba client ([mountain.xml](files/system/etc/firewalld/zones/mountain.xml), [hardening.sh](files/scripts/hardening.sh)). Home zone adds LLMNR, Steam, KDE Connect ([mountain-home.xml](files/system/etc/firewalld/zones/mountain-home.xml)) | High (config); not scanned by me |
| Malicious website / chat link | Fair: Edge, Brave, Firefox, Discord, Vesktop lose home access, keep Downloads ([mountain-flatpak-policy:10-15](files/system/usr/libexec/mountain-flatpak-policy)) | Medium: effective permissions not checked on a live system |
| Downloaded malware the user runs | Weak: detection only, after write, signature-based, easy to switch off by anything running as the user | High |
| Malware already running as the user | Not stopped: can read home, tamper with AP. Admin password still needed for root | High |
| Local privilege escalation via Mountain code | None found | Medium (static review) |
| Stolen laptop | Protected only if LUKS was ticked at install; otherwise not | High |
| Update tampering in transit / registry | Good for the installed repo; gap at first rebase and at GPU switch | High / High (static) |
| Compromise of GitHub account, token or CI dependency | Worst case: root on the PC via automatic update | High (configuration); likelihood unknown |
| Ransomware as the user | Good for rollback of files (read-only snapshots), not a backup | Medium |
| Disk failure / theft / root compromise | No automatic backup | High |

Real (present in config/code now) vs theoretical:
- Real: (1) unprotected main + auto-shipped updates; (2) GPU switch target not covered by signature policy; (3) unverified first rebase (documented install route); (4) AP can be silently neutralised by user-level code; (5) AP coverage limits; (6) mutable, unverified CI components that see or sit beside the signing key; (7) no automatic backup, no encryption on rebased installs; (8) Try Mountain public link behind an 8-character VNC password.
- Theoretical: ClamAV parser exploit inside the scan sandbox; guard's handling of user-controlled `systemctl show` output; symlink race on AP "Delete".

Ranked fix list:
1. Protect `main` (require PR and checks, block force push), move SIGNING_SECRET into a GitHub environment restricted to main, confirm 2FA/passkey, and stop AI tooling from holding a token that can push to main (use a token without `repo`/`workflow` write, or require the owner's approval). Effort S.
2. Sign-policy scope: ship both `ghcr.io/borisalv-marinov/mountain` and `.../mountain-nvidia` (or the namespace `ghcr.io/borisalv-marinov`) as sigstoreSigned in both images; add a check-image assertion for both names. Effort S.
3. Owner action: install with "Encrypt my data", Secure Boot with MOK enrolled, set up Pika Backup to an external disk, keep a password on the account (no auto-login). Effort S.
4. Keep security updates alive: alert when the daily build fails or the image is older than N days (show a warning in Security); guard against GitHub's 60-day schedule disable. Effort S-M.
5. Pin CI: set `verify_install: true` on the BlueBuild action, pin bootc-image-builder and the Fedora container by digest, checksum cloudflared, pin pip packages; enable SHA-pinning requirement; run the signing job only on main. Effort S-M.
6. First install: give a verified route (fetch cosign.pub, `cosign verify` by digest, rebase to that digest) or publish the ISO with a signed checksum. Make the ISO %post fail loudly if the signed switch fails. Effort M.
7. AP honesty and hardening: say in the UI it is a download checker, not protection against a running program; `UnsetEnvironment=BASH_ENV ENV`, absolute `/usr/bin/bash` and a fixed PATH in the user unit (raises the bar only); remove the *.tmp/node_modules/.git/steamapps skips under Desktop and Documents; say when only the first 200 files were checked. Longer term consider dropping the root guard and the 280-line custom watcher in favour of less code. Effort S-M.
8. Try Mountain: use a long random browser secret in front of noVNC, do not publish the URL in public commit statuses/annotations, never sign into real accounts in it. Effort M.

### Inferences
- The main risk is not the antivirus but who can change what the PC installs every day.
- "Secure enough to try as a second PC or dual boot with backups" is well supported; "only PC with the only copy of files" is not until fixes 1-4 are done. No real-hardware test exists, which limits any verdict.

### Gaps
- No live system: sandbox permissions, SELinux behaviour, firewall ports, AP bypasses, the policy gap and Secure Boot were not exercised.
- Inherited Bazzite/Fedora settings (sudoers, sshd, Samba, Steam/Heroic permissions, lock screen) were not audited.

## What does the custom antivirus protect against, how is it bypassed, and does it add attack surface?

### Takeaway
AP is an on-write ClamAV checker that catches known malware landing in watched folders and flags new autostart entries; it is not a security boundary against code already running as the user. The root parts are small and I found no way to turn them into root code execution.

### Cited Findings
Protects: watches Downloads, Desktop, Documents, ~/.local/bin, applications, sign-in folders (recursive), top level of home, /tmp, /var/tmp, Flatpak app installs, USB drives ([mountain-protect:195-212,229-250](files/system/usr/libexec/mountain-protect)). Scans run in a sandboxed unit with no network, read-only system/home, no user bus ([:132-137](files/system/usr/libexec/mountain-protect)). Re-confirms matches before quarantine to defeat forged filenames ([:141-143](files/system/usr/libexec/mountain-protect)). Tab/newline/non-UTF8 names are handled through stdin ([:109-111](files/system/usr/libexec/mountain-protect)). I found no eval or arithmetic injection from file names.

Known already: scan is after write, a file can run first; guard leaves up to 5 s; restored files are allowed for ever; files over 2000 MB are not scanned ([PROBLEMS-AND-BUGS.md:30-33](PROBLEMS-AND-BUGS.md); [readiness audit M1](docs/audit/2026-11-24-readiness.md)).

NEW (static, untested), all need code already running as the user:
- The allow list is an ordinary user-writable file, `~/.local/share/mountain/protect/allowed`; a hash appended there skips both the "unverified" flag and the scan ([:16,:38,:103](files/system/usr/libexec/mountain-protect)). The review list, quarantine and history are in the same user-owned folder. No password, no guard check.
- The guard checks the unit's state, freeze/stop state and per-unit override files only ([mountain-protect-guard:17-45](files/system/usr/libexec/mountain-protect-guard)). It does not check the user manager's environment. The unit unsets only LD_PRELOAD, LD_LIBRARY_PATH, LD_AUDIT ([mountain-protect.service:18](files/system/usr/lib/systemd/user/mountain-protect.service)); the script starts with `#!/usr/bin/env bash` and calls clamscan/inotifywait etc. by PATH. `systemctl --user set-environment BASH_ENV=...` (or PATH) followed by a kill would load attacker code into a restarted watcher that still looks "active". So the claim "only the admin password turns it off" does not hold.
- Skips outside Downloads: any path containing /steamapps/, /compatdata/, /shadercache/, and outside USB drives also *.tmp, node_modules, .git, __pycache__ ([:57-65](files/system/usr/libexec/mountain-protect)); e.g. ~/Documents/steamapps/ is never checked.
- A folder moved in, and a USB drive at mount, are enumerated only to depth 2 and the first 200 files ([:77,:243](files/system/usr/libexec/mountain-protect)); drives get live watches on at most 100 top-level folders ([:229-232](files/system/usr/libexec/mountain-protect)). Files beyond that are not reported as unscanned. Archives moved in as one file are scanned by ClamAV; this limit concerns already-unpacked trees.
- Not watched at all: most of ~/.config, ~/.local/share, ~/.var, Pictures, Music, Videos, Projects (only the listed folders, [:195-212](files/system/usr/libexec/mountain-protect)). There is no scheduled full scan; full scan excludes Steam, Heroic, Lutris, ~/Games ([mountain-security:116-127](files/system/usr/libexec/mountain-security)).
- Right-click/manual scans use a weaker sandbox (PrivateNetwork + NoNewPrivileges only) and silently run unsandboxed if the probe fails ([mountain-security:120-121](files/system/usr/libexec/mountain-security)).
- The AP scan sandbox still permits AF_UNIX and read access to the whole home; only bus and systemd sockets are hidden ([mountain-protect:132-137](files/system/usr/libexec/mountain-protect)).

Root attack surface:
- mountain-protect-admin: runs via pkexec with auth_admin (never cached), takes uid from PKEXEC_UID, validates it numeric, writes only a root-owned flag ([mountain-protect-admin](files/system/usr/libexec/mountain-protect-admin), [org.mountain.protect.policy](files/system/usr/share/polkit-1/actions/org.mountain.protect.policy)). Sound.
- mountain-protect-guard: permanent root loop with no systemd sandboxing directives ([mountain-protect-guard.service](files/system/usr/lib/systemd/system/mountain-protect-guard.service)). It acts on user-controlled data: unquoted `for p in $(...DropInPaths...)` lets root's shell glob-expand text returned by the user's manager ([guard:24](files/system/usr/libexec/mountain-protect-guard)); the ControlGroup string is concatenated into a /sys/fs/cgroup path read by root ([guard:30-37](files/system/usr/libexec/mountain-protect-guard)). File removal and systemctl calls run as the user via runuser. Outcome I can see: at most root CPU/hang denial of service or harmless reads. A single-threaded loop with no timeout on `as systemctl` means one hung user manager stalls the guard. Theoretical; no escalation found.
- AP "Delete" removes a listed path with rm -f ([mountain-protect:295](files/system/usr/libexec/mountain-protect)); a program with Downloads write access (e.g. a compromised sandboxed browser) could in theory swap a parent folder for a symlink so the user's click deletes a same-named file elsewhere. Theoretical, low.

### Inferences
- Net value: positive against accidental known-malware downloads (mostly Windows malware that would only matter under Wine/Proton or when passed on); near zero against targeted or already-running Linux code. The guard adds a permanent root process for a tamper protection that same-user code can sidestep.

### Gaps
- Whether Fedora's user manager PATH puts a user-writable directory first (which would allow hijack by dropping a file only) was not checked. BASH_ENV route not tested. ClamAV version/patch cadence not checked.

## Privileged paths, firewall, Flatpak sandbox

### Takeaway
The passwordless surface is narrow and sensible. No privileged path that I read lets unprivileged input become root commands.

### Cited Findings
- Passwordless: read firewalld status (any local uid 1000-59999), start two specific units (virus definitions, snapshot; start verb only, active local session) ([60-mountain.rules](files/system/usr/share/polkit-1/rules.d/60-mountain.rules)); definitions unit is rate-limited to 3/hour ([unit](files/system/usr/lib/systemd/system/mountain-virus-definitions.service)).
- windows-boot is allow_active=yes; the helper as root only sets BootNext to the detected Windows entry or clears it and refuses to reboot ([policy](files/system/usr/share/polkit-1/actions/org.mountain.windows-boot.policy), [mountain-windows-boot:12-24](files/system/usr/libexec/mountain-windows-boot)). Low risk.
- firewall toggle: auth_admin; helper accepts on/off only ([mountain-firewall](files/system/usr/libexec/mountain-firewall)). usbguard helper: on/off only ([mountain-usbguard](files/system/usr/libexec/mountain-usbguard)). repair-etc via pkexec rejects ".." and requires an image default ([mountain-security:223-228](files/system/usr/libexec/mountain-security)). gpu-check --switch uses a fixed image from /usr ([mountain-gpu-check:10-26](files/system/usr/libexec/mountain-gpu-check)).
- Root services: snapshot creates game subvolumes as the user via runuser and prunes only strictly named snapshots ([mountain-snapshot:33-65](files/system/usr/libexec/mountain-snapshot)); avatars validates user names ([mountain-avatars:7-14](files/system/usr/libexec/mountain-avatars)); app-updates runs `flatpak update --system -y` daily ([unit](files/system/usr/lib/systemd/system/mountain-app-updates.service)), which auto-accepts updates.
- Hardening: sysctl set ([60-mountain-hardening.conf](files/system/usr/lib/sysctl.d/60-mountain-hardening.conf)); core dumps off; image test rejects passwordless sudo and requires SELinux enforcing ([check-image.sh:592-594](tests/check-image.sh)); 5-try lockout ([protection.sh](files/scripts/protection.sh)).
- Flatpak: tightening is applied once per app via system override ([mountain-flatpak-policy:7-15](files/system/usr/libexec/mountain-flatpak-policy)); Heroic and user-installed apps keep their own access (known, [PROBLEMS #5](PROBLEMS-AND-BUGS.md)). The App permissions page writes per-user overrides without a password, where user wins ([mountain-app-permissions:5-7](files/system/usr/libexec/mountain-app-permissions)), so any unsandboxed user program can loosen sandboxes.
- AI launchers run unpinned `curl https://claude.ai/install.sh | bash` or `npm install -g` on click, unsandboxed as the user ([mountain-ai:9-14,29](files/system/usr/libexec/mountain-ai)); ~/.local/bin is first on PATH ([mountain-dev.sh](files/system/etc/profile.d/mountain-dev.sh)). VS Code is a system RPM, unsandboxed ([common.yml:13-23](recipes/common.yml)).
- Automatic-login accounts get KDE Wallet disabled ([mountain-user-setup:10-19](files/system/usr/libexec/mountain-user-setup)); the owner guide says only password accounts keep the encrypted wallet ([OWNER-GUIDE](docs/OWNER-GUIDE.md)).

### Inferences
- With auto-login, apps relying on the wallet may store saved passwords with weak or no encryption; use a login password and a password manager. How each browser Flatpak behaves was not verified.

### Gaps
- Effective permissions of each shipped Flatpak (e.g. any with host-spawn D-Bus access) were not inspected. Mountain's QML command construction was only spot-checked (SecurityPage has a quoting helper); QML, plasmoids, mountain-explorer, mountain-run and mountain-topbar were not fully reviewed.

## Image signing, key handling, disk encryption, Secure Boot

### Takeaway
Cosign signing and enforced origin are in place for the installed image, but the first rebase is unverified and the signature policy covers only the image's own repository, so the standard-to-NVIDIA switch is accepted without a signature check.

### Cited Findings
- NEW, highest-confidence technical flaw: BlueBuild's signing module adds a sigstoreSigned rule only for `$IMAGE_REGISTRY/$IMAGE_NAME` ([signing.sh](https://github.com/blue-build/modules/blob/main/modules/signing/signing.sh), used at [common.yml:119](recipes/common.yml)); so `mountain` gets no rule for `mountain-nvidia`. containers/image matches scopes by whole path components (it strips at "/") ([naming.go](https://github.com/containers/image/blob/main/docker/policyconfiguration/naming.go)); unmatched images fall to the docker "" scope ([containers-policy.json docs](https://raw.githubusercontent.com/containers/image/main/docs/containers-policy.json.5.md)). Both the Universal Blue policy ([policy.json](https://github.com/ublue-os/packages/blob/main/packages/ublue-os-signing/src/usr/etc/containers/policy.json)) and BlueBuild's template ([policy.json](https://github.com/blue-build/modules/blob/main/modules/signing/policy.json)) set docker "" to insecureAcceptAnything. mountain-gpu-check runs `bootc switch --enforce-container-sigpolicy ghcr.io/borisalv-marinov/mountain-nvidia:latest` as root ([mountain-gpu-check:17-24](files/system/usr/libexec/mountain-gpu-check)): that download is therefore not signature-verified (and the reverse direction likewise). The origin is recorded as enforced, so the UI would still say "signed updates". Image tests only require some borisalv-marinov rule ([check-image.sh:592](tests/check-image.sh)). Impact is limited to registry/account tampering, since transport is TLS. Confidence high from source; confirm on a built image by reading /etc/containers/policy.json.
- First rebase uses ostree-unverified-registry ([README.md:11-20](README.md)); this is the usual BlueBuild community pattern to get keys onto the machine (e.g. [community README](https://github.com/sqwxl/sophon)). The README's cosign verify command is optional and by tag. mountain-signed-origin later enforces the origin without re-verifying what is installed ([mountain-signed-origin:4-10](files/system/usr/libexec/mountain-signed-origin)).
- ISO: %post switches to the signed origin but only echoes on failure ([post-signed.ks:3](files/iso/post-signed.ks)); SHA256SUMS is unsigned and published beside the ISO parts ([iso.yml:146-155](.github/workflows/iso.yml)). `gh release list` returned no releases, so no ISO is published now.
- Key: public key committed ([cosign.pub](cosign.pub)); cosign.key is gitignored; `git log --all` showed no committed *.key/*.pem/.env; private key exists as repo secret SIGNING_SECRET (name and date read only, updated 10 Nov) at repository level, with 0 environments (`gh api`). GitHub secret scanning and push protection are enabled (`gh api`). No rotation or revocation procedure found in what I searched.
- Disk encryption is an installer tick box, off unless chosen, and not possible to add later via Mountain ([OWNER-GUIDE](docs/OWNER-GUIDE.md)). The Security page shows "Action recommended" if encryption or Secure Boot is off ([SecurityPage.qml:29](files/system/usr/share/plasma/plasmoids/org.mountain.settings/contents/ui/SecurityPage.qml)); PROBLEMS #6 says no warning is given to a laptop ([PROBLEMS:35](PROBLEMS-AND-BUGS.md)), so check which is current. The encrypted test is "any crypt device exists" ([mountain-security:78](files/system/usr/libexec/mountain-security)), which can show "on" when only some other volume is encrypted.
- Secure Boot: Bazzite needs the Universal Blue MOK enrolled, password `universalblue`; a BIOS update may re-enable Secure Boot ([Bazzite docs](https://docs.bazzite.gg/General/Installation_Guide/secure_boot/)). Kernel lockdown is off ([PROBLEMS #7](PROBLEMS-AND-BUGS.md)). Real-hardware Secure Boot and encryption are untested ([PROBLEMS #53](PROBLEMS-AND-BUGS.md)).

### Inferences
- With Secure Boot on but lockdown off and no verified initramfs/userspace chain that Mountain adds, Secure Boot should not be treated as protection against someone with physical access or root.

### Gaps
- Live policy.json of a built Mountain image not read (no image pulled). Whether the cosign key has a passphrase is unverified. TPM auto-unlock not assessed.

## Supply chain: recipes, build scripts, GitHub workflows and repository settings

### Takeaway
Top-level actions are pinned to commit SHAs and the default workflow token is read-only, but `main` has no protection at all and daily builds ship automatically to the PC, with several mutable components in the chain.

### Cited Findings
- `gh api` (30 Nov): public repo; main `protected:false`, protection 404; rulesets `[]`; environments 0; one collaborator (admin); deploy keys 0; allowed_actions all; sha_pinning_required false; default workflow permission read; fork PR approval only for first-time contributors; Dependabot security updates disabled.
- The `gh` token on this Windows development PC has scopes gist, read:org, repo, workflow (scope header only; token not read). repo+workflow allows pushing code and workflow changes. 2FA status could not be read (API returned null).
- build.yml runs on every branch push and PR and passes SIGNING_SECRET and packages:write to the build job ([build.yml:3-16,85-120](.github/workflows/build.yml)). It uses `pull_request` (not pull_request_target), so fork PRs get no secrets; same-repo branches and PRs run their own workflow version with the key. Anyone or any agent with write access can sign and push, including `latest` from main with no review.
- BlueBuild action pinned by SHA ([build.yml:110](.github/workflows/build.yml)), but at that SHA `verify_install` defaults to false; it pulls `ghcr.io/blue-build/cli:v0.9-installer` (mutable tag), extracts the binary, and runs it with COSIGN_PRIVATE_KEY and the registry token ([action.yml at pinned SHA](https://github.com/blue-build/github-action/blob/c295af864f2802fc6aea227507af43d35823db81/action.yml)). NEW. SHA pin therefore does not cover the code that handles the key.
- Base images follow the mutable `stable` tag ([recipe.yml:6-7](recipes/recipe.yml)). VS Code repo file and Microsoft key fetched at build time ([common.yml:13-20](recipes/common.yml)). We10X and other themes come from distro repos by name ([common.yml](recipes/common.yml)). Flatpaks by ID from the default remote.
- Privileged `quay.io/centos-bootc/bootc-image-builder:latest` with --pull=newer builds the release ISO in a job holding contents:write ([iso.yml:21,56-62,130-136](.github/workflows/iso.yml)). cloudflared .deb downloaded without checksum and installed with sudo ([try-mountain.yml:52-53](.github/workflows/try-mountain.yml)). `pip install yamllint` unpinned ([build.yml:25](.github/workflows/build.yml)) (lint job, no signing key).
- Try Mountain: guest user `mountain`/`123` with NOPASSWD sudo and allow-all polkit, only in the derived test image ([try-mountain.yml:75-110](.github/workflows/try-mountain.yml)). VNC is protected by the first 8 characters of TRY_PASSWORD ([:156](.github/workflows/try-mountain.yml)); the tunnel URL is posted as a run notice and a commit status on a public repo ([:184-186](.github/workflows/try-mountain.yml)); `gh api` confirmed a public status whose target is a trycloudflare URL. I did not open it. I saw no attempt limiting in the websockify command.
- Test kickstart with password 123, sshd, NOPASSWD is used only for the test ISO; the release ISO uses post-signed.ks alone ([test.ks](files/iso/test.ks), [iso.yml:111-130](.github/workflows/iso.yml)). Correct separation.
- Dependabot proposes action updates daily ([dependabot.yml](.github/dependabot.yml)); PRs 23, 24, 25 are open; its failing builds are expected to lack secrets.

### Inferences
- Effective trust chain for root on the owner's PC: GitHub account, any token with repo/workflow scope (including those usable by AI agents on the dev PC), BlueBuild's registry, Bazzite, Fedora, Microsoft's repo. Signing proves "built by this CI", not "reviewed".
- A weak or reused TRY_PASSWORD (strength unknown, max 8 characters used) lets a stranger into a throwaway VM on a GitHub runner; the real risk is if the owner signs into real accounts inside it, and traffic passes through Cloudflare.

### Gaps
- Whether BlueBuild verifies the Bazzite base signature during build was not verified; do not assume it does. vm-test.yml (1749 lines) was only searched, not read in full. ghcr package permissions unreadable (token lacks read:packages). Build scripts were searched for downloads (none found in the ones grepped: windows-names, desktop-drag-fix, branding, app-icons, kvantum-glass, lock-screen, process-table, explorer-title) but not all read.

## How security updates reach the user

### Takeaway
The design is good (daily rebuild, staged signed OS update, daily Flatpak updates, rollback), but it depends on the owner's CI staying green and enabled, with no staleness alarm.

### Cited Findings
- Build daily 06:00 UTC ([build.yml:4-6](.github/workflows/build.yml)); test job runs after the push, so the pre-publish gate is check-image.sh as last recipe step ([build.yml:96-109](.github/workflows/build.yml), [common.yml:121-124](recipes/common.yml)). The VM boot tests run after publication ([vm-test.yml:14-17](.github/workflows/vm-test.yml)), so a bad `latest` can reach the PC before they finish.
- PC stages updates automatically, applied at next restart, no forced reboot ([rpm-ostreed.conf](files/system/etc/rpm-ostreed.conf), [common.yml:90](recipes/common.yml)); system Flatpaks daily, skipped offline or metered ([unit](files/system/usr/lib/systemd/system/mountain-app-updates.service)). Virus definitions daily.
- Last 30 bluebuild runs on main: 30 success (`gh run list`). Last main commit 25 Nov.
- "In a public repository, scheduled workflows are automatically disabled when no repository activity has occurred in 60 days." — [GitHub docs](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/disable-and-enable-workflows). NEW: if development stops, OS security updates (kernel etc.) silently stop.
- The Security page shows only the booted version's date ([SecurityPage.qml:270](files/system/usr/share/plasma/plasmoids/org.mountain.settings/contents/ui/SecurityPage.qml)); the update card level depends only on rollback availability ([:32](files/system/usr/share/plasma/plasmoids/org.mountain.settings/contents/ui/SecurityPage.qml)), so a months-old image is not flagged by that rule.
- Greenboot rolls back if the display manager/greeter fails ([required.d](files/system/usr/lib/greenboot/check/required.d)).

### Inferences
- Any failing check (including a flaky or cosmetic one in check-image.sh) blocks that day's security updates; a Fedora/Bazzite major bump is the likely moment. The owner is non-technical and gets no signal on the PC.

### Gaps
- Whether the owner receives or reads GitHub failure e-mails; whether a PC left on for weeks is prompted to restart; real-PC update never tested ([PROBLEMS #55](PROBLEMS-AND-BUGS.md)).

## Backups

### Takeaway
There are hourly local snapshots but no configured backup: disk failure, theft or root compromise loses everything unless the owner sets up Pika Backup.

### Cited Findings
- Read-only Btrfs snapshots: newest 24 plus 7 daily (3 and 3 under 10% free), same disk, game folders excluded; need /var/home as a subvolume, otherwise off with only a log line ([mountain-snapshot:1-31,60](files/system/usr/libexec/mountain-snapshot)). On a rebase install the layout is whatever the previous system used.
- Pika Backup is preinstalled with a "Set up backup" button; its state is not read, the card is always "recommended" ([SecurityPage.qml:194-198](files/system/usr/share/plasma/plasmoids/org.mountain.settings/contents/ui/SecurityPage.qml)) and it is not part of the headline level ([:34](files/system/usr/share/plasma/plasmoids/org.mountain.settings/contents/ui/SecurityPage.qml)), so "Your device is protected" can show with no backup.
- Pika Backup has never been used beyond opening it ([PROBLEMS #56](PROBLEMS-AND-BUGS.md)). A VM test restored fake-ransomware files from snapshots ([SECURITY-TEST](docs/SECURITY-TEST.md)).

### Inferences
- Snapshots also keep deleted sensitive files for up to 7 days.

### Gaps
- Backup and restore with Pika never tested; no restore test on real hardware.
