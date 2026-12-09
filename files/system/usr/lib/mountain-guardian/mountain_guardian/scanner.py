"""The scanner: runs ONLY inside a locked-down transient unit (no network, read-only FS, memory and time caps).
Reads one file's bytes from stdin, prints one JSON line {"hits": [...]} or {"error": "..."}.
  python3 -m mountain_guardian.scanner RULES_DIR < file
Exit 0 = scanned (hits may be empty); 3 = could not scan (the daemon turns that into a warning, never into 'clean')."""
import glob
import json
import os
import sys

MAX_BYTES = 100 * 1024 * 1024


def scan_bytes(data, rules_dir):
    import yara_x  # not in the daemon's process: a bug in the parser stays in this sandbox
    comp = yara_x.Compiler()
    for i, path in enumerate(sorted(glob.glob(os.path.join(rules_dir, "*.yar")))):
        comp.new_namespace("r%d" % i)
        with open(path, encoding="utf-8") as f:
            comp.add_source(f.read(), origin=path)
    scanner = yara_x.Scanner(comp.build())
    scanner.set_timeout(60)
    return sorted({r.identifier for r in scanner.scan(data).matching_rules})


def main(argv, stdin=None, out=None):
    stdin = stdin or sys.stdin.buffer
    out = out or sys.stdout
    try:
        data = stdin.read(MAX_BYTES + 1)
        if len(data) > MAX_BYTES:
            raise ValueError("file larger than %d MB" % (MAX_BYTES >> 20))
        print(json.dumps({"hits": scan_bytes(data, argv[1])}), file=out)
        return 0
    except Exception as e:  # any failure = "could not scan", reported
        print(json.dumps({"error": "%s: %s" % (type(e).__name__, e)}), file=out)
        return 3


if __name__ == "__main__":
    sys.exit(main(sys.argv))
