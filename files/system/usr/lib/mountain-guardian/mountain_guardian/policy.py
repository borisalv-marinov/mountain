"""One decision point: (event kind, identity, scan result, allowlisted?) -> verdict. Pure, no I/O.

Verdicts: allow | warn | quarantine. Unknown input never allows silently: it warns.
shortcut: the table is code, not a TOML file; make it data when a second person edits it.
"""

KINDS = ("file_new", "persistence", "flatpak_perm")


def decide(kind, identity, hits, allowed=False):
    """hits: list of matching rule names, [] = scanned clean, None = could not scan.
    Returns (verdict, reason)."""
    if kind not in KINDS or not isinstance(identity, str):
        return "warn", "unknown event"
    if identity == "image":
        # the signed read-only image is trusted; a rule hit there is reported, never moved
        return ("warn", "rule hit in the system image: " + ",".join(hits)) if hits else ("allow", "system image")
    if kind == "persistence":
        return "warn", "starts at sign-in"
    if kind == "flatpak_perm":
        return "warn", "broad sandbox permission"
    # kind == file_new
    if hits is None:
        return "warn", "could not scan"
    if hits and not allowed:
        return "quarantine", "matched " + ",".join(hits)
    return "allow", "allowed by you" if hits else "clean"
