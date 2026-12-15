# Windows 11, macOS and ChromeOS as "real OS" benchmarks (state as of 30 Nov 2026)

Source marks: **[P]** = primary vendor page fetched and read. **[S]** = seen only through a search-result summary (page not opened; verify before quoting). **[3P]** = third-party/blog, lower reliability. **[OLD]** = older than 2026 or undated. Treat [S] and [3P] items as lower confidence.

## What baseline protections and recovery features does each ship by default in 2026?

### Takeaway
All three ship a verified or signed boot chain, malware defences and encryption. They differ in how automatic recovery is: ChromeOS and macOS seal the OS and can fall back to, or restore, a signed image. Windows is adding cloud-delivered boot repair and point-in-time restore, and some of its protections vary by edition, account type or hardware.

### Cited Findings

**Windows 11**
- Requirements include TPM 2.0, Secure Boot-capable UEFI, compatible 64-bit CPU, 4 GB RAM, 64 GB storage (secondhand listing of Microsoft's requirements) [S][3P] — [DEV Community](https://dev.to/techboss/how-to-bypass-tpm-20-install-windows-11-24h2-on-unsupported-pc-2026-step-by-step-guide-131l)
- Microsoft's OS security overview (updated Nov 2026) lists Defender Antivirus, SmartScreen, tamper protection, controlled folder access, attack surface reduction, Windows Firewall, vulnerable-driver blocklist, kernel code signing and BitLocker. It does not state which are on by default [P] — [Microsoft Learn](https://learn.microsoft.com/en-us/windows/security/operating-system-security/)
- Device encryption turns on, with the recovery key attached to the account, when set up with a Microsoft, work or school account. With a local account it is not turned on automatically [P] — [Microsoft Support](https://support.microsoft.com/en-us/windows/device-encryption-in-windows-cf7e2b6f-3e70-4882-9532-18633605b7df)
- Memory integrity is "on for new, compatible installs"; Administrator protection off / rolling out; Smart App Control device dependent [S][3P] — [howtoharden](https://howtoharden.com/guides/windows-11/)
- Administrator protection is enabled by default in the 24H2/25H2/26H2 security *baselines* (an enterprise policy set, not the consumer default) [P] — [25H2 release health](https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2)
- Recovery, per Microsoft's IT Pro blog (13 Aug 2026, updated 19 Oct 2026) [P] — [Windows device recovery in 2026](https://techcommunity.microsoft.com/blog/windows-itpro-blog/windows-device-recovery-in-2026-a-guide-for-it-pros/4541207):
  - Startup Repair is the automatic first response to boot failure.
  - Quick Machine Recovery (QMR, 24H2+): on by default on Home; managed Pro/Enterprise/Education enable it by policy. Needs the recovery environment (WinRE) to reach a supported network, and only fixes widespread boot failures for which Microsoft has published a fix.
  - Point-in-time restore (25H2+, Home/Pro/Enterprise): captures every 24 h by default, kept locally up to 72 h. The prerequisites say to enable the feature; no default on/off is stated. Needs the BitLocker key. Local changes after the point are lost, including files. Frequency/retention adjustable on Enterprise only.
  - Cloud rebuild: preview only (Insider Experimental); wipes the disk.
  - Also: reinstall current version, Go Back, uninstall update, Known Issue Rollback, Reset this PC, System Restore, recovery drive.
- QMR default on unmanaged Pro: some sources say it is auto-enabled on non-domain-joined Pro from builds 26100.7922 / 26200.9822; sources conflict [S][3P] — [ElevenForum](https://www.elevenforum.com/t/enable-or-disable-quick-machine-recovery-in-windows-11.36100/)
- Third-party antivirus can now move supported functions out of the kernel (Windows Resiliency Initiative, following the 2024 CrowdStrike outage); reported at Ignite, Nov 2026, with vendor adoption still in progress (Sophos, Bitdefender Free listed for Q4 2026) [S][3P] — [Windows Latest, 22 Nov 2026](https://www.windowslatest.com/2026/11/22/after-a-bad-security-update-blue-screened-millions-of-pcs-microsoft-now-lets-antivirus-run-outside-the-windows-kernel-and-windows-can-recover-if-one-breaks-startup/)
- 2011 Secure Boot certificates began expiring June 2026 (Windows boot-loader CA: 19 Oct 2026). Devices keep booting; most personal PCs get 2023 certificates via Windows Update; Microsoft advises against disabling Secure Boot [S] — [Microsoft Support 5062710](https://support.microsoft.com/help/5062710), [5079373](https://support.microsoft.com/help/5079373)
- Linux side: already-booting systems keep booting; the risk is new boot components or new installs on machines lacking the new certificates; fwupd/LVFS can deliver trust-database updates (sources largely written around June 2026) [S] — [LWN](https://lwn.net/Articles/1079808/), [Red Hat](https://www.redhat.com/es/blog/expiration-secure-boot-signing-certificates-2026)

**macOS (current major: macOS 27 Golden Gate, 14 Sep 2026)**
- Signed System Volume (since macOS 11): system-volume data is hash-checked on read; the root "seal" is signed by Apple; a failed check on Apple silicon halts startup and prompts reinstall. Uses APFS snapshots; if an update cannot be performed, the old system version can be restored without reinstallation [P] — [Apple: SSV](https://support.apple.com/guide/security/signed-system-volume-security-secd698747c9/web)
- System Integrity Protection: critical system locations are read-only even for administrator processes; on by default since OS X 10.11 [P] — [Apple: SIP](https://support.apple.com/guide/security/system-integrity-protection-secb7ea06b49/web)
- Malware defence in three layers: App Store or Gatekeeper + notarization (prevent); Gatekeeper, notarization revocation and XProtect (block); XProtect (remediate). XProtect signatures update independently of the OS, checked daily by default [P] — [Apple: protecting against malware](https://support.apple.com/guide/security/protecting-against-malware-sec469d47bd8/web)
- FileVault: signing in with an Apple Account during Setup Assistant turns it on, with the account usable for recovery (Tahoe 26 behaviour, 2025) [S][3P][OLD] — [TidBITS](https://tidbits.com/2025/09/17/macos-26-tahoe-pushes-filevault-use/)
- Background Security Improvements (BSI; macOS 26.1+, successor to Rapid Security Responses): small patches for Safari/WebKit/libraries between full updates, in separate sealed "cryptexes". Each has an "antipatch"; users can remove them; Apple can remotely remove the latest one if it causes compatibility/quality problems; if an improvement is linked to more app crashes, devices check a published affected-app list and may recommend removal (sharing about this with Apple is opt-in) [P] — [Apple: BSI](https://support.apple.com/guide/security/background-security-improvements-sec87fc038c2/web). First public one: March 2026 [S] — [TidBITS](https://tidbits.com/2026/03/17/apple-relaunches-background-security-improvements-with-webkit-patch/)
- Recovery: macOS Recovery and Internet Recovery reinstall macOS; on Apple silicon it installs the current version of the most recently installed macOS. Needs DHCP broadband; captive-portal, 802.1X or PPPoE networks can block it [P] — [Apple 102655](https://support.apple.com/en-us/102655)
- Firmware-level DFU recovery (revive keeps data, restore erases) needs a second Mac and a USB-C cable [S][3P] — [ipsw.io](https://www.ipsw.io/blog/apple-silicon-mac-dfu-restore)

**ChromeOS**
- Verified boot with hardware root of trust: a remote attacker should not be able to persistently modify system software; changes are detected and corrected at reboot, or the device refuses to boot. Web pages are sandboxed (namespaces, seccomp); Android apps run in a container, Linux apps in a KVM VM; per-user data encryption with TPM/H1 brute-force protection. The whitepaper is undated and partly stale (cites a six-week release cycle) [P][OLD] — [ChromeOS security whitepaper](https://chromium.org/chromium-os/developer-library/reference/security/security-whitepaper)
- A/B root partitions: the update goes to the inactive copy; it gets 6 boot attempts, and failing those the device boots the other copy. A boot counts as successful once the updater process launches. User data is on a separate partition. Design doc is undated [P][OLD] — [Autoupdate design doc](https://www.chromium.org/chromium-os/chromiumos-design-docs/filesystem-autoupdate/)
- Recovery: USB/SD recovery media (8 GB+) made with the Chromebook Recovery Utility; recovery wipes local data [S] — [Google Help](https://support.google.com/chromebook/answer/1080595?hl=en-GB), [MrChromebox](https://docs.mrchromebox.tech/docs/reverting/recovery-usb.html)
- ChromeOS Flex (ordinary PCs) is weaker: no ChromeOS verified boot (optional UEFI Secure Boot only), not all models have a supported TPM, no automatic firmware updates, Linux environment support varies by model [P] — [Flex vs ChromeOS](https://support.google.com/chromeosflex/answer/11542901)

### Inferences
- Baseline a user can expect from a "real" OS: signed boot chain; an OS area not casually modifiable; encryption with a recoverable key; built-in malware blocking that updates faster than the OS; and a way back from a bad update that needs neither expertise nor a second computer.
- ChromeOS's boot-count fallback needs no user decision. Windows QMR is different: a cloud-delivered fix that depends on network access and on Microsoft publishing a remediation.

### Gaps
- No Microsoft primary page read that states 2026 consumer defaults for memory integrity, Smart App Control or LSA protection.
- No primary Apple page read for FileVault default behaviour on macOS 27.
- Powerwash wording and current ChromeOS rollback internals were not in the primary pages read.

## What are the well-documented strengths and weaknesses of each (security, speed, reliability, updates/recovery, installation, hardware, apps/games, accessibility, support, release process)?

### Takeaway
Windows has very broad game/hardware reach, but 2026 brought repeated update regressions and an admitted quality problem. macOS is tightly sealed and recoverable, but limited to Apple hardware, older releases are not fully patched, and macOS 27 dropped Intel Macs with Rosetta being wound down. ChromeOS has a simple, strong update model but weak native gaming, and Google has set an end of ChromeOS updates in mid-2034.

### Cited Findings

**Windows 11: strengths**
- Gaming: Windows was 94.10% of Steam survey systems in June 2026 (macOS 2.21%, Linux 3.69%); Windows 11 reached 72.51% in October 2026 (opt-in survey, press figures) [S][3P] — [Digital Citizen](https://www.digitalcitizen.life/windows-11-keeps-growing-on-steam-as-linux-loses-some-gaming-momentum/), [Windows Central](https://windowscentral.com/gaming/pc-gaming/steam-october-survey-windows-11-pc-gaming-hardware). Kernel anti-cheat keeps some major titles from running on Linux [S][3P] — [tech-insider](https://tech-insider.org/linux-vs-windows-11-gaming-proton-11-vs-26h2-2026/)
- Accessibility: Narrator gained features in 2026 (per-control verbosity in January; status-bar reading and AI image descriptions in March; speech mute in April) [S] — [Microsoft Narrator guide](https://support.microsoft.com/en-us/accessibility/windows/narrator/complete-guide-to-narrator)
- Known-issue transparency: each issue lists originating update, status, timestamps, workaround and fix KB; there is also a Graph API [P] — [25H2 release health](https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2)
- Support: Home/Pro feature releases get 24 months, Enterprise/Education 36; 24H2 Home/Pro ended 13 Oct 2026 [S][3P] — [BleepingComputer](https://www.bleepingcomputer.com/news/microsoft/microsoft-windows-11-24h2-home-and-pro-reached-end-of-support/), [Pureinfotech](https://pureinfotech.com/windows-11-lifecycle/). 26H2 is available to all eligible devices (status dated 28 Oct 2026) [P] — [release health](https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2). Search results conflicted on the 25H2 Home/Pro end date (Oct 2027 vs Oct 2028).

**Windows 11: weaknesses**
- 8 Sep 2026 security update: some USB Audio Class 1.0 devices failed or went silent; multichannel symptoms fixed out-of-band 14 Sep, the rest only in the 10 Nov update. The issue entry shows "Opened 9 Nov 2026" [P] — [release health](https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2)
- 22 Sep 2026 preview update: Remote Desktop failed for non-admins on hosts with Administrator protection; fixed 28 Oct. After the 13 Oct 2026 update, SQL Server linked-server connections can stay open (server devices); still "Confirmed", unresolved, on 23 Nov [P] — same page
- September 2026 also needed out-of-band updates (e.g. KB5129195) for regressions including Remote Desktop and Hyper-V folder sharing [S][3P] — [Windows Report](https://windowsreport.com/microsoft-releases-kb5129195-out-of-band-update-to-fix-issues-triggered-by-windows-11-september-2026-patch/); Known Issue Rollback mitigated a Credential Guard/Active Directory problem [S] — [Resolved issues 26H1](https://learn.microsoft.com/en-us/windows/release-health/resolved-issues-windows-11-26h1)
- Quality reputation: on 20 Mar 2026 Windows chief Pavan Davuluri published a quality pledge after sustained criticism (including fewer Copilot entry points and fewer forced updates); PCWorld reports user scepticism [S][3P] — [PCWorld](https://www.pcworld.com/article/3100182/windows-11-users-have-heard-microsofts-promises-before-thats-the-problem.html). In Nov 2026 he said reliability/performance come first and Microsoft must "earn permission" [S] — [Axios](https://www.axios.com/2026/11/24/microsoft-windows-next-version-ai-reliability)
- Third-party kernel code risk [OLD, July 2024]: a faulty CrowdStrike update crashed about 8.5 million Windows devices (under 1% of Windows machines per Microsoft); Mac and Linux were unaffected by that incident [S] — [Microsoft blog](https://blogs.microsoft.com/blog/2024/07/20/helping-our-customers-through-the-crowdstrike-outage/), [TechCrunch](https://techcrunch.com/2024/07/20/microsoft-says-8.5m-windows-devices-were-affected-by-crowdstrike-outage/)
- Installation/hardware: TPM 2.0 and CPU rules exclude older PCs; bypasses are unofficial and do not make hardware supported or guarantee updates [S][3P] — [DEV Community](https://dev.to/techboss/how-to-bypass-tpm-20-install-windows-11-24h2-on-unsupported-pc-2026-step-by-step-guide-131l)

**macOS: strengths**
- Security architecture, recovery and removable BSI patches (previous section).
- Multi-branch patching: Golden Gate 27, Tahoe 26 and Sequoia 15 updates shipped the same days (14 Sep, 28 Sep, 26 Oct, 9 Nov 2026). Apple does not disclose or confirm issues until investigated [P] — [Apple security releases](https://support.apple.com/en-us/100100)
- Bug bounty raised in Oct 2025 to up to $2M for zero-click remote code execution [S][OLD] — [SecurityAffairs](https://securityaffairs.com/183235/security/apple-doubles-maximum-bug-bounty-to-2m-for-zero-click-rces.html); Apple limited submissions in Aug 2026 after a flood of bogus AI-generated reports [S] — [MacRumors](https://www.macrumors.com/2026/08/04/aple-bug-bounty-limits-ai/)
- Accessibility: on 19 May 2026 Apple previewed Apple Intelligence upgrades to VoiceOver, Magnifier, Accessibility Reader and generated subtitles (subtitles include Mac), due "later this year"; Mac-specific VoiceOver changes not confirmed [S] — [Apple Newsroom](https://www.apple.com/newsroom/2026/05/apple-unveils-new-accessibility-features-and-updates-with-apple-intelligence/)

**macOS: weaknesses**
- Older versions are not fully patched: Apple documentation says not all known security issues are addressed in previous versions (article's examples are macOS 13/12) [S][OLD] — [Techzine](https://www.techzine.eu/news/security/92811/apple-not-all-security-issues-are-addressed-in-older-macos-versions/)
- Still attacked: CVE-2026-20700 (dyld), an exploited zero-day fixed 11 Feb 2026 (Apple's exploitation note referred to iOS; the fix also covered Tahoe 26.3); reports count nine exploited Apple zero-days patched in 2025 [S] — [CyberScoop](https://cyberscoop.com/apple-zero-day-vulnerability-cve-2026-20700/)
- Hardware: Golden Gate runs only on Apple silicon [S][3P] — [Wikipedia](https://en.wikipedia.org/wiki/MacOS_Golden_Gate)
- Apps/games: Rosetta is available through macOS 27; from macOS 28 only for certain older unmaintained games [S] — [Apple 102527](https://support.apple.com/en-us/102527)
- macOS 27 upgrade removed Rosetta and broke Platform SSO password sync (both reported fixed in 27.2); some pro apps unsupported or crashing at launch (Avid, Vectorworks 2025). Sources differ on the Rosetta detail [S][3P] — [stabilise](https://stabilise.io/blog/macos-27-what-broke-uk-businesses), [Mac Field Guide](https://macfieldguide.com/releases/macos-27-known-issues/)
- Tahoe 26.x crash/Time Machine reports: anecdotal only [S][3P] — [Tao of Mac](https://taoofmac.com/space/blog/2026/02/18/1230)

**ChromeOS: strengths**
- Auto-updates by default to latest Stable [P] — [Manage updates](https://support.google.com/chrome/a/answer/3168106). Major Stable releases about every 4 weeks, minor every 2-3 weeks; channels Stable, LTS, LTC, Beta, Dev [S] — [release best practices](https://support.google.com/chrome/a/answer/6025002), [LTS](https://support.google.com/chrome/a/answer/11333726)
- Verified boot, sandboxing, A/B fallback (previous section); critical bugs get out-of-band releases; ChromeOS is in Google's vulnerability reward program [P][OLD] — [whitepaper](https://chromium.org/chromium-os/developer-library/reference/security/security-whitepaper)
- Accessibility built in: ChromeVox screen reader, select-to-speak, dictation, magnifiers, colour filters/inversion, on-screen keyboard, Switch Access, sticky/bounce/slow keys, auto-click, Live Captions in Chrome [P] — [Chromebook accessibility](https://support.google.com/chromebook/answer/177893)

**ChromeOS: weaknesses**
- Platform end date: "ChromeOS devices will continue to receive regular updates and security patches through mid-2034." Successor is Googlebook OS; "Many newer commercial Chromebook models will be capable of upgrading", with eligibility details to come; Googlebook management begins rolling out in 2nd half 2027 [P] — [Google admin help 16634428](https://support.google.com/chrome/a/answer/16634428). Published 28 Sep 2026; the 2023 ten-year update promise runs past 2034 for platforms launched after mid-2024; Googlebook licence terms unannounced [S][3P] — [Hardware Busters](https://hwbusters.com/news/google-sets-chromeos-end-of-support-for-mid-2034-cutting-some-10-year-chromebook-promises-short/)
- Games: the Steam for Chromebook beta ended 1 Jan 2026 and games installed through it stopped being playable; cloud gaming is the usual suggested route [S][3P] — [9to5Google](https://9to5google.com/2025/08/07/steam-chromebook-2026/), [PC Gamer](https://www.pcgamer.com/hardware/steam-for-chromebooks-is-getting-axed-in-2026-instead-of-exiting-its-4-year-beta/)
- Flex hardware: only exact certified models are supported, each with a certified-until date; non-certified installs have no stability guarantee [S] — [certified models](https://support.google.com/chromeosflex/answer/11513815), [non-certified](https://support.google.com/chromeosflex/answer/11582107). Search summary of Google docs also reports x86 only (no ARM), 16 GB disk minimum, and no OS updates in live-USB mode [S] — [install guide](https://support.google.com/chromeosflex/answer/11552352?hl=en)
- Updates can still break things: [OLD] the ChromeOS 139 rollout was paused in late Aug 2025 over a third-party sign-in bug affecting schools [S][3P] — [Google Admin Bootcamp](https://googleadminbootcamp.com/chromebook-roll-back/); one unconfirmed Aug 2026 boot-loop report (one Acer model, M150 to M151) [S] — [Chromium issue 550787506](https://issues.chromium.org/issues/550787506)
- Admin-console OS rollback requires a powerwash, deleting locally saved data [S][3P] — [Google Admin Bootcamp](https://googleadminbootcamp.com/chromebook-roll-back/)

### Inferences
- Even the best-resourced vendors ship regressions; what differs is detection speed, honest public status and a safe way back. The Windows USB audio case shows a full fix can take about two months.
- "Updater launched" as the success test protects bootability but would not catch broken audio, Wi-Fi or apps (inference from the old design doc; current ChromeOS may check more).
- A published support horizon is part of being a "real OS"; ChromeOS shows a platform-level end date can collide with per-device promises.

### Gaps
- **Speed:** no comparative 2026 performance benchmarks were gathered. Do not rank the three on speed from these notes.
- Mac gaming/app catalogue, ChromeOS Android/Linux app quality and offline limits were not researched.
- Human support channels (phone, store, warranty) were not researched.
- macOS and ChromeOS first-install experience has little direct sourcing beyond recovery pages.
- No independent 2026 accessibility comparison or user evidence of accessibility weaknesses found.
- No solid source gathered on Windows ads or forced Microsoft account complaints. A claimed free Windows 10 ESU extension to Oct 2027 appeared in one unverified result and is not relied on here.
- No major-outlet evidence of widespread macOS 27 breakage; no 2026 ChromeOS pause or rollback confirmed.

## What does each do before and after an update reaches users, and which practices should a small Linux distribution copy?

### Takeaway
All three use pre-release channels and have ways to limit or reverse exposure; Windows publicly documents the most mechanisms. A small distribution should copy the cheap, high-value ones: atomic updates with automatic fallback, written release gates, a staged channel with a halt switch, tested recovery media, opt-in crash reporting, and public known-issue and security pages.

### Cited Findings

**Windows**
- Before: optional preview releases (typically 4th week) let fixes be validated before the next monthly security release (2nd Tuesday) [P] — [Monthly updates explained](https://techcommunity.microsoft.com/blog/Windows-ITPro-blog/understanding-windows-monthly-updates-servicing-explained/4532290); Insider Release Preview channel [S] — [Release Preview notes](https://learn.microsoft.com/en-us/windows-insider/release-notes/release-preview-24h2-25h2/build-26100-8728-26200-8728)
- During: gradual feature rollout to validate quality before broader reach; hotpatch (security-only, with quarterly restart baselines); out-of-band updates for urgent issues [P] — [Monthly updates explained](https://techcommunity.microsoft.com/blog/Windows-ITPro-blog/understanding-windows-monthly-updates-servicing-explained/4532290)
- Safeguard holds (page dated 2025): quality/compatibility data identifies devices likely to fail, roll back or lose data/connectivity/key function; the feature update is withheld from them until a fix is verified through monitoring; users see an "on its way" message; applies only to Windows Update delivery, not install media or WSUS [P][OLD] — [Safeguard holds](https://learn.microsoft.com/en-us/windows/deployment/update/safeguard-holds)
- The 25H2 rollout to unmanaged Home/Pro was reported as machine-learning gated, with unpublished inputs [S][3P] — [WindowsForum](https://windowsforum.com/news/windows-11-25h2-intelligent-rollout-ml-ready-automation-for-home-and-pro.410406/)
- After: Known Issue Rollback, uninstall update, Go Back, QMR [P] — [recovery guide](https://techcommunity.microsoft.com/blog/windows-itpro-blog/windows-device-recovery-in-2026-a-guide-for-it-pros/4541207); public release health dashboard [P] — [25H2](https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2)
- Crash reporting: Windows Error Reporting groups crash dumps into "buckets" whose hit counts show how often users hit a fault; it can be disabled by policy [S][OLD] — [Microsoft WER blog](https://learn.microsoft.com/fr-fr/archive/blogs/wer/what-are-wer-services)

**Apple**
- Before: developer and public betas; beta devices may send diagnostic and usage logs (analytics can be switched off); Feedback Assistant reports can attach crash, hang and kernel logs [S] — [Apple beta privacy](https://beta.apple.com/privacy)
- Organisations can enrol devices in betas and defer releases to run their own phased rollout [S] — [Apple Platform Deployment](https://support.apple.com/guide/deployment/depe8583cf10/web)
- After: security advisories with CVE IDs per release [P] — [security releases](https://support.apple.com/en-us/100100); BSI removal by the user or remotely by Apple, plus crash-linked affected-app list [P] — [BSI](https://support.apple.com/guide/security/background-security-improvements-sec87fc038c2/web)

**Google / ChromeOS**
- Before: Dev and Beta feed Stable; LTC is cut from Stable and matures into LTS after about three months; Google advises keeping most managed devices on LTS and some on LTC to test the next LTS [S] — [release best practices](https://support.google.com/chrome/a/answer/6025002), [LTS](https://support.google.com/chrome/a/answer/11333726)
- Admin controls: default auto-update; optional percentage staging (Google suggests keeping it to about 2-3 days), blackout windows, version pinning and "Roll back OS"; pinning is discouraged because devices fall behind on security fixes [P] — [Manage updates](https://support.google.com/chrome/a/answer/3168106)
- Chrome *browser* (not ChromeOS specifically): desktop Mac/Windows staged 5% to 15% to 50% to 100%, Linux straight to 100% [S][OLD] — [Chrome release cycle](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/docs/process/release_cycle.md); server-side "Finch" kill switches can turn off a faulty feature [S] — [Finch](https://developer.chrome.com/docs/web-platform/chrome-finch?hl=de)
- After: A/B boot-count fallback [P][OLD] — [design doc](https://www.chromium.org/chromium-os/chromiumos-design-docs/filesystem-autoupdate/); recovery media [S] — [Google Help](https://support.google.com/chromebook/answer/1080595?hl=en-GB)
- Current example: ChromeOS 158 began rolling to Stable 18 Nov 2026 [S][3P] — [About Chromebooks](https://www.aboutchromebooks.com/chromeos-158-begins-rolling-out-to-the-stable-channel/)

### Inferences
Common pattern: pre-release ring, limited first exposure, signals (telemetry, crash logs, feedback), ability to hold/stop, ability to reverse, public status.

Practices for a small Linux distribution to copy, in suggested priority order (these are recommendations inferred from the vendor findings above):
1. **Atomic update with automatic rollback**, plus a boot-menu choice of the previous system. Define "healthy" as more than booting: graphical login and networking up (stricter than the old ChromeOS criterion). On image-based Linux, prefer verifying and testing the existing platform mechanism over building one.
2. **Written, enforced release gates:** signed build; fresh install, upgrade from previous stable and rollback all pass in a VM; recovery media boots; a short real-hardware smoke list (Wi-Fi, audio including USB, suspend/resume, GPU, Bluetooth, Secure Boot). Promote the exact tested artefact, with no rebuild between testing and stable.
3. **Rings:** testing then stable with a minimum soak. With few users, percentages give weak signal, so opt-in testers on varied hardware matter more. Keep one switch to freeze or repoint stable (the equivalent of a hold or Known Issue Rollback) and rehearse it.
4. **Low-tech safeguard holds:** a public known-issues list by hardware model with "do not update yet" guidance; automate only when needed.
5. **Recovery media:** downloadable signed ISO with checksums; test that it boots and that repair/reinstall preserves user data; explain the encryption recovery key; avoid requiring a second computer, and work offline where possible.
6. **Crash reporting:** opt-in, minimal, scrubbed, tied to build ID; without a server, a one-click local report bundle. Track regressions per release.
7. **Security response:** SECURITY.md with a private contact and response target; monitor upstream advisories; an expedited path that can ship a fix in days while keeping minimum gates; per-release notes listing fixed CVEs. Say plainly what is inherited from the upstream base.
8. **Support horizon and status page:** which releases/hardware are supported and until when, advance notice before drops, dated known issues.
9. **Secure Boot hygiene:** check shim/certificates against the 2023 Microsoft CAs; test installs on updated and non-updated firmware.
10. **Accessibility gate:** screen reader reachable in installer and at login, keyboard-only install, scaling and contrast checks.
11. **Limit third-party kernel code**, and treat out-of-tree drivers as a release-gate risk (CrowdStrike lesson).
- Avoid copying: forced updates without user control, opaque rollout logic, or silently partial patching of older "supported" releases.

### Gaps
- No vendor material gathered publishes numeric release-gating thresholds (e.g. crash-rate limits that halt a rollout).
- Apple's consumer phased-rollout behaviour for macOS and internal crash triage were not sourced.
- ChromeOS consumer rollout percentages and crash-report-driven halt criteria were not found.
- Linux-side equivalents (rpm-ostree/bootc rollback, greenboot, fwupd, ABRT) were outside this researcher's scope and are not sourced.
- No evidence gathered on what soak time or tester count is sufficient for a small distribution.
