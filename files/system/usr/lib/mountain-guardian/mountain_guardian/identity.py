"""Who owns a path: 'image' (signed read-only /usr), 'flatpak:<app-id>', or 'user'. Symlinks are resolved first,
so a link inside a Flatpak folder that points out of it is 'user'."""
import posixpath as pp  # the daemon runs on Linux: always POSIX path rules
import re

_APP_ID = re.compile(r"^[A-Za-z0-9_]+(\.[A-Za-z0-9_-]+)+$")
FLATPAK_SYSTEM = "/var/lib/flatpak/app"


def classify(path, homes=()):
    """homes: home directories of real users, to find ~/.var/app/<id>."""
    if not isinstance(path, str) or "\0" in path or not pp.isabs(path):
        return "user"
    real = pp.realpath(path)
    if real == "/usr" or real.startswith("/usr/"):
        return "image"
    roots = [FLATPAK_SYSTEM] + [pp.join(h, ".var", "app") for h in homes]
    for root in roots:
        root = pp.realpath(root)
        if real.startswith(root + "/"):
            app = real[len(root) + 1:].split("/", 1)[0]
            if _APP_ID.match(app):
                return "flatpak:" + app
    return "user"
