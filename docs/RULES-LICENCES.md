# Malware rules: what may ship (gate F, checked 2026-12-09 with `gh api repos/<repo>` licence field)

| Rule set | Licence (GitHub says) | May Mountain redistribute it? |
|----------|-----------------------|-------------------------------|
| ReversingLabs/reversinglabs-yara-rules | MIT | Yes, with the licence text kept |
| InQuest/yara-rules | MIT | Yes, with the licence text kept |
| Yara-Rules/rules (community) | GPL-2.0 | Legally yes, but copyleft: avoid mixing into an MIT/other image without a lawyer |
| Neo23x0/signature-base | not stated (its README uses the Detection Rule License / CC BY-NC for parts) | **No** (non-commercial terms, not checked rule by rule) |
| elastic/protections-artifacts | not stated (Elastic License 2.0 in the repo) | **No** |

## What ships in this PR, and why nothing more
- Only `00-mountain-test.yar` (our own harmless self-test marker, used by the VM rows). **No third-party rules are shipped yet.**
- Reason: the MIT sets are redistributable, but they were not tested here for false positives on ordinary files (a false positive means Guardian removes a user's file into quarantine) nor for scan time and RAM with YARA-X. Shipping thousands of untested rules into a daily-driver OS is the wrong trade.
- Detection today: ClamAV (deep scan, user-triggered and Active Protection) behind Guardian's quarantine, plus Guardian's YARA-X scan of the self-test only. **Mountain does not detect all malware and this change does not make it do so.**
- Next step (NOT-TESTED, not built): a signed rule-update channel: rules in a separate repo, signed with cosign, fetched and verified by a root timer before they reach `/usr/share/mountain-guardian/rules` (design: docs/adr/0003-rules-signing-and-feeds.md). Start with the two MIT sets, run them over a corpus of clean files from a fresh Mountain install and fail the build on any hit.
