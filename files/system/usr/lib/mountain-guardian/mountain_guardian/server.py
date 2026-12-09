"""The daemon: a Unix socket, one JSON line in, one JSON line out. The caller is identified by SO_PEERCRED (the kernel's
answer, not the request's). Files are read, written and removed AS the caller (subprocess user=uid), so a path the caller
cannot touch cannot be used to make root touch it. Changes that weaken protection need polkit (org.mountain.guardian.change).
"""
import json
import os
import signal
import posixpath
import socket
import socketserver
import struct
import subprocess
import sys
import threading

from . import identity, policy
from .store import Store, sha256

SOCK = "/run/mountain-guardian/sock"  # RuntimeDirectory of the unit
STATE = "/var/lib/mountain-guardian"
LIB = "/usr/lib/mountain-guardian"
RULES = "/usr/share/mountain-guardian/rules"
ACTION = "org.mountain.guardian.change"
MAX_REQ = 65536
MAX_FILE = 100 * 1024 * 1024

# runs as the caller (never as root): the kernel enforces what the caller may read, write or delete
_READ = ("import os,stat,sys;f=os.open(sys.argv[1],os.O_RDONLY|os.O_NOFOLLOW);"
         "assert stat.S_ISREG(os.fstat(f).st_mode);sys.stdout.buffer.write(os.read(f,int(sys.argv[2])+1))")
_WRITE = ("import os,sys;f=os.open(sys.argv[1],os.O_WRONLY|os.O_CREAT|os.O_EXCL|os.O_NOFOLLOW,0o600);"
          "os.write(f,sys.stdin.buffer.read())")


def _as(uid, gid, code, *args, data=None):
    r = subprocess.run([sys.executable, "-I", "-c", code, *args], input=data, capture_output=True, timeout=60,
                       user=uid, group=gid, extra_groups=[], env={})
    return r.returncode == 0, r.stdout


def read_as(uid, gid, path):
    ok, out = _as(uid, gid, _READ, path, str(MAX_FILE))
    return out if ok and len(out) <= MAX_FILE else None


def write_as(uid, gid, path, data):
    return _as(uid, gid, _WRITE, path, data=data)[0]


def remove_as(uid, gid, path):
    return subprocess.run(["/usr/bin/rm", "-f", "--", path], user=uid, group=gid, extra_groups=[],
                          capture_output=True, timeout=30, env={}).returncode == 0


LAST_SCAN_ERROR = ""
LAST_SANDBOX = ""


def _run_group(cmd, data, timeout):
    """the unprivileged fallback scanner in its own process group: on a timeout the whole group dies, not only the direct child"""
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                         user=65534, group=65534, extra_groups=[], env={}, start_new_session=True)
    try:
        out, err = p.communicate(data, timeout=timeout)
    except BaseException:
        try:
            os.killpg(p.pid, signal.SIGKILL)
        except OSError:
            pass
        p.wait()
        raise
    try:
        os.killpg(p.pid, signal.SIGKILL)  # anything the scanner left behind
    except OSError:
        pass
    return subprocess.CompletedProcess(cmd, p.returncode, out, err)


def _parse(r):
    try:
        res = json.loads(r.stdout.decode().strip().splitlines()[-1])
    except (ValueError, IndexError):
        res = {}
    if r.returncode == 0 and "hits" in res:
        return res["hits"], ""
    return None, ("rc=%d %s %s" % (r.returncode, res.get("error", ""), r.stderr.decode(errors="replace").strip()[-300:])).strip()


