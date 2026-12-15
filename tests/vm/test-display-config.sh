#!/usr/bin/env bash
# Proves tests/vm/display-config.sh and the --force profiles end to end with fake KDE tools (a stateful kreadconfig6/kwriteconfig6):
# every row passes on a healthy "session", the rows fail when KWin restarts or a value is wrong, and the user's own settings come back.
cd "$(dirname "$0")/../.." || exit 1
bad=0; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; mkdir -p "$T/bin" "$T/h"
eq() { [[ $2 == "$3" ]] && echo "PASS $1" || { echo "FAIL $1: got '$2' want '$3'"; bad=1; }; }
# fake store: lines "file|group|key=value"; shipped defaults come from the --default argument, like the real cascade
cat > "$T/bin/kwriteconfig6" <<'X'
#!/bin/bash
f= g= k= v= del=0; while (($#)); do case $1 in --file) f=$2; shift 2;; --group) g=$2; shift 2;; --key) k=$2; shift 2;; --delete) del=1; shift;; *) v=$1; shift;; esac; done
grep -vF "$f|$g|$k=" "$STORE" > "$STORE.n" 2>/dev/null; mv "$STORE.n" "$STORE"; (( del )) || echo "$f|$g|$k=$v" >> "$STORE"
X
cat > "$T/bin/kreadconfig6" <<'X'
#!/bin/bash
f= g= k= d=; while (($#)); do case $1 in --file) f=$2; shift 2;; --group) g=$2; shift 2;; --key) k=$2; shift 2;; --default) d=$2; shift 2;; *) shift;; esac; done
v=$(grep -F "$f|$g|$k=" "$STORE" | tail -1 | sed 's/^[^=]*=//'); [[ -n $v ]] && echo "$v" || echo "$d"
X
printf '#!/bin/sh\nif [ -n "$KWIN_RESTARTS" ]; then n=$(cat "$PIDF"); echo $((n+1)) > "$PIDF"; fi\n' > "$T/bin/dbus-send"
printf '#!/bin/sh\ncat "$PIDF"\n' > "$T/bin/pgrep"
chmod +x "$T/bin/"*
printf 'Compositing\n  Atomic Mode Setting on GPU 0: true\n' > "$T/info"
printf '#!/bin/sh\nexit 0\n' > "$T/personalize"; chmod +x "$T/personalize"
run() { PATH="$T/bin:$PATH" HOME=$T/h XDG_STATE_HOME=$T/state STORE=$T/store PIDF=$T/pid LOG=/dev/null MOUNTAIN_RENDERER=x MOUNTAIN_MEM_KB=16000000 \
  MOUNTAIN_LITE=$PWD/files/system/usr/libexec/mountain-lite-mode MOUNTAIN_PERSONALIZE=$T/personalize MOUNTAIN_SESSION_TYPE=${ST:-wayland} MOUNTAIN_KWIN_INFO=$T/info \
  bash tests/vm/display-config.sh; }
fresh() { : > "$T/store"; echo 4242 > "$T/pid"; rm -rf "$T/state"; echo "kwinrc|Compositing|AllowTearing=false" >> "$T/store"; }
fresh; o=$(run); eq "healthy session: exit 0" "$?" 0
eq "healthy: no FAIL rows" "$(grep -c '^FAIL' <<<"$o")" 0
eq "healthy: three profiles and both glass toggles pass (9 PASS in profile and glass rows)" "$(grep -cE '^PASS (profile|glass)' <<<"$o")" 8
grep -q '^UNTESTED Adaptive Sync' <<<"$o"; eq "Adaptive Sync is UNTESTED, not PASS" "$?" 0
eq "user's settings are back (store has only AllowTearing)" "$(cat "$T/store")" "kwinrc|Compositing|AllowTearing=false"
[[ ! -e $T/state/mountain/lite-mode ]]; eq "the mark made by --force is removed again" "$?" 0
fresh; echo "kwinrc|Plugins|blurEnabled=false" >> "$T/store"; echo "kdeglobals|KDE|AnimationDurationFactor=0.5" >> "$T/store"; mkdir -p "$T/state/mountain"; : > "$T/state/mountain/lite-mode"
run >/dev/null; grep -q 'Plugins|blurEnabled=false' "$T/store" && grep -q 'AnimationDurationFactor=0.5' "$T/store"; eq "the user's own values are restored" "$?" 0
[[ -e $T/state/mountain/lite-mode && ! -s $T/state/mountain/lite-mode ]]; eq "an empty mark stays an empty mark" "$?" 0
fresh; o=$(KWIN_RESTARTS=1 run); eq "KWin restarting: exit 1" "$?" 1
grep -q '^FAIL profile on: kwin_wayland restarted' <<<"$o"; eq "the restart is named" "$?" 0
fresh; o=$(ST=x11 run); eq "X11 session: exit 1" "$?" 1
fresh; echo "kwinrc|Compositing|AllowTearing=true" > "$T/store"; o=$(run); eq "tearing allowed: exit 1" "$?" 1
fresh; printf 'Atomic Mode Setting on GPU 0: false\n' > "$T/info"; o=$(run); eq "no atomic modesetting: exit 1" "$?" 1
(( bad )) && { echo "display-config self-test: FAILED"; exit 1; }; echo "display-config self-test: ok"
