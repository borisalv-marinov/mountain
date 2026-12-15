#!/usr/bin/env bash
# Self-test of the soak asserts (plan Task 2) with a fake coredumpctl: an unknown crash must FAIL, known ones within their cap PASS.
cd "$(dirname "$0")/../.." || exit 1
SOAK_SOURCE_ONLY=1 source tests/vm/soak.sh
bad=0
want() { # name expected_rc actual_rc
  [[ $2 == "$3" ]] && echo "PASS $1" || { echo "FAIL $1: rc $3, wanted $2"; bad=1; }; }
K=$(mktemp); printf '# exe cap (a dash = not recorded yet: counted, not enforced)\n/usr/libexec/kf6/kioworker 3\n/app/extra/msedge -\n' > "$K"
fake() { F=$(mktemp); cat > "$F" <<'X'
#!/usr/bin/env bash
cat "$FAKE_CD_OUT"
X
  chmod +x "$F"; echo "$F"; }
CD=$(fake); export FAKE_CD_OUT; FAKE_CD_OUT=$(mktemp)
line() { echo "Tue 2026-12-15 10:00:00 UTC $1 1000 1000 SIGSEGV present $2 -"; } # TIME(3 cols) PID UID GID SIG COREFILE EXE SIZE
{ line 100 /usr/bin/foo; } > "$FAKE_CD_OUT"
MOUNTAIN_COREDUMPCTL=$CD check_crashes now "$K" >/dev/null; want "unknown crash fails" 1 $?
{ line 101 /usr/libexec/kf6/kioworker; line 102 /usr/libexec/kf6/kioworker; line 103 /app/extra/msedge; } > "$FAKE_CD_OUT"
MOUNTAIN_COREDUMPCTL=$CD check_crashes now "$K" >/dev/null; want "known crashes within cap pass" 0 $?
{ for i in 1 2 3 4; do line 20$i /usr/libexec/kf6/kioworker; done; } > "$FAKE_CD_OUT"
MOUNTAIN_COREDUMPCTL=$CD check_crashes now "$K" >/dev/null; want "known crash over its cap fails" 1 $?
: > "$FAKE_CD_OUT"
MOUNTAIN_COREDUMPCTL=$CD check_crashes now "$K" >/dev/null; want "no crash passes" 0 $?
MOUNTAIN_COREDUMPCTL=/nonexistent/coredumpctl check_crashes now "$K" >/dev/null; want "missing coredumpctl fails (cannot prove no crash)" 1 $?
check_same_pids 12,34 12,34 >/dev/null; want "same pids pass" 0 $?
check_same_pids 12,34 12,35 >/dev/null; want "restarted kwin fails" 1 $?
check_same_pids 12,34 ,34 >/dev/null; want "vanished plasmashell fails" 1 $?
check_growth fds 100 150 50 >/dev/null; want "growth at the limit passes" 0 $?
check_growth fds 100 151 50 >/dev/null; want "growth over the limit fails" 1 $?
check_growth ram 100 "" 150 >/dev/null; want "unreadable value fails" 1 $?
# crashes.sh (the suite's own crash row): unknown fails, known passes, known over a numeric cap fails; no cap file = old behaviour
{ line 301 /usr/libexec/kf6/kioworker; line 302 /usr/libexec/kf6/kioworker; } > "$FAKE_CD_OUT"
PATH=$(dirname "$CD"):$PATH; cp "$CD" "$(dirname "$CD")/coredumpctl"
[[ -z $(MOUNTAIN_KNOWN_CRASHES=/nonexistent bash tests/vm/crashes.sh) ]]; want "crashes.sh: known kioworker not listed as new" 0 $?
printf '/usr/libexec/kf6/kioworker 1\n' > "$K"
[[ -n $(MOUNTAIN_KNOWN_CRASHES=$K bash tests/vm/crashes.sh) ]]; want "crashes.sh: kioworker over cap is listed" 0 $?
line 303 /usr/bin/foo >> "$FAKE_CD_OUT"
[[ $(MOUNTAIN_KNOWN_CRASHES=/nonexistent bash tests/vm/crashes.sh) == "1 /usr/bin/foo" ]]; want "crashes.sh: unknown program listed" 0 $?
rm -f "$(dirname "$CD")/coredumpctl"
rm -f "$K" "$CD" "$FAKE_CD_OUT"
(( bad )) && { echo "soak assert test: FAILED"; exit 1; }; echo "soak assert test: ok"
