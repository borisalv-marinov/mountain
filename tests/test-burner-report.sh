#!/usr/bin/env bash
# Tests mountain-burner-report with fake commands (no GPU, no KDE, no network needed).
cd "$(dirname "$0")/.." || exit 1
S=$PWD/files/system/usr/libexec/mountain-burner-report
bad=0; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; mkdir -p "$T/bin" "$T/h" "$T/proc/4242" "$T/drm/card0/device"
eq() { [[ $2 == "$3" ]] && echo "PASS $1" || { echo "FAIL $1: got '$2' want '$3'"; bad=1; }; }
has() { grep -qE -- "$2" <<<"$3" && echo "PASS $1" || { echo "FAIL $1 (no match for $2)"; bad=1; }; }
fake() { printf '#!/bin/sh\n%s\n' "$2" > "$T/bin/$1"; chmod +x "$T/bin/$1"; }
fake lspci 'printf "00:01.0 VGA compatible controller: AMD Polaris 10 [Radeon RX 570]\n\tKernel driver in use: amdgpu\n\tKernel modules: amdgpu\n"'
fake vainfo 'echo "VAProfileH264Main : VAEntrypointVLD"; echo "VAProfileHEVCMain : VAEntrypointVLD"; echo "VAProfileVP9Profile0 : VAEntrypointEncSlice"'
fake vulkaninfo 'echo "deviceName = AMD Radeon RX 570 Series (RADV POLARIS10)"'
fake powerprofilesctl 'echo balanced'
fake kscreen-doctor 'echo "Output: 1 DP-1 enabled vrrpolicy:Automatic"'
fake journalctl 'echo "Dec 16 kernel: something failed"'
fake coredumpctl 'echo "Tue 2026-12-16 10:00:00 UTC 1234 1000 1000 SIGSEGV present /usr/bin/foo"'
fake systemd-analyze 'echo "Startup finished in 1.0s (kernel) + 2.0s (initrd) + 13.0s (userspace) = 16.0s"'
fake free 'printf "              total used\nMem: 8000 1500\nSwap: 4000 100\n"'
fake dbus-send 'echo "dbus $*" >> "$LOG"; case "$*" in *invokeShortcut*) exit "${OVERVIEW_RC:-0}";; esac'
fake pgrep 'echo 4242'
fake kcalc 'sleep 5'
echo "1 2 3 4 5 6 7 8 9 10 11 12 13 100 50 0 0" > "$T/proc/4242/stat"; echo "cpu  100 0 100 800 0 0 0" > "$T/proc/stat"; echo 37 > "$T/drm/card0/device/gpu_busy_percent"
run() { PATH="$T/bin:/usr/bin:/bin" HOME=$T/h XDG_STATE_HOME=$T/state LOG=$T/log MOUNTAIN_PROC=$T/proc MOUNTAIN_DRM="$T/drm/card*/device" MOUNTAIN_PROBE_APP=kcalc bash "$S" "$@"; }

