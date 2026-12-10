#!/usr/bin/env bash
# Phase 6: what does KWin's blur cost on THIS machine (run it on the owner's iGPU PC, inside the installed Mountain; read-only
# measurement: it only toggles KWin's blur effect and puts it back). Needs you for 2 x 15 s: drag any window in circles when asked.
# Output: KWin CPU % and GPU busy % with blur ON and OFF. Verdict: INFO (the numbers decide the blur budget in docs/DESIGN.md).
set -u
pid=$(pgrep -x kwin_wayland | head -1); [[ -n $pid ]] || { echo "kwin_wayland is not running (run this in a Plasma Wayland session)"; exit 2; }
tick=$(getconf CLK_TCK)
was=$(kreadconfig6 --file kwinrc --group Plugins --key blurEnabled 2>/dev/null); was=${was:-true}
reconf() { busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure >/dev/null 2>&1; sleep 2; }
gpu() { # busy % when the driver exposes it (AMD: gpu_busy_percent); Intel: needs intel_gpu_top (root), reported n/a
  local f; for f in /sys/class/drm/card*/device/gpu_busy_percent; do [[ -r $f ]] && { cat "$f"; return; }; done; echo n/a
}
sample() { # label: 15 s of KWin CPU and mean GPU busy
  local a b g=0 n=0 v i
  echo ">>> $1: drag a window in circles for 15 seconds, starting now"
  a=$(awk '{print $14+$15}' /proc/$pid/stat)
  for _ in $(seq 15); do sleep 1; v=$(gpu); [[ $v =~ ^[0-9]+$ ]] && { g=$((g + v)); n=$((n + 1)); }; done
  b=$(awk '{print $14+$15}' /proc/$pid/stat)
  printf 'RESULT %s: kwin_wayland CPU %.1f%%, GPU busy %s\n' "$1" "$(awk -v a="$a" -v b="$b" -v t="$tick" 'BEGIN{print (b-a)/t/15*100}')" "$([[ $n -gt 0 ]] && echo "$((g / n))%" || echo n/a)"
}
restore() { kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled "$was"; reconf; }
trap restore EXIT
kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true; reconf;  sample "blur ON"
kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled false; reconf; sample "blur OFF"
echo "Compare the two RESULT lines. A large jump in CPU or GPU with blur ON on this iGPU means: keep the budget at 3 or lower it."
