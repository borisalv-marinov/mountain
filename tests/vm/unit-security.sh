#!/usr/bin/env bash
# Run INSIDE the booted image (VM): exposure score of every Mountain system service. FAIL on UNSAFE or a score above MAX (default 7.5).
# Baseline first (before drop-ins) to see the improvement: MAX=10 bash unit-security.sh
max=${MAX:-7.5}; bad=0
for u in $(systemctl list-unit-files 'mountain-*.service' --no-legend | awk '{print $1}'); do
  s=$(systemd-analyze security "$u" --no-pager 2>/dev/null | tail -1 | grep -oE 'Overall exposure level for [^:]+: [0-9.]+ [A-Z]+' ) || s=
  [[ -n $s ]] || { echo "SKIP $u (no score)"; continue; }
  v=$(awk '{print $(NF-1)}' <<<"$s")
  echo "$u $v ${s##* }"
  awk -v v="$v" -v m="$max" 'BEGIN{exit !(v>m)}' && { echo "FAIL: $u exposure $v > $max"; bad=1; }
done
exit $bad