o=$(run --out "$T/r.txt"); eq "report: exit 0" "$?" 0
has "report: prints where it saved" "^saved: $T/r.txt$" "$o"
r=$(cat "$T/r.txt")
for s in SESSION KWIN GPU DECODE POWER CRASHES JOURNAL_ERRORS PERF; do has "section $s" "^== $s ==$" "$r"; done
has "amdgpu in use is OK" "driver_in_use=amdgpu OK" "$r"
has "RADV is seen" "vulkan_driver=RADV OK" "$r"
has "decode: H264 yes, HEVC yes, VP9 no (encode only), AV1 no" "decode_H264=yes" "$r"; has "decode HEVC" "decode_HEVC=yes" "$r"; has "decode VP9 needs VLD" "decode_VP9=no" "$r"; has "decode AV1" "decode_AV1=no" "$r"
has "GPU busy read from sysfs" "gpu_busy_percent_now= 37" "$r"
has "perf: BOOT_S parsed" "^BOOT_S=16$" "$r"; has "perf: IDLE_RAM_MB" "^IDLE_RAM_MB=1500$" "$r"
has "crash list shown" "SIGSEGV" "$r"; has "journal errors shown" "something failed" "$r"
has "power profile shown" "^balanced$" "$r"
# the PERF names stay the same as tests/perf/baseline.sh
for k in BOOT_S IDLE_RAM_MB SERVICES_ACTIVE PLASMASHELL_RSS_MB KWIN_CPU_PCT; do grep -q "\"$k=" tests/perf/baseline.sh && grep -q "^echo \"$k=" "$S" && echo "PASS perf key $k is in both" || { echo "FAIL perf key $k differs from baseline.sh"; bad=1; }; done
# wrong driver is called out
fake lspci 'printf "00:01.0 VGA compatible controller: AMD Polaris\n\tKernel driver in use: radeon\n"'; run --out "$T/r2.txt" >/dev/null; has "radeon driver is flagged" "NOT amdgpu" "$(cat "$T/r2.txt")"
# a bare system: nothing installed, still exit 0 and every section is there
mkdir -p "$T/empty"; o=$(PATH="$T/empty:/usr/bin:/bin" HOME=$T/h MOUNTAIN_PROC=$T/none MOUNTAIN_DRM="$T/none/*" bash "$S" --out "$T/r3.txt" 2>&1); eq "bare system: exit 0" "$?" 0
r=$(cat "$T/r3.txt"); for s in SESSION KWIN GPU DECODE POWER CRASHES JOURNAL_ERRORS PERF; do has "bare: section $s" "^== $s ==$" "$r"; done
has "bare: missing tools are named" "not installed: (vainfo|lspci)" "$r"
# default place is ~/Desktop
rm -rf "$T/h/Desktop"; o=$(run); ls "$T/h/Desktop"/mountain-burner-report-*.txt >/dev/null 2>&1; eq "default: file on the Desktop" "$?" 0
# no network tools in the script
grep -qE '\b(curl|wget|nc|ssh|scp|ftp)\b' "$S"; eq "the script uses no network tool" "$?" 1
# usage errors write nothing
run --bogus >/dev/null 2>&1; eq "bad option: exit 2" "$?" 2
run --profiles --out "$T/r4.txt" >/dev/null 2>&1; eq "--profiles without the probe: exit 2" "$?" 2
run --animation-probe --seconds 0 --out "$T/r4.txt" >/dev/null 2>&1; eq "--seconds 0: exit 2" "$?" 2
# animation probe: numbers, overview toggles, windows
: > "$T/log"; run --animation-probe --seconds 4 --out "$T/p.txt" >/dev/null; p=$(cat "$T/p.txt")
has "probe: PROBE line with numbers" "^PROBE profile=current seconds=4 overview_toggles=[1-9][0-9]* windows=[0-9]+ gpu_busy_avg=37.0 gpu_busy_max=37 kwin_cpu_avg=[0-9.]+ kwin_cpu_max=[0-9.]+ total_cpu_avg=[0-9.]+ total_cpu_max=[0-9.]+$" "$p"
has "probe: Overview is invoked through kglobalaccel" "invokeShortcut string:Overview" "$(cat "$T/log")"
# an app that dies on start (no Qt platform plugin, as in the VM without WAYLAND_DISPLAY) must not be counted as a window
fake kcalc 'exit 134'; run --animation-probe --seconds 3 --out "$T/p6.txt" >/dev/null; has "probe: an app that dies at once is windows=0, not counted" " windows=0 " "$(cat "$T/p6.txt")"; fake kcalc 'sleep 5'
# an app that leaves a helper behind (kcalc starts dbus/kded helpers) must not keep the caller's pipe open: the VM run hung for an hour on this
fake kcalc 'sleep 31 & sleep 5'; t0=$SECONDS; out=$(run --animation-probe --seconds 3 --out "$T/p7.txt" 2>&1); el=$((SECONDS-t0)); pkill -f 'sleep 31' 2>/dev/null
[[ $el -lt 20 ]]; eq "probe: a helper left behind by the app does not keep the caller waiting (took ${el}s)" "$?" 0; fake kcalc 'sleep 5'
OVERVIEW_RC=1 run --animation-probe --seconds 3 --out "$T/p2.txt" >/dev/null; has "probe: a failing Overview call is reported as toggles=0, not hidden" "overview_toggles=0 " "$(cat "$T/p2.txt")"
# the CPU maths on moving counters: total busy 50 %, kwin 30 ticks a second of 100 = about 30 %
( t=0; i=0; k=0; while :; do t=$((t+100)); i=$((i+50)); k=$((k+3)); echo "cpu  $((t-i)) 0 0 $i 0 0 0" > "$T/proc/stat"; echo "1 2 3 4 5 6 7 8 9 10 11 12 13 $k 0 0 0" > "$T/proc/4242/stat"; sleep 0.1; done ) & mover=$!
run --animation-probe --seconds 4 --out "$T/p5.txt" >/dev/null; kill $mover 2>/dev/null; wait $mover 2>/dev/null
tc=$(sed -n 's/.*total_cpu_avg=\([0-9.]*\).*/\1/p' "$T/p5.txt"); kc=$(sed -n 's/.*kwin_cpu_avg=\([0-9.]*\).*/\1/p' "$T/p5.txt")
awk -v v="$tc" 'BEGIN{exit !(v>=40 && v<=60)}'; eq "probe: total CPU about 50 % (got ${tc:-none})" "$?" 0
awk -v v="$kc" 'BEGIN{exit !(v>=20 && v<=40)}'; eq "probe: kwin CPU about 30 % (got ${kc:-none})" "$?" 0
echo "cpu  100 0 100 800 0 0 0" > "$T/proc/stat"; echo "1 2 3 4 5 6 7 8 9 10 11 12 13 100 50 0 0" > "$T/proc/4242/stat"
# profile sweep: the three profiles in order, then the user's own settings are back
printf '#!/bin/sh\necho "lite $*" >> "$LOG"\n' > "$T/bin/mountain-lite-mode"; chmod +x "$T/bin/mountain-lite-mode"
fake kreadconfig6 'echo __unset__'; fake kwriteconfig6 'echo "kw $*" >> "$LOG"'
: > "$T/log"; run --animation-probe --profiles --seconds 2 --out "$T/p3.txt" >/dev/null; p=$(cat "$T/p3.txt"); l=$(cat "$T/log")
has "sweep: three PROBE lines in order" "profile=on .*\nPROBE" "$(tr '\n' '|' <<<"$p" | sed 's/|/\\n/g')"
eq "sweep: on, snappy, off, each once" "$(grep '^lite' <<<"$l" | tr '\n' ' ')" "lite --force on lite --force snappy lite --force off "
eq "sweep: the user's keys were unset, so they are deleted again" "$(grep -c -- '--delete' <<<"$l")" 3
has "sweep: says the settings are back" "were put back" "$p"
(( bad )) && { echo "burner report test: FAILED"; exit 1; }; echo "burner report test: ok"