def scan(data):
    """list of rule names, [] = clean, None = could not scan (never 'clean').
    Preferred sandbox: a transient systemd unit (no network, read-only FS, own memory cap). The first VM run showed that
    systemd-run is refused from inside this daemon's own sandbox ("Connection reset by peer"), so the fallback drops to the
    unprivileged user nobody with hard resource limits (no new privileges, no network family but AF_UNIX: inherited from the unit).
    LAST_SANDBOX says which one ran; both fail closed (None = warning)."""
    global LAST_SCAN_ERROR, LAST_SANDBOX
    LAST_SCAN_ERROR, LAST_SANDBOX = "", ""
    props = ["PrivateNetwork=yes", "NoNewPrivileges=yes", "ProtectSystem=strict", "ProtectHome=yes", "PrivateTmp=yes",
             "DynamicUser=yes", "MemoryMax=1500M", "RuntimeMaxSec=90", "CapabilityBoundingSet=",
             "SystemCallFilter=@system-service", "SystemCallArchitectures=native", "LockPersonality=yes",
             "RestrictNamespaces=yes", "RestrictAddressFamilies=AF_UNIX"]
    code = ("import sys;sys.path[:0]=[%r,%r];from mountain_guardian import scanner;sys.exit(scanner.main(['x',%r]))"
            % (LIB, LIB + "/site", RULES))
    cmd = ["systemd-run", "--wait", "--pipe", "--quiet", "--collect"]
    for p in props:
        cmd += ["-p", p]
    err = ""
    try:
        hits, err = _parse(subprocess.run(cmd + ["--", "/usr/bin/python3", "-I", "-c", code], input=data, capture_output=True, timeout=120))
        if hits is not None:
            LAST_SANDBOX = "systemd-run"
            return hits
    except Exception as e:
        err = "%s: %s" % (type(e).__name__, e)
    print("scan: systemd-run sandbox unavailable (%s); using the unprivileged fallback" % err, file=sys.stderr, flush=True)
    try:
        lim = ["/usr/bin/prlimit", "--cpu=90", "--fsize=0", "--core=0", "--nofile=64", "--nproc=64", "--"]
        hits, err2 = _parse(_run_group(lim + ["/usr/bin/python3", "-I", "-c", code], data, 120))
        if hits is not None:
            LAST_SANDBOX = "uid-drop"
            return hits
        err += " | fallback: " + err2
    except Exception as e:
        err += " | fallback: %s: %s" % (type(e).__name__, e)
    LAST_SCAN_ERROR = err
    print("scan failed:", err, file=sys.stderr, flush=True)  # the journal shows why (the verdict is a warning, never clean)
    return None


def proc_start(pid):
    """process start time (clock ticks since boot) from /proc: read when the connection is accepted, pins the caller against pid reuse"""
    try:
        with open("/proc/%d/stat" % pid) as f:
            return f.read().rsplit(")", 1)[1].split()[19]
    except Exception:
        return None


def authorize(pid, uid, start=None):
    """polkit decides (may show a password prompt in the caller's session)."""
    try:
        start = start or proc_start(pid)
        if start is None:
            return False
        return subprocess.run(["pkcheck", "--action-id", ACTION, "--process", "%d,%s,%d" % (pid, start, uid),
                               "--allow-user-interaction"], capture_output=True, timeout=300).returncode == 0
    except Exception:
        return False


def homes():
    import pwd  # Linux only: imported here so the pure logic still runs in tests on any OS
    return [p.pw_dir for p in pwd.getpwall() if 1000 <= p.pw_uid < 60000]


DEFAULT_ENV = dict(read_as=read_as, write_as=write_as, remove_as=remove_as, scan=scan, authorize=authorize, homes=homes)


_HEAVY = threading.BoundedSemaphore(2)  # at most two scans/reads of big files at once: memory stays bounded
QUOTA = 2 * 1024 ** 3  # all quarantined bytes together


def handle(req, creds, store, env=DEFAULT_ENV):
    """req: dict from the caller. creds: (pid, uid, gid[, start]) from the kernel. Returns a dict."""
    if req.get("op") in ("scan", "quarantine", "allow_path"):
        with _HEAVY:
            return _handle(req, creds, store, env)
    return _handle(req, creds, store, env)


