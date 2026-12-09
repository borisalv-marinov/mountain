#!/usr/bin/env bash
# Phase 7 baseline, run INSIDE the booted image after sign-in and ~2 minutes of idle (VM or the real PC).
# Prints one line per measure with PASS/FAIL against thresholds you can override from the environment:
#   BOOT_MAX_S (default 45) | IDLE_RAM_MAX_MB (default 500, the owner's goal) | SERVICES_MAX (default 70)
# The defaults are assumptions, not measurements: the first run only records the baseline (set the env vars from it).
bad=0
BOOT_MAX_S=${BOOT_MAX_S:-45}; IDLE_RAM_MAX_MB=${IDLE_RAM_MAX_MB:-500}; SERVICES_MAX=${SERVICES_MAX:-70}
res() { # name value limit unit
  if awk -v v="$2" -v m="$3" 'BEGIN{exit !(v<=m)}'; then echo "PASS $1 = $2 $4 (limit $3)"; else echo "FAIL $1 = $2 $4 (limit $3)"; bad=1; fi
}
boot=$(systemd-analyze 2>/dev/null | grep -oE '= [0-9.]+s' | head -1 | tr -dc '0-9.')
[[ -n $boot ]] && res "boot to graphical (systemd-analyze)" "$boot" "$BOOT_MAX_S" s || echo "INFO systemd-analyze gave no total (still booting?)"
used=$(free -m | awk '/^Mem:/ {print $3}')
res "idle RAM used" "$used" "$IDLE_RAM_MAX_MB" MB
res "running system services" "$(systemctl list-units --type=service --state=running --no-legend | wc -l)" "$SERVICES_MAX" ""
echo "INFO top 8 by memory:"; ps -eo rss,comm --sort=-rss | head -9 | tail -8 | awk '{printf "INFO   %6.0f MB  %s\n", $1/1024, $2}'
echo "INFO slowest boot units:"; systemd-analyze blame --no-pager 2>/dev/null | head -5 | sed 's/^/INFO   /'
g=$(pgrep -f /usr/libexec/mountain-guardian$ | head -1); [[ -n $g ]] && echo "INFO guardian RSS: $(awk '/VmRSS/ {print $2/1024 " MB"}' /proc/$g/status)"
exit $bad
