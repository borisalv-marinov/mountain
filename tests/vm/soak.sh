#!/usr/bin/env bash
# Soak and stability test (plan Task 2, items #57 #77). Run as the desktop user, inside the session, in the VM:
#   bash soak.sh [cycles=300]      exit 0 only if every assert holds
# One cycle = open one Start-menu app (round robin over start-apps.sh), wait, close it with closeall.sh; every 50th cycle also locks
# and unlocks the screen. Afterwards: plasmashell and kwin_wayland PIDs unchanged, no crash outside tests/vm/known-crashes.txt (and the
# known ones within their cap), plasmashell open fds grew by <= 50 (the sync_file leak class), used RAM grew by <= 150 MB.
# Env: SOAK_OPEN_S (seconds an app stays open, 2), MOUNTAIN_COREDUMPCTL, MOUNTAIN_SOAK_LOCK / MOUNTAIN_SOAK_UNLOCK (lock commands).
# shortcut: 3000 cycles take ~7 h at ~8 s a cycle (closeall.sh alone sleeps 4 s), not the plan's 4 h; use SOAK_OPEN_S and fewer cycles to fit.
# crash lines are parsed like tests/vm/crashes.sh: the executable is the last column that starts with "/".
crash_exes() { # SINCE -> one executable per line, crashes since SINCE ("now" = every one listed, for the self-test)
  local cd=${MOUNTAIN_COREDUMPCTL:-coredumpctl} args=(list --no-legend --no-pager)
  [[ $1 != now ]] && args+=(--since "$1")
  "$cd" "${args[@]}" 2>/dev/null | awk '{p=""; for(i=6;i<=NF;i++) if(substr($i,1,1)=="/") p=$i; if(p!="") print p}'
}
check_crashes() { # SINCE KNOWNFILE -> FAIL lines; rc 1 on an unknown crash or a known one over its numeric cap
  local since=$1 kf=$2 bad=0 exes exe n cap
  command -v "${MOUNTAIN_COREDUMPCTL:-coredumpctl}" >/dev/null 2>&1 || { echo "FAIL crashes: coredumpctl not available, cannot prove there were none"; return 1; }
  exes=$(crash_exes "$since")
  for exe in $(sort -u <<<"$exes"); do
    n=$(grep -cxF "$exe" <<<"$exes")
    cap=$(awk -v e="$exe" '$1==e{print $2}' "$kf" 2>/dev/null | head -1)
    if [[ -z $cap ]]; then echo "FAIL crashes: $exe crashed $n time(s) and is not in known-crashes.txt"; bad=1
    elif [[ $cap =~ ^[0-9]+$ ]] && (( n > cap )); then echo "FAIL crashes: known $exe crashed $n time(s), cap is $cap"; bad=1
    else echo "known crash counted: $exe x$n (cap $cap)"; fi
  done
  return $bad
}
check_same_pids() { [[ -n $1 && $1 == "$2" ]] && return 0; echo "FAIL session pids changed: before '$1' after '$2' (plasmashell,kwin_wayland restarted)"; return 1; }
check_growth() { # NAME BEFORE AFTER MAX
  [[ $2 =~ ^[0-9]+$ && $3 =~ ^[0-9]+$ ]] || { echo "FAIL $1: unreadable value (before '$2', after '$3')"; return 1; }
  (( $3 - $2 <= $4 )) && { echo "ok $1: $2 -> $3 (limit +$4)"; return 0; }
  echo "FAIL $1 grew $2 -> $3 (limit +$4)"; return 1
}
[[ ${SOAK_SOURCE_ONLY:-} == 1 ]] && return 0 2>/dev/null
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd); cycles=${1:-300}; open_s=${SOAK_OPEN_S:-2}; kf=${MOUNTAIN_KNOWN_CRASHES:-$here/known-crashes.txt}
[[ $cycles =~ ^[1-9][0-9]*$ ]] || { echo "usage: soak.sh [cycles]"; exit 2; }
uid=$(id -u)
pids() { echo "$(pgrep -u "$uid" -x plasmashell | head -1),$(pgrep -u "$uid" -x kwin_wayland | head -1)"; }
fds() { local p; p=$(pgrep -u "$uid" -x plasmashell | head -1); [[ -n $p ]] && ls "/proc/$p/fd" 2>/dev/null | wc -l; }
ram() { free -m | awk '/^Mem:/{print $3}'; }
mapfile -t apps < <(bash "$here/start-apps.sh")
(( ${#apps[@]} > 0 )) || { echo "FAIL no apps listed by start-apps.sh"; exit 1; }
since=$(date '+%Y-%m-%d %H:%M:%S'); p0=$(pids); f0=$(fds); r0=$(ram); t0=$(date +%s)
echo "soak: $cycles cycles over ${#apps[@]} apps, start pids=$p0 fds=$f0 ram=${r0}MB"
lockfail=0
for ((i=1; i<=cycles; i++)); do
  gio launch "${apps[$(( (i-1) % ${#apps[@]} ))]}" >/dev/null 2>&1; sleep "$open_s"
  bash "$here/closeall.sh" >/dev/null 2>&1
  if (( i % 50 == 0 )); then
    ${MOUNTAIN_SOAK_LOCK:-loginctl lock-session} >/dev/null 2>&1; sleep 3
    ${MOUNTAIN_SOAK_UNLOCK:-loginctl unlock-session} >/dev/null 2>&1 || lockfail=1; sleep 2
    echo "cycle $i/$cycles ($(( $(date +%s) - t0 )) s) pids=$(pids)"
  fi
done
sleep 5; bad=0
check_same_pids "$p0" "$(pids)" || bad=1
check_crashes "$since" "$kf" || bad=1
check_growth "plasmashell open fds" "$f0" "$(fds)" 50 || bad=1
check_growth "used RAM MB" "$r0" "$(ram)" 150 || bad=1
(( lockfail )) && { echo "FAIL screen unlock command failed at least once"; bad=1; }
(( bad )) && { echo "soak: FAILED after $(( $(date +%s) - t0 )) s"; exit 1; }
echo "soak: ok, $cycles cycles in $(( $(date +%s) - t0 )) s"
