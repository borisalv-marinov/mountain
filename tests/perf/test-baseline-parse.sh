#!/usr/bin/env bash
# Self-test of tests/perf/baseline.sh parsing and threshold logic with canned tool output (no VM needed).
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
BASELINE_SOURCE_ONLY=1 source tests/perf/baseline.sh
bad=0
eq() { [[ $2 == "$3" ]] && echo "PASS $1" || { echo "FAIL $1: got '$2' want '$3'"; bad=1; }; }

eq "boot plain seconds" "$(parse_boot_s 'Startup finished in 2.510s (kernel) + 9.330s (userspace) = 11.840s')" 12
eq "boot with minutes" "$(parse_boot_s 'Startup finished in 3.1s (firmware) + 4.2s (loader) + 2.5s (kernel) + 4.4s (initrd) + 1min 2.5s (userspace) = 1min 16.7s')" 77
eq "boot with ms" "$(parse_boot_s 'Startup finished in 800ms (kernel) + 4.2s (userspace) = 5.0s')" 5
eq "boot unparsable" "$(parse_boot_s 'Bootup is not yet finished')" ""

FREE='               total        used        free      shared  buff/cache   available
Mem:            7954        1234        4000          50        2720        6400
Swap:           7953           0        7953'
eq "used MB" "$(parse_used_mb "$FREE")" 1234
eq "swap used MB" "$(parse_swap_used_mb "$FREE")" 0
eq "RSS KB to MB" "$(kb_to_mb 262144)" 256
eq "services count" "$(printf 'a.service loaded active\nb.service loaded active\n' | count_lines)" 2

T=$(mktemp); printf 'MAX_BOOT_S=60\nMAX_IDLE_RAM_MB=2000\n' > "$T"
check_limits "$T" BOOT_S=59 IDLE_RAM_MB=1999 >/dev/null; eq "within limits" "$?" 0
check_limits "$T" BOOT_S=61 IDLE_RAM_MB=100 >/dev/null; eq "boot over limit" "$?" 1
check_limits "$T" KWIN_CPU_PCT=99 >/dev/null; eq "no limit set: not checked" "$?" 0
check_limits "$T" BOOT_S= >/dev/null; eq "empty value: not checked" "$?" 0
printf 'MAX_IDLE_RAM_MB=2000\nWARN_BOOT_S=20\nWARN_KWIN_CPU_PCT=10\n' > "$T"
o=$(check_limits "$T" BOOT_S=99 KWIN_CPU_PCT=50 IDLE_RAM_MB=100); eq "warn-only limits never fail" "$?" 0
grep -q 'WARN BOOT_S=99' <<<"$o" && grep -q 'WARN KWIN_CPU_PCT=50' <<<"$o"; eq "warn-only limits are printed" "$?" 0
o=$(check_limits "$T" BOOT_S=5 KWIN_CPU_PCT=1); eq "warn-only within limit: quiet" "$(grep -c WARN <<<"$o")" 0
check_limits "$T" BOOT_S=99 IDLE_RAM_MB=2001 >/dev/null; eq "warn-only does not hide an enforced limit" "$?" 1
W=tests/perf/thresholds-workout.conf # the post-workout limits: the two measured samples pass, a leak fails, BOOT_S is not limited there
check_limits "$W" IDLE_RAM_MB=2107 PLASMASHELL_RSS_MB=971 BOOT_S=28 >/dev/null; eq "workout limits: the measured samples pass (boot time not limited)" "$?" 0
check_limits "$W" IDLE_RAM_MB=2500 PLASMASHELL_RSS_MB=971 >/dev/null; eq "workout limits: RAM leak fails" "$?" 1
check_limits "$W" IDLE_RAM_MB=2107 PLASMASHELL_RSS_MB=1200 >/dev/null; eq "workout limits: plasmashell growth fails" "$?" 1
rm -f "$T"
(( bad )) && { echo "baseline parse test: FAILED"; exit 1; }; echo "baseline parse test: ok"
