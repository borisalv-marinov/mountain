#!/usr/bin/env bash
# Display and animation settings from evidence (plan Task 6). Run as the desktop user, inside the session, on the VM or the burner PC:
#   bash display-config.sh        prints PASS|FAIL|UNTESTED per row; exit 1 when any row is FAIL
# Rows: Wayland session, AllowTearing=false, atomic modesetting (KWin supportInformation), and each lite-mode profile
# (mountain-lite-mode --force on|snappy|off) plus the glass toggle switch their settings WITHOUT restarting kwin_wayland (PID check).
# The user's own values and lite-mode mark are saved first and put back at the end, so running it on a real account changes nothing.
# Env (tests): MOUNTAIN_LITE (script), MOUNTAIN_PERSONALIZE (script), MOUNTAIN_SESSION_TYPE (skip loginctl), MOUNTAIN_KWIN_INFO (file instead of D-Bus).
rc=0
row() { echo "$1 $2"; [[ $1 == FAIL ]] && rc=1; return 0; }
LITE=${MOUNTAIN_LITE:-/usr/libexec/mountain-lite-mode}; PERS=${MOUNTAIN_PERSONALIZE:-/usr/libexec/mountain-personalize}
kr() { kreadconfig6 --file "$1" --group "$2" --key "$3" --default "$4"; }
pid() { pgrep -u "$(id -u)" -x kwin_wayland | head -1; }

st=${MOUNTAIN_SESSION_TYPE:-$(loginctl show-session "$(loginctl show-user "$(id -un)" -p Display --value 2>/dev/null)" -p Type --value 2>/dev/null)}
[[ $st == wayland ]] && row PASS "session is Wayland ($st)" || row FAIL "session is Wayland (got '${st:-none}')"
t=$(kr kwinrc Compositing AllowTearing unset)
[[ $t == false ]] && row PASS "AllowTearing is false" || row FAIL "AllowTearing is false (got '$t')"
if [[ -n ${MOUNTAIN_KWIN_INFO:-} ]]; then info=$(cat "$MOUNTAIN_KWIN_INFO")
else info=$(dbus-send --session --print-reply --dest=org.kde.KWin /KWin org.kde.KWin.supportInformation 2>/dev/null); fi
if grep -q 'Atomic Mode Setting on GPU 0: true' <<<"$info"; then row PASS "KWin uses atomic modesetting"
elif grep -q 'Atomic Mode Setting' <<<"$info"; then row FAIL "KWin uses atomic modesetting ($(grep -m1 'Atomic Mode Setting' <<<"$info" | tr -s ' '))"
else row UNTESTED "KWin uses atomic modesetting (supportInformation has no such line here)"; fi

p0=$(pid); [[ -n $p0 ]] || { row FAIL "kwin_wayland is running"; exit 1; }
# save the user's values: "__unset__" = the key is not in the user's file (the shipped default applies)
sv() { kreadconfig6 --file "$1" --group "$2" --key "$3" --default __unset__; }
b0=$(sv kwinrc Plugins blurEnabled); c0=$(sv kwinrc Plugins contrastEnabled); a0=$(sv kdeglobals KDE AnimationDurationFactor)
mark=${XDG_STATE_HOME:-$HOME/.local/state}/mountain/lite-mode; had=0; m0=; [[ -e $mark ]] && { had=1; m0=$(cat "$mark"); }
prof() { # NAME blur contrast animations
  "$LITE" --force "$1" >/dev/null 2>&1 || { row FAIL "profile $1: mountain-lite-mode --force $1 failed"; return; }
  sleep 2
  local b c a; b=$(kr kwinrc Plugins blurEnabled true); c=$(kr kwinrc Plugins contrastEnabled true); a=$(kr kdeglobals KDE AnimationDurationFactor 0.75)
  if [[ $b == "$2" && $c == "$3" && $a == "$4" ]]; then row PASS "profile $1: blur=$b contrast=$c animations=$a"
  else row FAIL "profile $1: blur=$b contrast=$c animations=$a (want $2 $3 $4)"; fi
  [[ $(pid) == "$p0" ]] && row PASS "profile $1: kwin_wayland not restarted (pid $p0)" || row FAIL "profile $1: kwin_wayland restarted (pid $p0 -> $(pid))"
}
prof on false false 0; prof snappy false false 0.75; prof off true true 0.75
for v in off on; do
  "$PERS" glass $v >/dev/null 2>&1; sleep 2
  [[ $(pid) == "$p0" ]] && row PASS "glass $v: kwin_wayland not restarted" || row FAIL "glass $v: kwin_wayland restarted (pid $p0 -> $(pid))"
done
# put the user's values back
rs() { if [[ $4 == __unset__ ]]; then kwriteconfig6 --file "$1" --group "$2" --key "$3" --delete; else kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; fi; }
rs kwinrc Plugins blurEnabled "$b0"; rs kwinrc Plugins contrastEnabled "$c0"; rs kdeglobals KDE AnimationDurationFactor "$a0"
if (( had )); then printf '%s' "$m0" > "$mark"; else rm -f "$mark"; fi # an empty mark (made by the automatic run) stays empty
dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true
row UNTESTED "Adaptive Sync (VRR) is Automatic: needs a real monitor, and its config key (kwinoutputconfig.json vrrPolicy) is not verified; see the burner checklist"
row UNTESTED "blur and animations cost on the real GPU: measured on the burner PC (docs/BURNER-DAY.md), not in the VM"
exit $rc
