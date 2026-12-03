#!/usr/bin/env bash
# "Updates stopped" warning: right age, right words, at most one message every 3 days.
set -uo pipefail
s=$(dirname "$0")/../files/system/usr/libexec/mountain-update-age
t=$(mktemp -d); bad=0
ok() { if [[ $2 =~ $3 ]]; then echo "PASS $1"; else echo "FAIL $1: got '$2'"; bad=1; fi; }
printf 'NAME="Mountain"\nMOUNTAIN_BUILD="20261101"\n' > "$t/os"
run() { MOUNTAIN_OS_RELEASE=$t/os MOUNTAIN_STATE=$t/state MOUNTAIN_TODAY=$1 MOUNTAIN_STAGED=$2 bash "$s" --print; }
ok "10 days old: quiet" "$(run 20261111 no)" '^age=10 staged=no say=none$'
ok "21 days old: still quiet" "$(run 20261122 no)" 'say=none$'
ok "30 days, nothing staged: updates may have stopped" "$(run 20261201 no)" '^age=30 .*not updated for 30 days.*may have stopped'
ok "30 days, update staged: restart" "$(run 20261201 yes)" 'Restart your PC'
printf 'NAME="Fedora"\n' > "$t/os2"
ok "not a Mountain build: says nothing" "$(MOUNTAIN_OS_RELEASE=$t/os2 bash "$s" --print; echo "rc=$?")" '^rc=0$'
# the message itself: notify-send stubbed, second call within 3 days is silent
mkdir -p "$t/bin"; printf '#!/bin/sh\necho told >> "%s/told"\n' "$t" > "$t/bin/notify-send"; chmod +x "$t/bin/notify-send"
for _ in 1 2; do PATH=$t/bin:$PATH MOUNTAIN_OS_RELEASE=$t/os MOUNTAIN_STATE=$t/state MOUNTAIN_TODAY=20261201 MOUNTAIN_STAGED=no bash "$s"; done
ok "told once, not twice in 3 days" "$(grep -c told "$t/told" 2>/dev/null)" '^1$'
rm -rf "$t"; exit $bad
