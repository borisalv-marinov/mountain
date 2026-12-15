#!/usr/bin/env bash
# Tests mountain-lite-mode decisions via env overrides (no GPU needed).
S=$(dirname "$0")/../files/system/usr/libexec/mountain-lite-mode
rc=0
t() { # renderer mem_kb expected
  out=$(MOUNTAIN_RENDERER=$1 MOUNTAIN_MEM_KB=$2 bash "$S" --dry-run)
  if [[ $out == "$3" ]]; then echo "ok: $1 / $2"; else echo "FAIL: $1 / $2 -> '$out' (want '$3')"; rc=1; fi
}
t 'llvmpipe (LLVM 19.1, 256 bits)' 16000000 'lite: on (software rendering)'
t 'AMD Radeon Graphics (radeonsi, renoir)' 16000000 'lite: off'
t 'NVIDIA GeForce RTX 3060' 3500000 'lite: on (low memory)'
t 'Mesa Intel(R) UHD Graphics 620' 8000000 'lite: off'
t '' 8000000 'lite: off'

# --force on|snappy|off (plan Task 6): the user's manual switch. Fake kwriteconfig6/dbus-send log every call; HOME and the state dir are temporary.
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; mkdir -p "$T/bin"
printf '#!/bin/sh\necho "kw $*" >> "$LOG"\n' > "$T/bin/kwriteconfig6"; printf '#!/bin/sh\necho "dbus $*" >> "$LOG"\n' > "$T/bin/dbus-send"
chmod +x "$T/bin/"*
f() { # label expected-exit args... ; sets $out and $LOG; every call starts from a clean account
  local label=$1 want=$2; shift 2; rm -rf "$T/h" "$T/state"; mkdir -p "$T/h"; LOG=$T/log; : > "$LOG"
  out=$(PATH="$T/bin:$PATH" HOME=$T/h XDG_STATE_HOME=$T/state LOG=$LOG MOUNTAIN_RENDERER='AMD Radeon Graphics (radeonsi)' MOUNTAIN_MEM_KB=16000000 bash "$S" "$@" 2>&1); got=$?
  [[ $got == "$want" ]] && echo "ok: $label: exit $got" || { echo "FAIL: $label: exit $got (want $want)"; rc=1; }
}
has() { grep -qxF -- "$2" "$LOG" && echo "ok: $1" || { echo "FAIL: $1 (missing '$2'; log: $(tr '\n' '|' < "$LOG"))"; rc=1; }; }
hasnt() { grep -qF -- "$2" "$LOG" && { echo "FAIL: $1 (found '$2')"; rc=1; } || echo "ok: $1"; }
say() { [[ $out == "$2" ]] && echo "ok: $1" || { echo "FAIL: $1: '$out' (want '$2')"; rc=1; }; }
B='kw --file kwinrc --group Plugins --key blurEnabled'; C='kw --file kwinrc --group Plugins --key contrastEnabled'; A='kw --file kdeglobals --group KDE --key AnimationDurationFactor'
f "force on" 0 --force on;       say "force on says so" "lite: forced on"
has "on: blur off" "$B false"; has "on: contrast off" "$C false"; has "on: animations 0" "$A 0"; has "on: KWin reconfigured" "dbus --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure"
[[ $(cat "$T/state/mountain/lite-mode" 2>/dev/null) == on ]] && echo "ok: on: the choice is remembered (auto detection must not undo it)" || { echo "FAIL: on: mark does not hold 'on'"; rc=1; }
[[ ! -e $T/h/.var ]] && echo "ok: on: no Edge --disable-gpu (a forced profile is not a driver fix)" || { echo "FAIL: on touched Edge flags"; rc=1; }
f "force snappy" 0 --force snappy; say "force snappy says so" "lite: forced snappy"
has "snappy: blur off" "$B false"; has "snappy: contrast off" "$C false"; has "snappy: animations back to the shipped value" "$A --delete"
hasnt "snappy: animations are not zeroed" "$A 0"
f "force off" 0 --force off;     say "force off says so" "lite: forced off"
has "off: blur back to shipped" "$B --delete"; has "off: contrast back to shipped" "$C --delete"; has "off: animations back to shipped" "$A --delete"
hasnt "off: nothing is switched off" " false"
f "force ignores the once-per-account mark" 0 --force on; mkdir -p "$T/state/mountain"; : > "$T/state/mountain/lite-mode"; : > "$LOG"
PATH="$T/bin:$PATH" HOME=$T/h XDG_STATE_HOME=$T/state LOG=$LOG bash "$S" --force snappy >/dev/null; has "an old mark does not stop --force" "$B false"
f "force on a strong GPU still applies" 0 --force on; has "force beats the hardware check" "$B false"
f "force dry run" 0 --force snappy --dry-run; say "dry run says so" "lite: forced snappy"; [[ ! -s $LOG && ! -e $T/state ]] && echo "ok: dry run writes nothing" || { echo "FAIL: dry run wrote"; rc=1; }
f "force without a profile" 2 --force;        [[ ! -s $LOG ]] && echo "ok: nothing written" || { echo "FAIL: wrote"; rc=1; }
f "force with a bad profile" 2 --force fast;  [[ ! -s $LOG ]] && echo "ok: nothing written" || { echo "FAIL: wrote"; rc=1; }
# the automatic path is unchanged: a mark stops it silently, a weak PC is switched
f "auto with a mark" 0; mkdir -p "$T/state/mountain"; : > "$T/state/mountain/lite-mode"; : > "$LOG"
PATH="$T/bin:$PATH" HOME=$T/h XDG_STATE_HOME=$T/state LOG=$LOG MOUNTAIN_MEM_KB=1000000 bash "$S" >/dev/null; [[ ! -s $LOG ]] && echo "ok: auto run with a mark does nothing" || { echo "FAIL: auto ran again"; rc=1; }
exit $rc
