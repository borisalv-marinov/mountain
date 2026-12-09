"""Guardian unit tests (pure logic, no root, no Linux needed):  python -m unittest discover -s tests/guardian
The socket, SO_PEERCRED, polkit and systemd-run parts are exercised in the VM (tests/vm/guardian.sh)."""
import io
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "files", "system", "usr", "lib", "mountain-guardian"))
from mountain_guardian import identity, policy, scanner, server  # noqa: E402
from mountain_guardian.store import Store, sha256  # noqa: E402

try:
    import yara_x  # noqa: F401
    HAVE_YARA = True
except ImportError:
    HAVE_YARA = False

RULE = 'rule mountain_test_marker { strings: $a = "MOUNTAIN-GUARDIAN-TEST-STRING" condition: $a }\n'


class PolicyTable(unittest.TestCase):
    def test_rows(self):
        rows = [
            (("file_new", "user", [], False), "allow"),
            (("file_new", "user", ["r"], False), "quarantine"),
            (("file_new", "user", ["r"], True), "allow"),         # allowlisted by the user (admin-authorized)
            (("file_new", "user", None, False), "warn"),          # could not scan is never 'clean'
            (("file_new", "flatpak:org.x.App", ["r"], False), "quarantine"),
            (("file_new", "image", ["r"], False), "warn"),        # never move the signed system image
            (("file_new", "image", [], False), "allow"),
            (("persistence", "user", [], False), "warn"),
            (("flatpak_perm", "flatpak:org.x.App", [], False), "warn"),
            (("nonsense", "user", [], False), "warn"),            # unknown input warns, never allows
            (("file_new", None, [], False), "warn"),
        ]
        for args, want in rows:
            self.assertEqual(policy.decide(*args)[0], want, args)


class Identity(unittest.TestCase):
    def test_classes(self):
        self.assertEqual(identity.classify("/usr/bin/ls"), "image")
        self.assertEqual(identity.classify("/usr/../etc/passwd"), "user")  # normalised first
        self.assertEqual(identity.classify("relative/path"), "user")
        self.assertEqual(identity.classify("/tmp/a\0b"), "user")
        self.assertEqual(identity.classify("/var/home/u/Downloads/x"), "user")
        self.assertEqual(identity.classify("/var/lib/flatpak/app/org.mozilla.firefox/x86_64/f"), "flatpak:org.mozilla.firefox")
        self.assertEqual(identity.classify("/var/lib/flatpak/app/not an id/x"), "user")

    @unittest.skipIf(os.name == "nt", "POSIX paths and symlinks")
    def test_symlink_out_of_flatpak_is_user(self):
        with tempfile.TemporaryDirectory() as d:
            app = os.path.join(d, ".var", "app", "org.x.App")
            os.makedirs(app)
            target = os.path.join(d, "outside.txt")
            open(target, "w").close()
            try:
                os.symlink(target, os.path.join(app, "link"))
            except OSError:
                self.skipTest("symlinks not permitted here")
            self.assertEqual(identity.classify(os.path.join(app, "link"), [d]), "user")
            open(os.path.join(app, "real"), "w").close()
            self.assertEqual(identity.classify(os.path.join(app, "real"), [d]), "flatpak:org.x.App")


class StoreTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.s = Store(os.path.join(self.tmp.name, "state"))

    def tearDown(self):
        self.tmp.cleanup()

    def test_quarantine_roundtrip_and_owner_isolation(self):
        d = self.s.quarantine(b"evil", 1000, "/home/a/x", "matched r")
        self.assertEqual(d, Store.record_id(sha256(b"evil"), 1000, "/home/a/x"))
        self.assertEqual(self.s.get(d, 1000)[0], b"evil")
        self.assertEqual(self.s.get(d, 1000)[1]["sha"], sha256(b"evil"))
        self.assertIsNone(self.s.get(d, 1001))          # another account cannot see or take it
        self.assertEqual(len(self.s.list(1001)), 0)
        self.assertEqual(len(self.s.list(None)), 1)     # root sees all
        self.assertFalse(self.s.delete(d, 1001))
        self.assertTrue(self.s.delete(d, 1000))

    def test_bad_ids_are_refused(self):
        for bad in ("../etc/passwd", "x" * 64, "", "A" * 64, "0" * 63):
            self.assertIsNone(self.s.get(bad))
            self.assertFalse(self.s.delete(bad))
            with self.assertRaises(ValueError):
                self.s.allow(bad)

    def test_allowlist(self):
        d = sha256(b"fine")
        self.assertFalse(self.s.allowed(d))
        self.s.allow(d)
        self.s.allow(d)
        self.assertTrue(self.s.allowed(d))
        with open(self.s.allow_file) as f:
            self.assertEqual(f.read().count(d), 1)


@unittest.skipUnless(HAVE_YARA, "yara_x not installed")
class ScannerTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        with open(os.path.join(self.tmp.name, "t.yar"), "w") as f:
            f.write(RULE)

    def tearDown(self):
        self.tmp.cleanup()

    def run_scan(self, data, rules=None):
        out = io.StringIO()
        rc = scanner.main(["x", rules or self.tmp.name], stdin=io.BytesIO(data), out=out)
        return rc, json.loads(out.getvalue())

    def test_hit_and_clean(self):
        self.assertEqual(self.run_scan(b"zz MOUNTAIN-GUARDIAN-TEST-STRING zz"), (0, {"hits": ["mountain_test_marker"]}))
        self.assertEqual(self.run_scan(b"hello"), (0, {"hits": []}))

    def test_broken_rules_are_an_error_not_clean(self):
        with open(os.path.join(self.tmp.name, "bad.yar"), "w") as f:
            f.write("rule broken {")
        rc, res = self.run_scan(b"hello")
        self.assertEqual(rc, 3)
        self.assertIn("error", res)
        self.assertNotIn("hits", res)

    def test_oversize_is_an_error(self):
        old = scanner.MAX_BYTES
        scanner.MAX_BYTES = 10
        try:
            rc, res = self.run_scan(b"x" * 11)
        finally:
            scanner.MAX_BYTES = old
        self.assertEqual(rc, 3)


