#!/usr/bin/env bash
# Performance baseline (plan Task 1). Prints KEY=value lines; exit 1 when a value is above its MAX_<KEY> in tests/perf/thresholds.conf.
#   baseline.sh          idle numbers: BOOT_S IDLE_RAM_MB SERVICES_ACTIVE KWIN_CPU_PCT PLASMASHELL_RSS_MB
#   baseline.sh --work   after tests/vm/start-apps.sh style apps are open: WORK_RAM_MB SWAP_USED_MB ZRAM (record only, no limit)
# Run it as the desktop user, in the session. Limits guard regressions (VM numbers are inflated: no GPU), not the 500 MB goal.
# shortcut: KWIN_CPU_PCT is ps's lifetime average (cputime/elapsed), not a live sample; upgrade to a /proc delta if it hides spikes.
parse_boot_s() { # "Startup finished in ... = 1min 16.7s" -> rounded seconds; empty when the boot is not finished
  local t; t=$(sed -n 's/.*= *//p' <<<"$1" | head -1); [[ -n $t ]] || return 0
  awk -v t="$t" 'BEGIN{ s=0; n=split(t,a," "); for(i=1;i<=n;i++){ v=a[i]+0
    if(a[i]~/ms$/) s+=v/1000; else if(a[i]~/min$/) s+=v*60; else if(a[i]~/h$/) s+=v*3600; else if(a[i]~/s$/) s+=v }
    printf "%d\n", s+0.5 }'
}
parse_used_mb() { awk '/^Mem:/{print $3}' <<<"$1"; }
parse_swap_used_mb() { awk '/^Swap:/{print $3}' <<<"$1"; }
kb_to_mb() { echo $(( ${1:-0} / 1024 )); }
count_lines() { grep -c . || true; }
check_limits() { # check_limits FILE KEY=value... -> prints one FAIL line per value above MAX_<KEY> (returns 1 if any) and one WARN line per value above WARN_<KEY> (never fails)
  local f=$1 bad=0 kv k v max warn; shift
  # shellcheck disable=SC1090
  for kv in "$@"; do k=${kv%%=*}; v=${kv#*=}
    [[ -n $v ]] || continue
    warn=$(sed -n "s/^WARN_$k=//p" "$f" 2>/dev/null | head -1) # WARN_<KEY>: printed when above, never red
    [[ -n $warn ]] && awk -v v="$v" -v m="$warn" 'BEGIN{exit !(v+0>m+0)}' && echo "WARN $k=$v is above the record-only limit $warn"
    max=$(sed -n "s/^MAX_$k=//p" "$f" 2>/dev/null | head -1)
    [[ -n $max ]] || continue
    awk -v v="$v" -v m="$max" 'BEGIN{exit !(v+0>m+0)}' && { echo "FAIL $k=$v is above the limit $max"; bad=1; }
  done
  return $bad
}
[[ ${BASELINE_SOURCE_ONLY:-} == 1 ]] && return 0 2>/dev/null
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd); lim=${MOUNTAIN_THRESHOLDS:-$here/thresholds.conf}
SA=${MOUNTAIN_SYSTEMD_ANALYZE:-systemd-analyze}; FREE=${MOUNTAIN_FREE:-free}; PS=${MOUNTAIN_PS:-ps}
SC=${MOUNTAIN_SYSTEMCTL:-systemctl}; SWAPON=${MOUNTAIN_SWAPON:-swapon}
rss() { kb_to_mb "$($PS -C "$1" -o rss= 2>/dev/null | sort -rn | head -1)"; }
cpu() { $PS -C "$1" -o %cpu= 2>/dev/null | head -1 | tr -d ' '; }
if [[ ${1:-} == --work ]]; then
  f=$($FREE -m 2>/dev/null); sw=$($SWAPON --show --noheadings 2>/dev/null)
  out=("WORK_RAM_MB=$(parse_used_mb "$f")" "SWAP_USED_MB=$(parse_swap_used_mb "$f")" "ZRAM=$(grep -c zram <<<"$sw" || true)")
else
  f=$($FREE -m 2>/dev/null)
  out=("BOOT_S=$(parse_boot_s "$($SA time 2>/dev/null)")" "IDLE_RAM_MB=$(parse_used_mb "$f")"
       "SERVICES_ACTIVE=$($SC list-units --state=active --no-legend --no-pager 2>/dev/null | count_lines)"
       "KWIN_CPU_PCT=$(cpu kwin_wayland)" "PLASMASHELL_RSS_MB=$(rss plasmashell)")
fi
printf '%s\n' "${out[@]}"
[[ -f $lim ]] || { echo "NOTE no $lim: recording only"; exit 0; }
check_limits "$lim" "${out[@]}"
