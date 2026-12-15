# Gaming and image-based Linux systems: SteamOS 3, Bazzite, Pop!_OS (state as of 30 November 2026)

## 1. What is each system good and bad at (security, speed, gaming, reliability, updates/rollback, installer, hardware, channels)?

### Takeaway
SteamOS is the most tightly scoped (first-class on Valve hardware, beta on AMD-only PCs, Secure Boot off). Bazzite covers the widest gaming hardware with image-based rollback but moved very fast and regressed repeatedly in Nov 2026. Pop!_OS is a conventional Ubuntu-based desktop (encryption on by default, Secure Boot unsupported by the installer) on a still-young COSMIC desktop; 26.04 LTS shipped about a week ago.

### Cited Findings

**SteamOS 3**
- Read-only/immutable system; only the user's home is writable in normal use. Latest per Wikipedia: 3.9.5 stable (23 Oct 2026), 3.9.6 beta (12 Nov); a 3.9.7 beta followed — [Wikipedia](https://en.wikipedia.org/wiki/SteamOS), [GamingOnLinux](https://www.gamingonlinux.com/2026/11/steamos-3-9-7-beta-and-a-new-steam-client-beta-fix-up-various-issues/)
- Channels Stable / Beta / Preview, chosen under Settings > System > System Update Channel (secondary reporting via search; a 3.8.0 Preview bug moved non-Preview users into Beta) — [Steam News 3.8.28 Beta](https://store.steampowered.com/news/app/1675200/view/711161056325534721), [Neowin](https://www.neowin.net/news/steamos-gets-massive-38-preview-update-heres-what-is-new/)
- SteamOS 3.9 on stable: lower idle power, newer KDE Plasma and kernel; hibernation not enabled on Deck because of a driver bug — [Mixed](https://mixed-news.com/en/steamos-3-9-stable-steam-deck-idle-power-streaming-fixes/)
- 3.8.10 (17 Jun 2026) added beta support for AMD and Intel desktops; Nvidia planned — [Wikipedia](https://en.wikipedia.org/wiki/SteamOS)
- Custom PC installs: "Right now, only AMD GPUs are supported" (Valve, quoted by press); still beta; Secure Boot must be off; no kernel-level anti-cheat; only Steam Deck, Steam Machine and Legion Go S are officially "Powered by SteamOS"; unusual Wi-Fi/Ethernet/audio chips may fail — [TheSixthAxis, Jun 2026](https://www.thesixthaxis.com/2026/06/22/you-can-now-install-steamos-3-8-on-your-standard-gaming-pc-with-amd-gpu/)
- Installer reportedly wipes the whole drive (secondary) — [tech-insider](https://tech-insider.org/how-to-install-steamos-on-pc-handheld-2026)
- Rollback: A/B partitions exist, but a user request (opened after 3.9.5 broke Gaming Mode external-display handling; reverting to 3.8.28 fixed it) says rollback needs command-line tools, asks for a Settings button, and notes Valve's published instructions cover only Valve hardware — [SteamOS issue #3018](https://github.com/ValveSoftware/SteamOS/issues/3018)
- A community installer project reports that switching update channel immediately applies that channel's newest image and can overwrite the rolled-back slot (not Valve-confirmed) — [issue #23](https://github.com/28allday/steamos-nvidia-installer/issues/23)
- Security posture (older/community sources): `deck` user ships with no password (so no sudo/SSH until one is set); no disk encryption — [GamingOnLinux guide, 2025](https://gamingonlinux.com/2025/02/how-to-set-change-and-reset-your-steamos-steam-deck-desktop-sudo-password), [community encryption project](https://github.com/hirak99/steam_deck_encryption)
- Steam Deck ships without Secure Boot enabled or keys enrolled — [Bazzite docs](https://docs.bazzite.gg/General/Installation_Guide/secure_boot/)

**Bazzite** (channels, releases, breakages, security detailed in sections 2-4)
- Fedora Atomic-based, rpm-ostree/bootc image. Updates automatic on Desktop images, manual on Deck images; they cover system and user apps. Rollback via GRUB menu, `rpm-ostree rollback`, Rollback Helper or updater; rebase to any build from the last 90 days — [Bazzite updates docs](https://docs.bazzite.gg/Installing_and_Managing_Software/Updates_Rollbacks_and_Rebasing/)
- SELinux preconfigured, Secure Boot with a project key, disk encryption supported (optional) — [Bazzite README](https://github.com/ublue-os/bazzite)
- Nov 2026 stable carries OGC kernel 7.3.5, Mesa 26.3.1, KDE 6.8.3, GNOME 51.1 (45.20261125): very fresh stack — [releases](https://github.com/ublue-os/bazzite/releases)
- Bazzite 45 reportedly added Linux EAC V2 readiness / Epic signing-key acceptance (press; not verified at primary) — [TechPowerUp](https://www.techpowerup.com/354498/bazzite-45-launches-with-start-of-linux-eac-v2-support-and-wider-handheld-compatibility)
- Installer: Anaconda; a switch to bootc-based Anaconda landed in unstable on 28 Nov 2026 — [releases](https://github.com/ublue-os/bazzite/releases)
- Speed: no reliable controlled 2026 benchmark found (see Gaps).

**Pop!_OS**
- 26.04 LTS released about 24 Nov 2026: Ubuntu 26.04 base, COSMIC 1.12, x86-64 and ARM64; optional automatic updates, auto GPU selection on hybrid laptops; 24.04 to 26.04 upgrades not enabled until December — [OMG! Ubuntu](https://www.omgubuntu.co.uk/2026/11/pop_os-26-04-lts-released), [9to5Linux](https://9to5linux.com/pop_os-26-04-lts-is-now-available-for-download-based-on-ubuntu-26-04-lts)
- Full-disk encryption by default; rolling updates plus OS upgrades at the user's convenience; "Refresh Install" resets the OS and keeps Home — [System76 security](https://system76.com/pop/security)
- Secure Boot must be disabled to install — [System76 install guide](https://system76.com/support/install-pop/)
- Recovery partition holds install media for repair/refresh; it is not image-style update rollback — [System76 recovery article](https://support.system76.com/articles/pop-recovery/)

### Inferences
- Comparison: rollback usability Bazzite > SteamOS (A/B exists but is CLI-only) > Pop!_OS (no atomic rollback). Default at-rest encryption: Pop!_OS only. Secure Boot: Bazzite works (with MOK enrolment); SteamOS PC and Pop!_OS require it off.
- Gaming breadth: Bazzite is the Nvidia/multi-handheld option; SteamOS is the most predictable on Valve hardware.
- None of the three applies a hardened desktop posture comparable to a project like secureblue.

### Gaps
- No trustworthy current benchmarks for relative speed/frame rates.
- Valve's own FAQ/release-note text could not be fetched (Steam News page returned only chrome); SteamOS details rest on press, Wikipedia and GitHub.
- No official Valve 2026 statement on default password/encryption.
- Pop!_OS 24.04-to-26.04 gaming specifics (Proton/driver versions) not researched.

## 2. How does Bazzite release (channels, tags, cadence), and how are the three tested and staged before users get an update?

### Takeaway
Bazzite has stable/testing/unstable; stable is documented as roughly fortnightly but actually shipped 11 releases between 3 and 25 Nov 2026. Its visible automated gate is a container-level smoke test, and I found no percentage-based staged rollout in any of the three.

### Cited Findings
**Bazzite channels/tags**
- `stable`: default, "typically updated about every two weeks". `testing`: early preview, bugs may be frequent. `unstable`: for core contributors, not built on a schedule, can lag even stable. Deck Game Mode channels map Stable→stable, RC/Beta→testing, Beta Candidate/Main→unstable. Older pinned builds get no security patches until you return to stable — [Rebase guide](https://docs.bazzite.gg/Installing_and_Managing_Software/Updates_Rollbacks_and_Rebasing/rebase_guide/)
- Version tags: `FEDORA.YYYYMMDD[.n]` for stable (e.g. `45.20261125`), `testing-45.…`, `unstable-45.…` (GitHub marks both as pre-release) — [releases](https://github.com/ublue-os/bazzite/releases)
- `latest` is an alias of stable (search summary, community level) — [releasealert](https://releasealert.dev/github/ublue-os/bazzite)
- Actual stable releases (non-prerelease, from GitHub API): 45.20261103, 1104, 1105, 1111, 1112, 1115, 1117, 1117.1, 1123, 1123.1, 1125. 11 in 23 days, several are fixes for the previous one. Conflicts with the "every two weeks" doc — [GitHub releases](https://github.com/ublue-os/bazzite/releases)
- SECURITY.md says images "build every day and automatically slipstream the changes from Fedora" — [SECURITY.md](https://github.com/ublue-os/bazzite/blob/main/SECURITY.md); but the current build.yml cron on main is weekly (`40 4 * * 1`, Mondays) plus pushes/PRs to testing and unstable, merge queue and manual dispatch — [build.yml](https://github.com/ublue-os/bazzite/blob/main/.github/workflows/build.yml). SECURITY.md is probably stale or generic.
- An emergency-only, manual `retag.yml` re-points `latest` to an older tag (30 s cancel window) — [retag.yml](https://github.com/ublue-os/bazzite/blob/main/.github/workflows/retag.yml)

**Bazzite testing**
- build.yml runs `./build.py test` (dgoss) on the built image before push; it also generates an SBOM, attests and cosign-signs by digest — [build.yml](https://github.com/ublue-os/bazzite/blob/main/.github/workflows/build.yml)
- The smoke suite I read checks things like a working shell, shell syntax of setup scripts, ntsync module autoload config and release-channel URL config. It runs in a container, not a boot — [goss.yaml](https://github.com/ublue-os/bazzite/blob/main/tests/dgoss/tests.d/00-smoke/goss.yaml)
- Bazzite 45 community test program (announced 15 Oct 2026 on unstable): pin current deployment (`sudo ostree admin pin 0`), rebase to testing/unstable, file GitHub issues with logs and `rpm-ostree status`; tracked on a project board; no published promotion pass/fail criteria — [Discourse](https://universal-blue.discourse.group/t/bazzite-45-is-ready-for-testing-and-we-want-you/12584)
- Fedora 44 rebase plan: stable on Fedora 44 launch day "provided no major regressions" — [April 2026 update](https://universal-blue.discourse.group/t/bazzite-april-2026-update/11907)

**SteamOS testing/rollout**
- Opt-in Preview and Beta precede stable; e.g. Beta 3.8.23's changes shipped to stable as 3.8.15 — [linuxcompatible](https://www.linuxcompatible.org/story/valve-releases-steamos-3815-stable-update-with-composition-fix-and-hdr-patch/). 3.9.7 stayed Beta/Preview with no stable date — [windowsforum summary](https://windowsforum.com/news/steamos-3-9-7-beta-fixes-steam-deck-white-rectangles-and-backlight-regression.454291/)

**Pop!_OS testing/rollout**
- Documented flow: build into staging repo, move to proposed for testing, QA signs off before release; repos should carry TESTING.md — [pop-os/pop wiki](https://github.com/pop-os/pop/wiki), example [TESTING.md](https://github.com/pop-os/system-updater/blob/master/TESTING.md) (via search summary; page not fetched)
- System76 QA lab tests pre-release Nvidia drivers on varied hardware (vendor blog, age not verified) — [blog](https://blog.system76.com/post/open-up-contributions-and-collaborations/)
- 24.04→26.04 upgrades are deliberately held until December, after fresh-install availability — [OMG! Ubuntu](https://www.omgubuntu.co.uk/2026/11/pop_os-26-04-lts-released)
- A 2021 request for a canary-style channel — [issue #2284](https://github.com/pop-os/pop/issues/2284) (old; status unverified)

### Inferences
- Bazzite's real hardware test ring is users on testing/unstable plus stable itself; regressions are handled by rapid follow-up releases.
- A container smoke test cannot catch the classes seen in Nov 2026 (suspend, display, LUKS boot, frame pacing, kmods).
- The Monday cron plus manual releases means stable can change on any day; downstreams should not assume a calendar.

### Gaps
- No official Bazzite promotion criteria or release calendar found. I did not trace exactly which branch/trigger publishes `stable`.
- No evidence of phased/percentage rollout for SteamOS, Bazzite or Pop!_OS (absence of evidence only). I did not check whether Pop!_OS inherits Ubuntu's APT phased updates. Valve's internal QA is undocumented in what I found.

## 3. Notable Bazzite breakages 2025-2026 (and older context)

### Takeaway
The Fedora 45 / kernel 7.3 rollout (Nov 2026) produced a cluster of stable-channel regressions, mostly fixable by rollback, with at least some still open on 30 Nov. Little 2025-specific incident material surfaced.

### Cited Findings
- 45.20261111 (OGC kernel 7.3.3, Nvidia 620.70.06): boot stall on some laptops (#6304), Framework Panel Replay display regression, other glitches; patched next day in 45.20261112 — [linuxcompatible](https://www.linuxcompatible.org/story/bazzite-linux-4520261112-release-nextday-patch-fixes-kernel-73-regressions), [#6305](https://github.com/ublue-os/bazzite/issues/6305)
- No video after suspend since 45.20261111 on some systems; still OPEN, reporter reproduced through 7.3.5 and confirmed a fork with kernel 7.2.15 works — [#6328](https://github.com/ublue-os/bazzite/issues/6328)
- 45.20261115: games/desktop capped at ~40 FPS at 120 Hz (RX 9070 class, many reporters); rollback fixed; maintainer fixed in 45.20261117 — [#6348](https://github.com/ublue-os/bazzite/issues/6348)
- 45.20261115 deck image missing nct6687d and zenergy kmods although changelog listed an update (closed) — [#6347](https://github.com/ublue-os/bazzite/issues/6347)
- 45.20261123: black screen with cursor on some AMD KDE systems; rollback to 45.20261117.1 fixes; open, one comment (30 Nov) also sees it on deck-gnome — [#6418](https://github.com/ublue-os/bazzite/issues/6418)
- Update 44.20261023→45.20261123 left an encrypted-disk laptop unable to boot (open, 28 Nov). Reporter said both GRUB entries hung and needed live-USB boot repair; maintainer could not reproduce; a second user later retracted their confirmation as a kernel regression. Treat as unconfirmed — [#6453](https://github.com/ublue-os/bazzite/issues/6453)
- Sept 2026: linux-firmware pinned to an older snapshot because newer firmware hurt audio/performance on some handhelds (e.g. Xbox Ally X) — [linuxcompatible](https://www.linuxcompatible.org/story/bazzite-linux-4420260916-release-firmware-pinned-and-suiplay0x1-handheld-added/); pin removed in the early-Oct stable — [GamingOnLinux](https://www.gamingonlinux.com/2026/10/bazzite-linux-has-a-fresh-stable-update-for-october/)
- Aug 2026 onward, Deck image switch to InputPlumber + SteamOS-Manager: fan control lost on some devices, gyro lost on original Legion Go, RGB lost on some ASUS/AYN devices — [linuxcompatible](https://www.linuxcompatible.org/story/bazzite-linux-4420261026-stable-release-brings-ogc-kernel-and-nvidia-driver-refresh)
- Fedora 44 era: sleep/wake regression on Deck image, reported fixed by late Sept — [#5622](https://github.com/ublue-os/bazzite/issues/5622); Nvidia boot black screens after 44 upgrade — [#4763](https://github.com/ublue-os/bazzite/issues/4763); display lost after update (Sept, open/stale, no maintainer reply) — [#5710](https://github.com/ublue-os/bazzite/issues/5710); user said v43 was no longer offered for rollback — [#5391](https://github.com/ublue-os/bazzite/issues/5391); May 2026 testing/unstable games failing to load — [#4967](https://github.com/ublue-os/bazzite/issues/4967)
- OLDER (July 2024): a botched cosign key rotation stranded earlier installs from updates until a manual migration — [GamingOnLinux, 4 Jul 2024](https://www.gamingonlinux.com/2024/07/psa-if-you-use-bazzite-you-need-to-do-a-manual-fix-to-get-updates/)
- Nov 2026 report of unsigned ublue-os/main images breaking builds, possibly a missing org signing secret; resolution not confirmed (search summary only, page not fetched) — [ublue-os/main #3078](https://github.com/ublue-os/main/issues/3078)
- A GitHub search for Bazzite issues created 10-30 Nov 2026 containing "boot" returned 52 results (a rough activity indicator, not 52 confirmed regressions) — [search](https://github.com/ublue-os/bazzite/issues?q=is%3Aissue+created%3A2026-11-10..2026-11-30+boot)

### Inferences
- Kernel (OGC fork) and firmware changes are the highest-risk component; major Fedora rebases concentrate risk.
- Release notes are auto-generated and not a reliable regression signal (45.20261115 notes had no known-issues section, and #6347 shows a changelog/content mismatch): [release 45.20261115](https://github.com/ublue-os/bazzite/releases/tag/45.20261115).

### Gaps
- No official postmortem or advisory feed found for any 2025-2026 breakage. 2025 incidents were not specifically surveyed.

## 4. Derivative images: pin/gate strategy, risks of daily rebuild from a moving tag, Secure Boot, security posture, uBlue/BlueBuild guidance (signing, digest pinning, ISO, support)

### Takeaway
Official templates build daily from a moving tag (`bazzite:stable`) and do not pin the Bazzite digest by default; signing is required but gating and testing are entirely the downstream's job. Support is community-only, and Bazzite disclaims BlueBuild support.

### Cited Findings
**uBlue image-template**
- Containerfile `FROM ghcr.io/ublue-os/bazzite:stable` (testing etc. as alternatives); ends with `bootc container lint` — [Containerfile](https://github.com/ublue-os/image-template/blob/main/Containerfile)
- CI runs daily 10:05 UTC plus PRs/pushes; builds with `--pull=newer`; pushes tags, then cosign-signs by digest (Cosign v3.1.5 with `--new-bundle-format=false --use-signing-config=false` for compatibility) — [build.yml](https://github.com/ublue-os/image-template/blob/main/.github/workflows/build.yml), [Justfile](https://github.com/ublue-os/image-template/blob/main/Justfile)
- renovate.json5 extends `config:best-practices` and automerges pin/pinDigest updates, but sets `pinDigests: false` for `ghcr.io/ublue-os/bazzite` (comment: to stop the demo base image being pinned in the template itself). It does not automerge ordinary digest bumps in that rule — [renovate.json5](https://github.com/ublue-os/image-template/blob/main/.github/renovate.json5)
- "Container signing ... is enabled on all Universal Blue images"; builds fail without `SIGNING_SECRET` — [image-template README](https://github.com/ublue-os/image-template)
- Disk images/ISO/qcow2 via `build-disk.yml` using bootc-image-builder (`quay.io/centos-bootc/bootc-image-builder:latest`, itself a moving tag; the GitHub action is SHA-pinned), configured via disk_config/*.toml — [build-disk.yml](https://github.com/ublue-os/image-template/blob/main/.github/workflows/build-disk.yml)
- Help is via forums/Discord; no formal support policy — [README](https://github.com/ublue-os/image-template)

**Bazzite guidance**
- Three routes: image-template (preferred), fork Bazzite, BlueBuild; "All support for BlueBuild images should be directed to the appropriate communication channels outside of Universal Blue." The page says nothing on pinning, signing, ISO or support level — [Custom image docs](https://docs.bazzite.gg/Advanced/creating_custom_image/)
- Forks: own passwordless cosign key, replace cosign.pub, `SIGNING_SECRET`; keep `bazzite`/`bazzite-gnome` if building ISOs (live environment). Verify upstream with `cosign verify --key cosign.pub --new-bundle-format=false ghcr.io/ublue-os/bazzite` — [README](https://github.com/ublue-os/bazzite)
- Signed install ref form: `ostree-image-signed:docker://ghcr.io/ublue-os/IMAGE:TAG` — [Rebase guide](https://docs.bazzite.gg/Installing_and_Managing_Software/Updates_Rollbacks_and_Rebasing/rebase_guide/)
- Security support: volunteer-run, mostly packaging Fedora/third-party software; report package issues upstream; no SLA — [SECURITY.md](https://github.com/ublue-os/bazzite/blob/main/SECURITY.md)

**BlueBuild**
- `base-image` + `image-version` (a tag, e.g. `40` or `latest`); only Fedora Atomic-based images officially supported; recipe reference does not document digest pinning; `alt-tags` replaces default latest/timestamp tags — [Recipe reference](https://blue-build.org/reference/recipe/)
- Signing: cosign or skopeo key pair, passwordless for GitHub Actions, private key in `SIGNING_SECRET`, commit cosign.pub — [cosign how-to](https://blue-build.org/how-to/cosign/); signing module configures verification — [signing module](https://blue-build.org/reference/modules/signing)
- ISO: `bluebuild generate-iso … image <ref>` (or from recipe), wraps JasonN3/build-container-installer; page does not mention Secure Boot — [generate-iso](https://blue-build.org/how-to/generate-iso/)

**Secure Boot**
- Bazzite uses the Universal Blue key: enrol at the MokManager screen after install, or `ujust enroll-secure-boot-key` then reboot; password `universalblue`; a BIOS update can re-enable Secure Boot and cause a kernel-load failure; docs say future anti-cheat will require Secure Boot — [Secure Boot docs](https://docs.bazzite.gg/General/Installation_Guide/secure_boot/). Public key `secure_boot.der` is in the repo — [README](https://github.com/ublue-os/bazzite)
- Field problems: MokManager not appearing on some MSI boards; invalid-signature despite enrolled key (anecdotal) — [thread 1](https://www.answeroverflow.com/m/1474742506116743290), [thread 2](https://www.answeroverflow.com/m/1435873235852984350)

**Security posture**
- SELinux preconfigured — [README](https://github.com/ublue-os/bazzite). By comparison, secureblue ships heavier hardening (userns restrictions, shorter sudo timeout, hardened_malloc) — [secureblue FAQ](https://secureblue.dev/faq)

### Inferences
Risks a downstream inherits by rebuilding daily from `bazzite:stable`:
1. Any upstream release (11 in 23 days in Nov) reaches downstream users within about 24 h, including kernel/Mesa/Nvidia/firmware regressions, with no soak time.
2. A major Fedora version jump (44→45) arrives through the same tag with no downstream decision; layered packages/third-party repos can break the build or runtime.
3. A green downstream CI proves only that the image builds and lints.
4. Daily rebuild with unchanged base still floats downstream's own dnf/COPR/Flatpak/download inputs, so builds are not reproducible.
5. If upstream removes packages (kmod-logitech-trueforce from stable 25 Nov; kmod-openrazer from testing 26 Nov, see [releases](https://github.com/ublue-os/bazzite/releases)) downstream users lose hardware support unannounced.
6. Upstream emergency retag changes what a floating tag means; it protects downstream only if downstream rebuilds afterwards.
7. Signing/key rotation errors (2024) can strand clients; downstream owns its own key and the same hazard. Downstream signature proves origin, not quality, and downstream CI should cosign-verify the upstream base before building (templates' workflow summary showed signing of output; I did not see base verification there).
8. Downstream inherits the Universal Blue MOK dependency for the kernel (and `universalblue` public enrolment password); replacing the kernel breaks that chain.

Suggested gating (my synthesis, not official guidance):
- `FROM ghcr.io/ublue-os/bazzite:<version-tag>@sha256:<digest>`; bump through a Renovate PR (remove the template's `pinDigests: false` rule); no automerge for base bumps.
- cosign-verify the digest against upstream cosign.pub before build.
- Soak candidates several days (Nov evidence: some fixes landed 1-2 days later; #6328 was still open after 2+ weeks, so soak alone is not enough); check upstream open regression issues before promoting.
- Boot-test in a VM including a LUKS-encrypted install, upgrade-from-previous and rollback; test suspend/display/Nvidia on real hardware where possible (VMs will not catch those).
- Publish own candidate and stable tags; promote the same digest, never rebuild at promotion; keep a retag-to-previous procedure; keep a security fast lane because pinned builds get no patches.
- Because upstream rebase history is limited to 90 days, mirror any digest you depend on rather than assume it stays available (retention of GHCR manifests beyond the window not verified).

### Gaps
- No official uBlue/BlueBuild recommendation to pin the base by digest or to gate on upstream was found; likewise no statement of support expectations for derivatives beyond community help and the BlueBuild disclaimer. Whether BlueBuild accepts a digest-pinned base is unverified.
- No official guidance on ISO signing/checksums for derivative ISOs; cosign covers the container image.
- Re-enrolment behaviour on Secure Boot key rotation for derivatives not found. Bazzite-specific hardening detail beyond SELinux, Secure Boot and optional encryption (e.g. SSH, firewall, sudo defaults) was not researched.
- No independent security audit of Bazzite found. (An OpenSSF Scorecard badge exists; score not checked.)

## 5. Main documented complaints

### Takeaway
SteamOS: narrow PC support and awkward rollback. Bazzite: update regressions (especially kernel/Nvidia/handheld) and Nvidia Game Mode. Pop!_OS: COSMIC immaturity.

### Cited Findings
**SteamOS**
- AMD-only on custom PCs, Secure Boot off, no kernel anti-cheat — [TheSixthAxis](https://www.thesixthaxis.com/2026/06/22/you-can-now-install-steamos-3-8-on-your-standard-gaming-pc-with-amd-gpu/)
- No friendly rollback; 3.9.5 external-display regression — [#3018](https://github.com/ValveSoftware/SteamOS/issues/3018)
- 3.9 backlight regression and rare white-rectangle corruption addressed in 3.9.7 beta — [GamingOnLinux](https://www.gamingonlinux.com/2026/11/steamos-3-9-7-beta-and-a-new-steam-client-beta-fix-up-various-issues/)

**Bazzite**
- Update regressions: section 3.
- Nvidia in Game Mode often glitches or black-screens (reviewer opinion) — [TechRadar](https://www.techradar.com/computing/gaming-pcs/bazzite-has-been-an-excellent-os-for-my-second-gaming-pc-but-i-cant-replace-windows-11-with-it-on-my-main-rig-heres-why)
- Kernel-level anti-cheat titles still do not run (applies to all Linux) — [review](https://gamingpcguru.com/bazzite-review/) (LOW quality source)
- Mixed anecdotal reader reviews — [DistroWatch](https://distrowatch.com/dwres.php?resource=ratings&distro=bazzite)
- Rolled-back systems may auto-update back to the bad image unless updates are paused/pinned (third-party guide) — [downloadsource](https://www.downloadsource.net/how-to-roll-back-to-a-previous-version-of-bazzite/n/25453/)

**Pop!_OS** (mostly 24.04 / COSMIC 1.0, Dec 2025 onward; may be fixed since)
- 24.04 released 11 Dec 2025; reviewer found audio routing, external-monitor artifacting, dock icon, OBS recording issues — [It's FOSS](https://itsfoss.com/news/pop-os-24-04-review/)
- "Version 1.0 and it does feel like it in places" — [The Register, Dec 2025](https://www.theregister.com/2025/12/22/popos_2404_cosmic_epoch_1/)
- Aggregated user complaints of memory leaks, GPU/display/audio bugs, thin apps (aggregator, low weight) — [distro.watch](https://distro.watch/distros/pop-os)
- No Secure Boot — [System76 install guide](https://system76.com/support/install-pop/)

### Inferences
- For a product aiming at "real OS" readiness, the recurring user pain across all three is not performance but update trust: easy, discoverable rollback and hardware-specific regression testing.

### Gaps
- Reddit/Steam forum sentiment not systematically surveyed. No Pop!_OS 26.04 review or known-issue list yet (released ~1 week ago). No authoritative source on rpm-ostree layering complaints or Universal Blue governance/maintainer risk.
