#!/usr/bin/env bash
# Game Mode: full power while a game runs, the user's power mode back after; off means hands off.
S=$(dirname "$0")/../files/system/usr/libexec/mountain-gamemode
T=$(mktemp -d); rc=0
ok() { if eval "$1"; then echo "ok: $2"; else echo "FAIL: $2"; rc=1; fi; }
# a fake powerprofilesctl that keeps the mode in a file
printf '#!/bin/sh\n[ "$1" = get ] && cat %s/mode || echo "$2" > %s/mode\n' "$T" "$T" > "$T/ppc"; chmod +x "$T/ppc"; echo power-saver > "$T/mode"
run() { XDG_CONFIG_HOME=$T/cfg XDG_RUNTIME_DIR=$T MOUNTAIN_PPC=$T/ppc MOUNTAIN_GAMEMODE_ONCE=1 bash "$S" "$@"; }
ok '[[ $(run status | head -1) == gamemode=on ]]' "on by default"
run watch; ok '[[ $(cat "$T/mode") == power-saver ]]' "no game: power mode untouched"
printf '#!/bin/sh\nsleep 30\n' > "$T/wineserver"; chmod +x "$T/wineserver"; "$T/wineserver" & g=$!; sleep 0.3 # a script keeps its own name as the process name
run watch; ok '[[ $(cat "$T/mode") == performance ]]' "game running: full power"
run watch; ok '[[ $(cat "$T/mountain-gamemode.saved") == power-saver ]]' "remembers the mode from before the game"
kill $g; wait $g 2>/dev/null
run watch; ok '[[ $(cat "$T/mode") == power-saver && ! -e $T/mountain-gamemode.saved ]]' "game over: the user's mode is back"
run off >/dev/null; "$T/wineserver" & g=$!; sleep 0.3
run watch; ok '[[ $(cat "$T/mode") == power-saver ]]' "Game Mode off: no change while playing"
run on >/dev/null; run watch; ok '[[ $(cat "$T/mode") == performance ]]' "back on: full power"
run off >/dev/null; ok '[[ $(cat "$T/mode") == power-saver ]]' "turning off mid-game gives the mode back"
kill $g; wait $g 2>/dev/null
# Task 7: the flag file other timers read. Created (and touched every round) while a game runs and Game Mode is on, gone when it ends or after a restart
run on >/dev/null # the rows above left Game Mode off
F=$T/mountain-playing; rm -f "$F"; echo power-saver > "$T/mode"; rm -f "$T/mountain-gamemode.saved"
"$T/wineserver" & g=$!; sleep 0.3
run watch; ok '[[ -e $F ]]' "game running: the playing flag exists"
run off >/dev/null; ok '[[ ! -e $F ]]' "Game Mode turned off: the flag is gone"
run on >/dev/null; run watch; kill $g; wait $g 2>/dev/null
run watch; ok '[[ ! -e $F && $(cat "$T/mode") == power-saver ]]' "game over: flag removed and the user's mode is back (never left on performance)"
# watcher killed mid-game, then restarted (also after sleep/wake): saved mode and flag are cleaned up at start
echo performance > "$T/mode"; echo balanced > "$T/mountain-gamemode.saved"; touch "$F"
run watch; ok '[[ $(cat "$T/mode") == balanced && ! -e $F && ! -e $T/mountain-gamemode.saved ]]' "restart after a crash or wake: the user's mode is restored, flag removed"
# the three timers' units skip while the flag is fresh (< 1 min) and run when it is old or missing
U=$(dirname "$S")/../lib/systemd/system
for u in mountain-snapshot mountain-app-updates; do
  c=$(grep '^ExecCondition=.*mountain-playing' "$U/$u.service" | head -1 | sed "s/^ExecCondition=//; s|/run/user|$T/ru|; s/\\$\\$/\$/g")
  mkdir -p "$T/ru/1000"; rm -f "$T/ru/1000/mountain-playing"
  ok "[[ -n \$c ]] && TRIGGER_UNIT=$u.timer eval \"\$c\"" "$u: no game, the timer's run goes ahead"
  touch "$T/ru/1000/mountain-playing"
  ok "[[ -n \$c ]] && ! TRIGGER_UNIT=$u.timer eval \"\$c\"" "$u: game running, the timer's run is skipped"
  touch -d '5 minutes ago' "$T/ru/1000/mountain-playing"
  ok "[[ -n \$c ]] && TRIGGER_UNIT=$u.timer eval \"\$c\"" "$u: a stale flag (watcher died) does not block it for ever"
done
# the flag is user-writable: virus-definition updates must NOT depend on it (a program of the user could pause them for ever)
ok '! grep -q mountain-playing "$U/mountain-virus-definitions-auto.service"' "virus definition updates never wait for a game (the flag can be faked by any user program)"
touch "$T/ru/1000/mountain-playing"
c=$(grep '^ExecCondition=.*mountain-playing' "$U/mountain-snapshot.service" | sed "s/^ExecCondition=//; s|/run/user|$T/ru|; s/\\$\\$/\$/g")
ok '[[ -n $c ]] && TRIGGER_UNIT= eval "$c"' "Save a version now (not started by the timer) still works during a game"
rm -rf "$T"; exit $rc