class Handle(unittest.TestCase):
    """server.handle with fake I/O: who may do what."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = Store(os.path.join(self.tmp.name, "state"))
        self.removed, self.written, self.auth = [], [], True
        self.files = {"/home/a/bad": b"BAD", "/home/a/ok": b"OK"}
        self.hits = {b"BAD": ["r1"], b"OK": []}
        self.env = dict(
            read_as=lambda uid, gid, p: self.files.get(p),
            write_as=lambda uid, gid, p, d: self.written.append((uid, p, d)) or p not in self.files,
            remove_as=lambda uid, gid, p: self.removed.append(p) or self.files.pop(p, None) or True,
            scan=lambda data: self.hits.get(data),
            authorize=lambda pid, uid, start=None: self.auth,
            homes=lambda: ["/home/a"])

    def tearDown(self):
        self.tmp.cleanup()

    def call(self, req, uid=1000):
        return server.handle(req, (4242, uid, uid), self.store, self.env)

    def test_scan_threat_is_quarantined_and_removed(self):
        r = self.call({"op": "scan", "path": "/home/a/bad"})
        self.assertEqual((r["ok"], r["verdict"]), (True, "quarantine"))
        self.assertEqual(self.removed, ["/home/a/bad"])
        self.assertEqual(len(self.store.list(1000)), 1)

    def test_scan_clean_and_unscannable(self):
        self.assertEqual(self.call({"op": "scan", "path": "/home/a/ok"})["verdict"], "allow")
        self.files["/home/a/odd"] = b"ODD"           # scanner returns None for it
        r = self.call({"op": "scan", "path": "/home/a/odd"})
        self.assertEqual(r["verdict"], "warn")
        self.assertEqual(self.removed, [])           # a warning never deletes anything

    def test_scanner_reported_file_is_quarantined(self):
        r = self.call({"op": "quarantine", "path": "/home/a/ok", "reason": "Eicar-Test-Signature"})
        self.assertEqual((r["ok"], r["removed"]), (True, True))
        item = self.store.list(1000)[0]
        self.assertIn("Eicar", item["reason"])
        self.assertFalse(self.call({"op": "quarantine", "path": "rel"})["ok"])
        self.assertFalse(self.call({"op": "quarantine", "path": "/home/a/gone"})["ok"])

    def test_allow_path_needs_polkit_and_is_then_remembered(self):
        h = sha256(b"OK")
        self.assertFalse(self.call({"op": "is_allowed", "sha256": h})["allowed"])
        self.auth = False
        self.assertFalse(self.call({"op": "allow_path", "path": "/home/a/ok"})["ok"])
        self.assertFalse(self.call({"op": "is_allowed", "sha256": h})["allowed"])
        self.auth = True
        self.assertTrue(self.call({"op": "allow_path", "path": "/home/a/ok"})["ok"])
        self.assertTrue(self.call({"op": "is_allowed", "sha256": h})["allowed"])
        self.assertFalse(self.call({"op": "is_allowed", "sha256": 5})["allowed"])
        self.assertFalse(self.call({"op": "allow_path", "path": "rel"})["ok"])

    def test_same_bytes_from_another_account_cannot_take_over_a_record(self):
        self.files["/home/b/copy"] = b"BAD"
        self.assertTrue(self.call({"op": "quarantine", "path": "/home/a/bad", "reason": "x"}, uid=1000)["ok"])
        self.assertTrue(self.call({"op": "quarantine", "path": "/home/b/copy", "reason": "y"}, uid=1001)["ok"])
        self.assertEqual(len(self.store.list(1000)), 1)   # a's item is still a's, b has a record of their own
        self.assertEqual(len(self.store.list(1001)), 1)
        self.assertNotEqual(self.store.list(1000)[0]["id"], self.store.list(1001)[0]["id"])
        self.assertFalse(self.call({"op": "delete", "id": self.store.list(1000)[0]["id"]}, uid=1001)["ok"])

    def test_root_cannot_use_the_path_operations(self):
        for op in ("scan", "quarantine", "allow_path"):
            r = self.call({"op": op, "path": "/home/a/bad", "reason": "x"}, uid=0)
            self.assertFalse(r["ok"], op)
        self.assertEqual(self.written, [])

    def test_same_bytes_in_two_folders_are_two_items(self):
        self.files["/home/a/copy"] = b"BAD"
        self.call({"op": "quarantine", "path": "/home/a/bad", "reason": "x"})
        self.call({"op": "quarantine", "path": "/home/a/copy", "reason": "x"})
        items = self.store.list(1000)
        self.assertEqual(sorted(i["path"] for i in items), ["/home/a/bad", "/home/a/copy"])
        self.assertTrue(self.call({"op": "restore", "id": items[0]["id"]})["ok"])
        self.assertEqual(len(self.store.list(1000)), 1)                       # the other copy is still there
        self.assertIsNotNone(self.store.get(self.store.list(1000)[0]["id"], 1000))  # and its content too

    def test_failed_restore_does_not_leave_the_content_allowed(self):
        self.call({"op": "scan", "path": "/home/a/bad"})
        self.files["/home/a/bad"] = b"taken"
        for n in (".restored", ".restored.1"):
            self.files["/home/a/bad" + n] = b"taken"
        orig = self.env["write_as"]
        self.env["write_as"] = lambda uid, gid, p, d: False   # nothing can be written
        r = self.call({"op": "restore", "id": self.store.list(1000)[0]["id"]})
        self.env["write_as"] = orig
        self.assertFalse(r["ok"])
        self.assertFalse(self.store.allowed(sha256(b"BAD")))
        self.assertEqual(len(self.store.list(1000)), 1)    # still quarantined

    def test_restore_tries_counter_suffixes(self):
        self.call({"op": "scan", "path": "/home/a/bad"})
        self.files["/home/a/bad"] = b"x"
        self.files["/home/a/bad.restored"] = b"x"
        r = self.call({"op": "restore", "id": self.store.list(1000)[0]["id"]})
        self.assertEqual(r["restored"], "/home/a/bad.restored.1")

    def test_quota_refuses_when_full(self):
        server.QUOTA, old = 2, server.QUOTA
        try:
            r = self.call({"op": "quarantine", "path": "/home/a/bad", "reason": "x"})
        finally:
            server.QUOTA = old
        self.assertFalse(r["ok"])

    def test_damaged_store_files_are_skipped_not_fatal(self):
        self.call({"op": "scan", "path": "/home/a/bad"})
        with open(os.path.join(self.store.qdir, "f" * 64 + ".json"), "w") as f:
            f.write("{broken")
        self.assertEqual(len(self.store.list(1000)), 1)
        d = self.store.list(1000)[0]["id"]
        dp = os.path.join(self.store.qdir, sha256(b"BAD") + ".data")
        os.chmod(dp, 0o600)
        with open(dp, "wb") as f:
            f.write(b"truncated")
        self.assertIsNone(self.store.get(d, 1000))   # a damaged file is never restored

    def test_bad_requests(self):
        for req in ({"op": "scan"}, {"op": "scan", "path": "rel"}, {"op": "scan", "path": "/nope"}, {"op": "x"}, {}):
            self.assertFalse(self.call(req)["ok"], req)

    def test_listing_is_per_user(self):
        self.call({"op": "scan", "path": "/home/a/bad"})
        self.assertEqual(len(self.call({"op": "list"}, uid=1000)["items"]), 1)
        self.assertEqual(len(self.call({"op": "list"}, uid=1001)["items"]), 0)
        self.assertEqual(len(self.call({"op": "list"}, uid=0)["items"]), 1)

    def test_restore_needs_polkit_and_owner(self):
        d = self.call({"op": "scan", "path": "/home/a/bad"})["id"]
        self.auth = False
        self.assertEqual(self.call({"op": "restore", "id": d})["error"], "not authorized")
        self.assertEqual(self.written, [])
        self.assertFalse(self.store.allowed(sha256(b"BAD")))      # a refused request changes nothing
        self.assertEqual(self.call({"op": "restore", "id": d}, uid=1001)["error"], "no such item")
        self.auth = True
        self.assertEqual(self.call({"op": "restore", "id": d}, uid=0)["error"], "only the owner can restore it")
        r = self.call({"op": "restore", "id": d})
        self.assertTrue(r["ok"])
        self.assertEqual(self.written[-1][:2], (1000, "/home/a/bad"))
        self.assertTrue(self.store.allowed(sha256(b"BAD")))
        self.assertEqual(self.store.list(None), [])

    def test_restore_name_taken_uses_suffix(self):
        d = self.call({"op": "scan", "path": "/home/a/bad"})["id"]
        self.files["/home/a/bad"] = b"someone created it again"
        self.assertEqual(self.call({"op": "restore", "id": d})["restored"], "/home/a/bad.restored")

    def test_allowlisted_content_is_not_quarantined_again(self):
        d = self.call({"op": "scan", "path": "/home/a/bad"})["id"]
        self.call({"op": "allow", "id": d})
        self.removed.clear(); self.files["/home/a/bad"] = b"BAD"  # the same content shows up again
        self.assertEqual(self.call({"op": "scan", "path": "/home/a/bad"})["verdict"], "allow")
        self.assertEqual(self.removed, [])

    def test_allow_needs_polkit(self):
        d = self.call({"op": "scan", "path": "/home/a/bad"})["id"]
        self.auth = False
        self.assertFalse(self.call({"op": "allow", "id": d})["ok"])
        self.assertFalse(self.store.allowed(d))


if __name__ == "__main__":
    unittest.main()
