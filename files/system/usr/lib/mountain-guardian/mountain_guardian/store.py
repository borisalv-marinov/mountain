"""Root-owned state: allowlist, quarantine, event log. Nothing here is reachable by the user's own programs
(directory 0700 root; the daemon is the only writer). Quarantined files are stored by sha256, mode 0400."""
import hashlib
import json
import os
import re
import threading
import time

_SHA = re.compile(r"^[0-9a-f]{64}$")
LOG_MAX = 5 * 1024 * 1024


def sha256(data):
    return hashlib.sha256(data).hexdigest()


class Store:
    def __init__(self, root):
        self.root = root
        self.qdir = os.path.join(root, "quarantine")
        self.allow_file = os.path.join(root, "allowlist")
        self.log_file = os.path.join(root, "events.log")
        self.lock = threading.RLock()  # the daemon is threaded: one writer at a time
        for d in (root, self.qdir):
            os.makedirs(d, mode=0o700, exist_ok=True)

    def _write_atomic(self, path, data, mode, binary):
        tmp = "%s.tmp%d" % (path, threading.get_ident())
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC | getattr(os, "O_NOFOLLOW", 0), 0o600)
        with os.fdopen(fd, "wb" if binary else "w", **({} if binary else {"encoding": "utf-8"})) as f:
            f.write(data)
        os.chmod(tmp, mode)
        os.replace(tmp, path)  # a crash leaves the old file or the new one, never half of one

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
        with self.lock:
            if not self.allowed(digest):
                with open(self.allow_file, "a", encoding="ascii") as f:
                    f.write(digest + "\n")
                self.log("allow", digest=digest)

    def disallow(self, digest):
        with self.lock:
            try:
                with open(self.allow_file, encoding="ascii") as f:
                    keep = [l for l in f if l.strip() != digest]
            except FileNotFoundError:
                return
            self._write_atomic(self.allow_file, "".join(keep), 0o600, False)
            self.log("disallow", digest=digest)

    # --- quarantine: <sha256>.data (0400) + <sha256>.json (owner uid, original path, reason, time)
    def total_bytes(self):
        return sum(os.path.getsize(os.path.join(self.qdir, n)) for n in os.listdir(self.qdir) if n.endswith(".data"))

    def quarantine(self, data, uid, path, reason):
        digest = sha256(data)
        data_path = os.path.join(self.qdir, digest + ".data")
        meta_path = os.path.join(self.qdir, digest + ".json")
        with self.lock:
            if not os.path.exists(data_path):  # content-addressed: the same bytes are never rewritten
                self._write_atomic(data_path, data, 0o400, True)
            old = self._meta(meta_path)
            if old is not None and old.get("uid") != uid:
                # identical bytes already quarantined for another account: that record stays theirs (nobody can take it over)
                self.log("quarantine-duplicate", digest=digest, uid=uid, path=path)
                return digest
            meta = {"uid": uid, "path": path, "reason": reason, "time": int(time.time())}
            self._write_atomic(meta_path, json.dumps(meta), 0o600, False)
            self.log("quarantine", digest=digest, **meta)
        return digest

    @staticmethod
    def _meta(path):
        try:
            with open(path, encoding="utf-8") as f:
                m = json.load(f)
            return m if isinstance(m, dict) else None
        except (FileNotFoundError, ValueError):
            return None

    def list(self, uid=None):
        out = []
        for name in sorted(os.listdir(self.qdir)):
            if not name.endswith(".json") or not _SHA.match(name[:-5]):
                continue
            meta = self._meta(os.path.join(self.qdir, name))
            if meta is not None and (uid is None or meta.get("uid") == uid):
                out.append(dict(meta, id=name[:-5]))
        return out

    def get(self, digest, uid=None):
        """(data, meta) for one item; None when it is absent, damaged or belongs to another uid (uid=None: root, any)."""
        if not _SHA.match(digest):
            return None
        meta = self._meta(os.path.join(self.qdir, digest + ".json"))
        if meta is None or (uid is not None and meta.get("uid") != uid):
            return None
        try:
            with open(os.path.join(self.qdir, digest + ".data"), "rb") as f:
                data = f.read()
        except FileNotFoundError:
            return None
        return (data, meta) if sha256(data) == digest else None  # a truncated or altered file is never restored

    def delete(self, digest, uid=None):
        with self.lock:
            if self.get(digest, uid) is None:
                return False
            for ext in (".data", ".json"):
                p = os.path.join(self.qdir, digest + ext)
                os.chmod(p, 0o600)  # a read-only file cannot be unlinked on Windows (tests); harmless on Linux
                os.unlink(p)
            self.log("delete", digest=digest)
            return True

    def log(self, event, **fields):
        with self.lock:
            try:
                if os.path.getsize(self.log_file) > LOG_MAX:
                    os.replace(self.log_file, self.log_file + ".1")  # keeps one old log: bounded disk use
            except FileNotFoundError:
                pass
            with open(self.log_file, "a", encoding="utf-8") as f:
                f.write(json.dumps(dict(fields, event=event, time=int(time.time()))) + "\n")
