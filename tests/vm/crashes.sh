#!/bin/bash
# Programs that crashed this boot, as "count path". Default: all but the known open ones; "known": only those.
# Known open: kioworker (register B1, KDE's own) and Edge's exit-time abort in its Flatpak sandbox helper
# (zypak frees an sd-event loop during exit(): "Assertion 's->floating' failed ... event_free()", vm-test 45504427559).
# Any other Edge crash still counts. A known one over its cap in known-crashes.txt (a dash = no cap yet) also counts.
mode=${1:-other}
coredumpctl list --no-legend --no-pager 2>/dev/null |
  awk '{p = ""; for (i = 6; i <= NF; i++) if (substr($i, 1, 1) == "/") p = $i; if (p != "") print $5, p}' |
  while read -r pid exe; do
    known=0
    [ "$exe" = /usr/libexec/kf6/kioworker ] && known=1
    [ "$exe" = /app/extra/msedge ] && journalctl -b --no-pager -o cat _PID="$pid" 2>/dev/null |
      grep -qF "Assertion 's->floating' failed at src/libsystemd/sd-event/sd-event.c" && known=1
    echo "$known $exe"
  done | sort | uniq -c |
  # a known crash over its numeric cap in known-crashes.txt (dash = not recorded) counts as unknown, so it fails the row
  awk -v mode="$mode" -v kf="${MOUNTAIN_KNOWN_CRASHES:-$(dirname "$0")/known-crashes.txt}" 'BEGIN { while ((getline l < kf) > 0) { split(l, a, " "); if (a[1] !~ /^#/ && a[2] ~ /^[0-9]+$/) cap[a[1]] = a[2] } }
    { n = $1; k = $2; e = $3; over = (e in cap) && n > cap[e]
      if (mode == "known" ? (k == 1 && !over) : (k == 0 || over)) print n, e }' | paste -sd' '
