#!/usr/bin/env bash
# Games vs Mountain's protection layers (plan Task 4). Static checks on the repo tree: run anywhere, no VM, prints PASS|FAIL|UNTESTED per row.
# Paths that count as "from Downloads" (found by reading mountain-protect): only the user's DOWNLOAD folder (xdg-user-dir) and drives
# under /run/media. Game libraries are elsewhere: Steam ~/.local/share/Steam (and */steamapps/* on any drive), Heroic ~/Games/Heroic,
# Lutris ~/Games. Active Protection never watches them: its recursive watchers cover Downloads, Desktop, Documents, ~/.local/bin,
# ~/.local/share/applications and the sign-in folders; home and /tmp are watched one level only (reviewed by an Opus pass, 2026-12-15).
# The v7.7 download gate (branch v77-gate) is NOT in this tree, so its rows are UNTESTED, never PASS.
cd "$(dirname "$0")/../.." || exit 1
P=files/system/usr/libexec/mountain-protect; rc=0
row() { echo "$1 $2"; [[ $1 == FAIL ]] && rc=1; }
chk() { if eval "$2"; then row PASS "$1"; else row FAIL "$1"; fi; }
watch=$(sed -n '/^daemon() {/,/^}/p' "$P" | grep -E 'local rec=|local sign=|^ +"\$home/|inotifywait')
chk "protect watches no game library (Steam, Heroic, Lutris, Games)" '! grep -qiE "steam|heroic|lutris|/Games" <<<"$watch"'
l=$(grep -F '"$home" /tmp /var/tmp' "$P"); chk "protect's home watcher is one level only (no -r)" '[[ -n $l && $l != *-mrq* && $l != *-r* ]]'
dl=/h/Downloads; eval "$(sed -n '/^skip()/,/^}/p' "$P")"
chk "steamapps, compatdata, shadercache are never checked, also on a drive" 'skip /h/.local/share/Steam/steamapps/common/g/x.exe && skip /run/media/u/D/SteamLibrary/compatdata/1/x && skip /run/media/u/D/shadercache/1/x'
chk "the same folder names inside Downloads are still checked" '! skip /h/Downloads/steamapps/x.exe'
chk "protect never kills another program (no pkill/killall; its kill is only its own watchers)" '! grep -qE "pkill|killall" "$P" && ! grep -E "kill " "$P" | grep -vE "kill -0|kill \\$\(jobs -p\)" | grep -q .'
chk "Active Protection scans in its own unit, never on the game's process (systemd-run)" 'grep -q "systemd-run" "$P"'
if ls files/system/usr/libexec/mountain-gate >/dev/null 2>&1; then
  row UNTESTED "gate present in this tree: add its rows (ELF in launcher paths runs, same file in Downloads refused)"
else
  row UNTESTED "gate: a harmless ELF in ~/.local/share/Steam, ~/Games/Heroic, ~/Games runs (mountain-gate is not in this tree)"
  row UNTESTED "gate: the same ELF in ~/Downloads is refused (mountain-gate is not in this tree)"
  row UNTESTED "gate: a Wine .exe in ~/Games starts (gate not here; also needs Wine in the image)"
fi
grep -qiE 'wine' recipes/common.yml recipes/recipe.yml 2>/dev/null || row UNTESTED "Wine is not installed by this repo's recipes (Bazzite ships it); check on the VM image"
row UNTESTED "Steam's reaper SteamLaunch wrapper survives a scan of its folder (needs Steam in a VM session)"
exit $rc
