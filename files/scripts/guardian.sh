#!/usr/bin/env bash
# Install YARA-X (not in Fedora's repos) for Guardian's scanner, from PyPI with a pinned hash, into the image's /usr.
# The build fails when it cannot be installed or imported: Guardian is never shipped half-on.
set -euo pipefail
lib=/usr/lib/mountain-guardian
python3 -m pip install --quiet --no-deps --require-hashes --only-binary=:all: --target "$lib/site" \
  -r /usr/share/mountain-guardian/requirements.txt
python3 -I -c "import sys; sys.path.insert(0, '$lib/site'); import yara_x; yara_x.compile('rule t { condition: true }')"
chmod -R go-w "$lib"