def _handle(req, creds, store, env):
    pid, uid, gid = creds[:3]
    start = creds[3] if len(creds) > 3 else None
    op = req.get("op")
    mine = None if uid == 0 else uid  # root sees everything
    if uid == 0 and op in ("scan", "quarantine", "allow_path"):
        # the path helpers run as the caller; as root they would follow a user-planted symlink in a folder name
        return {"ok": False, "error": "path operations are for user accounts only"}
    if op == "status":
        return {"ok": True, "state": "running", "quarantined": len(store.list(mine))}
    if op == "list":
        return {"ok": True, "items": store.list(mine)}
    if op == "scan":
        path = req.get("path")
        if not isinstance(path, str) or not posixpath.isabs(path):
            return {"ok": False, "error": "absolute path needed"}
        data = env["read_as"](uid, gid, path)
        if data is None:
            return {"ok": False, "error": "cannot read (missing, not yours, not a regular file, or too large)"}
        ident = identity.classify(path, env["homes"]())
        digest = sha256(data)
        hits = env["scan"](data)
        verdict, reason = policy.decide("file_new", ident, hits, store.allowed(digest))
        if verdict == "quarantine":
            if len(store.list(mine)) >= 500 or store.total_bytes() + len(data) > QUOTA:  # nobody can fill the disk through the quarantine
                return {"ok": False, "error": "quarantine is full: delete items first"}
            rid = store.quarantine(data, uid, path, reason)
            if not env["remove_as"](uid, gid, path):  # kept in quarantine either way; say so
                reason += " (stored, but the original could not be removed)"
        res = {"ok": True, "verdict": verdict, "reason": reason, "identity": ident, "id": rid if verdict == "quarantine" else digest}
        if LAST_SANDBOX:
            res["sandbox"] = LAST_SANDBOX
        if hits is None and LAST_SCAN_ERROR:
            res["detail"] = LAST_SCAN_ERROR
        return res
    if op == "quarantine":  # a scanner (ClamAV in mountain-security) found it: the caller's own file goes into root-owned quarantine
        path = req.get("path")
        if not isinstance(path, str) or not posixpath.isabs(path):
            return {"ok": False, "error": "absolute path needed"}
        data = env["read_as"](uid, gid, path)
        if data is None:
            return {"ok": False, "error": "cannot read (missing, not yours, not a regular file, or too large)"}
        if len(store.list(mine)) >= 500 or store.total_bytes() + len(data) > QUOTA:
            return {"ok": False, "error": "quarantine is full: delete items first"}
        name = str(req.get("reason") or "scanner")[:200]
        rid = store.quarantine(data, uid, path, "scanner: " + name)
        removed = env["remove_as"](uid, gid, path)
        return {"ok": True, "id": rid, "removed": bool(removed)}
    if op == "is_allowed":  # a hash the owner allowed (Active Protection asks before it reports a file)
        h = req.get("sha256")
        return {"ok": True, "allowed": isinstance(h, str) and bool(store.allowed(h))}
    if op == "allow_path":  # "keep this file": the caller's own file, admin approval, then its content is trusted
        path = req.get("path")
        if not isinstance(path, str) or not posixpath.isabs(path):
            return {"ok": False, "error": "absolute path needed"}
        data = env["read_as"](uid, gid, path)
        if data is None:
            return {"ok": False, "error": "cannot read (missing, not yours, not a regular file, or too large)"}
        if not env["authorize"](pid, uid, start):
            return {"ok": False, "error": "not authorized"}
        store.allow(sha256(data))
        return {"ok": True, "id": sha256(data)}
    if op == "delete":
        return {"ok": store.delete(str(req.get("id")), mine)}
    if op in ("allow", "restore"):
        item = store.get(str(req.get("id")), mine)
        if item is None:
            return {"ok": False, "error": "no such item"}
        if not env["authorize"](pid, uid, start):
            return {"ok": False, "error": "not authorized"}
        data, meta = item
        digest = meta["sha"]  # the allowlist holds content hashes; the id names one record
        if op == "restore" and uid != meta["uid"]:
            return {"ok": False, "error": "only the owner can restore it"}
        store.allow(digest)  # content the user trusted is not quarantined again
        if op == "restore":
            target = meta["path"]
            for n in range(0, 20):  # the original name may be taken: name.restored, name.restored.1, ...
                if env["write_as"](uid, gid, target, data):
                    break
                target = meta["path"] + ".restored" + (".%d" % n if n else "")
            else:
                store.disallow(digest)  # nothing came back, so the content is not trusted either
                return {"ok": False, "error": "could not write the file back"}
            store.delete(str(req["id"]), None)
            return {"ok": True, "restored": target}
        return {"ok": True}
    return {"ok": False, "error": "unknown op"}


_CONN = threading.BoundedSemaphore(64)  # connections served at once


class _Handler(socketserver.StreamRequestHandler):
    def handle(self):
        if not _CONN.acquire(blocking=False):  # too busy: refuse at once, never queue threads
            return
        try:
            try:
                creds = struct.unpack("3i", self.request.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, struct.calcsize("3i")))
                creds = creds + (proc_start(creds[0]),)  # at accept time, before the client can exit and its pid be reused
                # an absolute deadline: a client sending one byte every 4 s cannot hold the thread (socket shut down after 10 s)
                timer = threading.Timer(10, lambda: self.request.shutdown(socket.SHUT_RDWR))
                timer.daemon = True
                timer.start()
                try:
                    line = self.rfile.readline(MAX_REQ + 1)
                finally:
                    timer.cancel()
                if len(line) > MAX_REQ:
                    raise ValueError("request too large")
                req = json.loads(line)
                if not isinstance(req, dict):
                    raise ValueError("object needed")
                res = handle(req, creds, self.server.store)
            except Exception as e:
                print("bad request: %r raw=%r" % (e, locals().get("line", b"")[:120]), file=sys.stderr, flush=True)  # the journal shows what arrived
                res = {"ok": False, "error": "bad request: %s" % type(e).__name__}
            try:
                self.wfile.write((json.dumps(res) + "\n").encode())
            except OSError:
                pass
        finally:
            _CONN.release()


def serve(sock=SOCK, state=STATE):
    class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):  # defined here: Unix sockets are Linux-only
        daemon_threads = True

    if os.path.exists(sock):
        os.unlink(sock)
    old = os.umask(0o111)  # socket mode 0666: any local user may ask; what they may DO is decided per caller
    try:
        srv = Server(sock, _Handler)
    finally:
        os.umask(old)
    srv.store = Store(state)
    srv.serve_forever()
