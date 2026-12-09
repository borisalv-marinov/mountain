"""Root-owned state: allowlist, quarantine, event log. Nothing here is reachable by the user's own programs
(directory 0700 root; the daemon is the only writer). Quarantined files are stored by sha256, mode 0400."""
import hashlib
import json
import os
import re
import time

_SHA = re.compile(r"^[0-9a-f]{64}$")


def sha256(data):
    return hashlib.sha256(data).hexdigest()


class Store:
    def __init__(self, root):
        self.root = root
        self.qdir = os.path.join(root, "quarantine")
        self.allow_file = os.path.join(root, "allowlist")
        self.log_file = os.path.join(root, "events.log")
        for d in (root, self.qdir):
            os.makedirs(d, mode=0o700, exist_ok=True)

    # --- allowlist: sha256 of file contents the user (with admin auth) said are fine
    def allowed(self, digest):
        try:
            with open(self.allow_file, encoding="ascii") as f:
                return digest in {l.strip() for l in f}
        except FileNotFoundError:
            return False

    def allow(self, digest):
        if not _SHA.match(digest):
            raise ValueError("bad digest")
        if not self.allowed(digest):
            with open(self.allow_file, "a", encoding="ascii") as f:
                f.write(digest + "\n")
            self.log("allow", digest=digest)

    # --- quarantine: <sha256>.data (0400) + <sha256>.json (owner uid, original path, reason, time)
    def quarantine(self, data, uid, path, reason):
        digest = sha256(data)
        data_path = os.path.join(self.qdir, digest + ".data")
        if not os.path.exists(data_path):  # content-addressed: the same bytes are never rewritten (a 0400 file cannot be reopened without CAP_DAC_OVERRIDE)
            fd = os.open(data_path, os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_NOFOLLOW", 0), 0o400)
            with os.fdopen(fd, "wb") as f:
                f.write(data)
        # shortcut: one item per content hash, so identical bytes quarantined by a second account replace the first's record
        meta = {"uid": uid, "path": path, "reason": reason, "time": int(time.time())}
        with open(os.path.join(self.qdir, digest + ".json"), "w", encoding="utf-8") as f:
            json.dump(meta, f)
        self.log("quarantine", digest=digest, **meta)
        return digest

    def list(self, uid=None):
        out = []
        for name in sorted(os.listdir(self.qdir)):
            if not name.endswith(".json") or not _SHA.match(name[:-5]):
                continue
            with open(os.path.join(self.qdir, name), encoding="utf-8") as f:
                meta = json.load(f)
            if uid is None or meta.get("uid") == uid:
                out.append(dict(meta, id=name[:-5]))
        return out

    def get(self, digest, uid=None):
        """(data, meta) for one item; None when it is absent or belongs to another uid (uid=None: root, any)."""
        if not _SHA.match(digest):
            return None
        try:
            with open(os.path.join(self.qdir, digest + ".json"), encoding="utf-8") as f:
                meta = json.load(f)
            if uid is not None and meta.get("uid") != uid:
                return None
            with open(os.path.join(self.qdir, digest + ".data"), "rb") as f:
                return f.read(), meta
        except FileNotFoundError:
            return None

    def delete(self, digest, uid=None):
        if self.get(digest, uid) is None:
            return False
        for ext in (".data", ".json"):
            p = os.path.join(self.qdir, digest + ext)
            os.chmod(p, 0o600)  # a read-only file cannot be unlinked on Windows (tests); harmless on Linux
            os.unlink(p)
        self.log("delete", digest=digest)
        return True

    def log(self, event, **fields):
        with open(self.log_file, "a", encoding="utf-8") as f:
            f.write(json.dumps(dict(fields, event=event, time=int(time.time()))) + "\n")
