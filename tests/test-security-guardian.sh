#!/usr/bin/env bash
# mountain-security and mountain-protect go through Guardian when it is up, and fall back to the old per-user folder when it is
# not (MOUNTAIN_GUARDIAN=0 is the rollback). A fake mountain-guardian-ctl records every call.
export MOUNTAIN_NOTIFY_PLAIN=1
set -u
L=$(cd "$(dirname "$0")/../files/system/usr/libexec" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; failn=0
ok() { if eval "$1"; then echo "ok: $2"; pass=$((pass + 1)); else echo "FAIL: $2"; failn=$((failn + 1)); fi; }
mkdir -p "$T/bin" "$T/db" "$T/home/scan" "$T/data"; : > "$T/db/main.cvd"
ID=$(printf 'a%.0s' $(seq 64))
cat > "$T/bin/clamscan" <<'C'
#!/usr/bin/env bash
r=0; for a; do [[ $a == -* ]] && continue; while IFS= read -r f; do grep -q EVIL "$f" && { echo "$f: Evil FOUND"; r=1; }; done < <(find "$a" -type f); done; exit $r
C
cat > "$T/ctl" <<C
#!/usr/bin/env bash
echo "\$*" >> "$T/calls"
if [[ -e "$T/fail" ]]; then echo '{"ok": false, "error": "not authorized"}'; exit 1; fi
case \$1 in
  list) echo '{"ok": true, "items": [{"id": "$ID", "path": "/home/u/Downloads/bad.com", "uid": 1}]}' ;;
  restore) echo '{"ok": true, "restored": "/home/u/Downloads/bad.com"}' ;;
  allowed) echo '{"ok": true, "allowed": '\$([[ \$2 == $ID ]] && echo true || echo false)'}' ;;
  *) echo '{"ok": true}' ;;
esac
C
printf '#!/bin/sh\nshift 2; exec "$@"\n' > "$T/bin/nice"; printf '#!/bin/sh\nshift; exec "$@"\n' > "$T/bin/ionice"
for c in systemd-run nm-online xdg-user-dir notify-send; do printf '#!/bin/sh\nexit 1\n' > "$T/bin/$c"; done
chmod +x "$T/bin"/* "$T/ctl"
echo EVIL > "$T/home/scan/bad.com"; echo fine > "$T/home/scan/ok.txt"
python3 -c 'import socket,sys; s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1])' "$T/sock" 2>/dev/null || : > "$T/sock-skip"
E=(HOME="$T/home" XDG_DATA_HOME="$T/data" MOUNTAIN_CLAMAV_DB="$T/db" PATH="$T/bin:$PATH" MOUNTAIN_GUARDIAN_CTL="$T/ctl" MOUNTAIN_GUARDIAN_SOCK="$T/sock")
if [[ -S $T/sock ]]; then
  env "${E[@]}" bash "$L/mountain-security" scan --no-update "$T/home/scan" >/dev/null 2>&1
  ok 'grep -q "^quarantine '"$T"'/home/scan/bad.com ClamAV Evil$" "$T/calls"' "a FOUND file is handed to Guardian with the signature name"
  ok '[[ -e $T/home/scan/bad.com && ! -e $T/data/mountain/quarantine/bad.com ]]' "nothing is moved into the old user folder (the fake Guardian keeps the file)"
  ok '! grep -q "ok.txt" "$T/calls"' "a clean file is not sent to Guardian"
  ok '[[ $(env "${E[@]}" bash "$L/mountain-security" quarantine-list) == "bad.com~$ID" ]]' "the quarantine list comes from Guardian as name~id"
  ok 'env "${E[@]}" bash "$L/mountain-security" status | grep -qx "av_q=bad.com~$ID"' "status shows the Guardian items"
mkdir -p "$T/data/mountain/quarantine"; : > "$T/data/mountain/quarantine/old.com"
ok '[[ $(env "${E[@]}" bash "$L/mountain-security" quarantine-list | sort | paste -sd" ") == "bad.com~$ID old.com" ]]' "a file quarantined before Guardian is still listed"
rm -f "$T/data/mountain/quarantine/old.com"
  ok '[[ $(env "${E[@]}" bash "$L/mountain-security" quarantine-restore "bad.com~$ID") == restored=* ]] && grep -q "^restore $ID$" "$T/calls"' "restore asks Guardian by id"
  env "${E[@]}" bash "$L/mountain-security" quarantine-delete "bad.com~$ID"
  ok 'grep -q "^delete $ID$" "$T/calls"' "delete asks Guardian by id"
  env "${E[@]}" bash "$L/mountain-security" quarantine-restore "bad.com~zz" >/dev/null 2>"$T/err"; rc=$?
  ok '[[ $rc == 2 ]] && grep -q "not in quarantine" "$T/err"' "a bad id is refused before Guardian is asked (exit 2)"
  touch "$T/fail"
  ok '! env "${E[@]}" bash "$L/mountain-security" quarantine-list >/dev/null 2>&1' "a dead or refusing Guardian is an error, not an empty quarantine"
  env "${E[@]}" bash "$L/mountain-security" quarantine-restore "bad.com~$ID" >/dev/null 2>"$T/err"; rc=$?
  ok '[[ $rc == 1 ]] && grep -q "not authorized" "$T/err"' "a refused restore says why"
  rm -f "$T/fail"
  echo EVIL > "$T/home/scan/tab	name.com"
  : > "$T/calls"; env "${E[@]}" bash "$L/mountain-security" scan --no-update "$T/home/scan" >/dev/null 2>&1
  ok 'grep -qF "tab	name.com" "$T/calls"' "a file name with a tab is still handed to Guardian"
  : > "$T/calls"; env "${E[@]}" MOUNTAIN_GUARDIAN=0 bash "$L/mountain-security" scan --no-update "$T/home/scan" >/dev/null 2>&1
  ok '[[ ! -e $T/home/scan/bad.com && -e $T/data/mountain/quarantine/bad.com && ! -s $T/calls ]]' "rollback: MOUNTAIN_GUARDIAN=0 uses the old quarantine and never calls Guardian"
else
  echo "skip: no AF_UNIX sockets on this machine (the Linux CI runs this)"
fi
echo "$pass passed, $failn failed"; [[ $failn == 0 ]]
