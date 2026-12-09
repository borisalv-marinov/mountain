# ADR 0003: YARA-X rules ship in the signed image; any update bundle is cosign-verified

Status: proposed. Date: 2026-12-09.

## Decision
Scanner: `yr scan --output-format=ndjson --compiled-rules`, rules compiled with `yr compile` at image build (YARA-X docs, checked with Context7 on 2026-12-09). v1 has no network feed: rules arrive with the image update, already covered by the image signature. Optional later: a rules bundle verified with `cosign verify-blob --key /usr/share/mountain/cosign.pub`; an unverified bundle is refused, never "warned and used". ClamAV stays optional, off by default, in the same sandboxed transient unit.

## Feeds
MalwareBazaar and VirusTotal only after the licence is checked (VirusTotal free API is not for commercial use). Not in v1.

## Open
Where good, licence-clean YARA rules come from (own rules + permissively licensed sets). Check each licence before adding; list in `docs/guardian/RULES-LICENCES.md`.
