#!/usr/bin/env bash
# Tests Active Protection's "unverified" rule and the review actions (no ClamAV needed).
export MOUNTAIN_NOTIFY_PLAIN=1 # the scripts send notices from a background process otherwise (click action); these tests read the fake notify-send log at once
S=$(dirname "$0")/../files/system/usr/libexec/mountain-protect
T=$(mktemp -d); rc=0
ok() { if eval "$1"; then echo "ok: $2"; else echo "FAIL: $2"; rc=1; fi; }
eval "$(sed -n '/^signin()/,/esac; return 1; }/p; /^gd()/p; /^gctl()/p; /^inallow()/,/^}/p; /^is_unverified()/,/^}/p; /^skip()/,/^}/p; /^plain()/,/^}/p' "$S")"
allowed=$T/allowed
mkdir -p "$T/.config/autostart"
printf '#!/bin/sh\necho hi\n' > "$T/run-me"; echo text > "$T/notes.txt"; echo x > "$T/setup.exe"; printf '[Desktop Entry]\n' > "$T/.config/autostart/evil.desktop"
ok '[[ $(is_unverified "$T/run-me") == script ]]' "a script with a shebang is unverified"
ok '[[ $(is_unverified "$T/setup.exe") == "program or script" ]]' "an .exe is unverified"
ok '[[ $(is_unverified "$T/.config/autostart/evil.desktop") == "starts at sign-in" ]]' "a new autostart entry is flagged"
mkdir -p "$T/.local/share/kwin/scripts/x/contents/code"; echo 'callDBus()' > "$T/.local/share/kwin/scripts/x/contents/code/main.js"
ok '[[ $(is_unverified "$T/.local/share/kwin/scripts/x/contents/code/main.js") == "starts at sign-in" ]]' "a new KWin script is flagged"
ok '! is_unverified "$T/notes.txt" >/dev/null' "a text file is fine"
for p in .config/systemd/user/a.service .local/share/systemd/user/b.service .config/environment.d/c.conf .local/share/dbus-1/services/d.service .config/plasma-workspace/shutdown/e .bashrc .profile .bash_profile; do
  mkdir -p "$(dirname "$T/$p")"; echo x > "$T/$p"
  ok '[[ $(is_unverified "$T/$p") == "starts at sign-in" ]]' "a change to ~/$p is flagged (starts at sign-in)"
done
dl=/h/Downloads
ok 'skip /run/media/u/D/SteamLibrary/steamapps/common/g/game.exe && skip /run/media/u/D/compatdata/1/pfx/x.dll && skip /run/media/u/D/shadercache/1/x' "game folders on a drive are never checked"
ok '! skip /run/media/u/D/setup.exe && ! skip /h/Downloads/steamapps/setup.exe && ! skip /h/Downloads/node_modules/a.zip' "other drive files and anything in Downloads are checked"
# launchers the image ships (byte-identical copies in ~/Desktop) are never listed; an edited copy still is
shipped=$T/shipped; mkdir -p "$T/Desktop"; printf '[Desktop Entry]
Name=Recycle Bin
' > "$T/Desktop/Recycle Bin.desktop"
sha256sum "$T/Desktop/Recycle Bin.desktop" | cut -d' ' -f1 > "$shipped"
ok '! is_unverified "$T/Desktop/Recycle Bin.desktop" >/dev/null' "a launcher identical to the image's own is not flagged"
printf '[Desktop Entry]
Exec=evil
' > "$T/Desktop/Recycle Bin.desktop"
ok '[[ $(is_unverified "$T/Desktop/Recycle Bin.desktop") == "program or script" ]]' "an edited copy of a shipped launcher is flagged"
: > "$shipped"
sha256sum "$T/run-me" | cut -d' ' -f1 > "$allowed"
ok '! is_unverified "$T/run-me" >/dev/null' "an allowed file is no longer flagged"
H=$T/home; mkdir -p "$H"; printf '%s\tscript\n' "$T/setup.exe" > /dev/null
ok '! HOME=$H XDG_DATA_HOME= bash "$S" delete "$T/notes.txt" 2>/dev/null && [[ -e $T/notes.txt ]]' "delete refuses files not in the review list"
eval "$(sed -n '/^inlist()/p; /^drop()/p' "$S")"; unv=$T/unverified; : > "$unv"
for n in 'a|b' "x|e touch $T/pwned #.sh" '$(id)' '.*' keep; do printf '%s	script
' "/d/$n" >> "$unv"; done
for n in 'a|b' "x|e touch $T/pwned #.sh" '$(id)' '.*'; do drop "/d/$n"; done
ok '[[ ! -e $T/pwned && $(cat "$unv") == "/d/keep	script" ]] && ! inlist /d/kee' "review list edits are exact and never run file names"
# commands given a path through a link (/home -> /var/home) still find the entry the watcher stored under the real path
mkdir -p "$T/real/d" "$T/data/mountain/protect"; ln -s "$T/real" "$T/link"; echo x > "$T/real/d/f.sh"
printf '%s	script
' "$T/real/d/f.sh" > "$T/data/mountain/protect/unverified"
[[ -L $T/link ]] && ok 'HOME=$T/real XDG_DATA_HOME=$T/data bash "$S" delete "$T/link/d/f.sh" && [[ ! -e $T/real/d/f.sh && ! -s $T/data/mountain/protect/unverified ]]' "delete through a linked path finds the real entry"
# the scan path: systemd-run is a stand-in that "finds" files containing EVIL (stdin for "-"), like clamscan's report-only mode
B=$T/bin; H=$T/h; D=$T/d; mkdir -p "$B" "$H/Downloads/node_modules" "$H/proj/node_modules"
cat > "$B/systemd-run" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" >> "$0.log"
printf '%s\n' "$@" | grep -qx 'Environment=MOUNTAIN_SCAN_REPORT_ONLY=1' || { echo "av_result=error"; exit 0; }
printf '%s\n' "$@" | grep -q '^InaccessiblePaths=.*/bus"$' || { echo "av_result=error"; exit 0; }
while [[ $1 != /usr/libexec/mountain-security ]]; do shift; done; shift 3; r=clean
for f; do if [[ $f == - ]]; then grep -q EVIL && { echo "stdin: Evil FOUND"; r=found; }; elif grep -q EVIL "$f"; then echo "$f: Evil FOUND"; r=found; elif grep -q LOCKEDZIP "$f"; then echo "$f: Heuristics.Encrypted.Zip LOCKED"; fi
  grep -q MIXED "$f" && { echo "$f: Heuristics.Encrypted.Zip LOCKED"; echo "$f: Evil FOUND"; r=found; } # an encrypted member plus a real virus
  grep -q LIMITBIG "$f" && echo "$f: Heuristics.Limits.Exceeded LIMIT"
  grep -q '^FORGE:' "$f" && { echo "$(sed -n 's/^FORGE://p' "$f"): Evil FOUND"; echo "$f: Evil FOUND"; r=found; } # a file name forging another path's line
done
echo "av_result=$r"
STUB
printf '%s\n' '#!/bin/sh' 'for a; do :; done; printf "%s\n" "$a" >> "$0.log"' > "$B/notify-send"; chmod +x "$B/systemd-run" "$B/notify-send"
echo EVIL > "$H/Downloads/node_modules/a.zip"; echo EVIL > "$H/proj/node_modules/b.zip"; echo fine > "$H/Downloads/ok.zip"
pc() { HOME=$H XDG_DATA_HOME=$D XDG_RUNTIME_DIR=$T/run PATH=$B:$PATH bash "$S" check "$@" >/dev/null 2>&1; }
mkdir -p "$T/run"; pc "$H/Downloads/node_modules/a.zip" "$H/proj/node_modules/b.zip" "$H/Downloads/ok.zip"
ok '[[ ! -e $H/Downloads/node_modules/a.zip && -e $D/mountain/quarantine/a.zip && -e $H/Downloads/ok.zip ]]' "a threat in Downloads is quarantined even inside a node_modules folder"
ok '[[ -e $H/proj/node_modules/b.zip ]]' "node_modules outside Downloads is still skipped"
if touch "$H/Downloads/t"$'\t'"x.zip" 2>/dev/null; then # tabs in names: not on Windows file systems
  echo EVIL > "$H/Downloads/t"$'\t'"x.zip"; pc "$H/Downloads/t"$'\t'"x.zip"
  ok '[[ ! -e $H/Downloads/t$'"'\t'"'x.zip && -e $D/mountain/quarantine/t_x.zip ]] && ! grep -q "t	x" "$D/mountain/protect/unverified" 2>/dev/null' "a file with a tab in its name is scanned and quarantined under a plain name"
  ok 'grep -q "Threat quarantined: t_x.zip" "$D/mountain/scan-history"' "the quarantine shows in Protection history"
fi
truncate -s 2001M "$H/Downloads/big.zip"; pc "$H/Downloads/big.zip"
mkdir -p "$H/Documents"; truncate -s 2001M "$H/Documents/film.mkv"; pc "$H/Documents/film.mkv"
ok '! grep -q film.mkv "$D/mountain/protect/unverified"' "a big movie outside Downloads is not listed (no pop-up for every large download)"
ok 'grep -q "big.zip	too large to scan$" "$D/mountain/protect/unverified" && ! grep -q big.zip "$B/systemd-run.log"' "a file over 2000 MB is listed as too large to scan, not hashed, scanned or passed as clean"
truncate -s 1000M "$H/Downloads/mid.zip"; pc "$H/Downloads/mid.zip"
ok 'grep -q mid.zip "$B/systemd-run.log" && ! grep -q "mid.zip	too large" "$D/mountain/protect/unverified"' "S17: a 1 GB file (over the old 400 MB limit) is scanned, not listed too large"
truncate -s 2050M "$H/Downloads/movie.mkv"; pc "$H/Downloads/movie.mkv"
ok 'grep -q "movie.mkv	too large to scan$" "$D/mountain/protect/unverified"' "S2: a big non-archive in Downloads is listed too large to scan"
for p in .zshrc .zprofile .zshenv .bash_login .bash_logout .xprofile .xsessionrc .config/autostart-scripts/x.sh; do ok "signin \"\$T/$p\"" "S6: ~/$p starts at sign-in"; done
ok '[[ $(plain "$T/.bashrc" "starts at sign-in") == "Shell start-up file (.bashrc)"$'"'"'\t'"'"'"Changed: runs each time you open a terminal" ]]' "U15: .bashrc is listed by a plain name and what it does"
ok '[[ $(plain "$T/.config/autostart/updater.desktop" "starts at sign-in") == "Program set to start at sign-in: updater"$'"'"'\t'"'"'* ]]' "U15: an autostart entry reads as a program set to start at sign-in"
ok '[[ $(plain "$T/.config/systemd/user/apa-x.service" "starts at sign-in") == "Background service: apa-x"$'"'"'\t'"'"'* && $(plain "$T/Downloads/install.sh" "program or script") == "install.sh"$'"'"'\t'"'"'"New program or script you have not checked yet" ]]' "U15: a user service and a download read in plain words"
ok 'grep -qF "echo \"ap_unverified=\$p|\$r\"\$'"'"'\t'"'"'\"\$(plain" "$S" && grep -qF "QQC2.ToolTip.text: path" "$(dirname "$S")/../share/plasma/plasmoids/org.mountain.settings/contents/ui/ProtectionPage.qml"' "U15: status keeps the raw path first (Allow/Quarantine/Delete use it); the page shows it on hover"
ok '[[ $(stat -c "%Z" "$T/notes.txt") =~ ^[0-9]+$ ]] && grep -q "%s %.9Y %.9Z %a" "$S"' "S4: the scan cache key includes ctime"
qn=$(sed -n '/^qname()/p' "$(dirname "$S")/mountain-security"); quarantine=$T; touch "$T/real"
ok '(eval "$qn"; qname real) 2>/dev/null && ! (eval "$qn"; qname .) 2>/dev/null && ! (eval "$qn"; qname ..) 2>/dev/null' "S8: quarantine names . and .. are refused"
echo LOCKEDZIP > "$H/Downloads/secret.zip"; echo EVIL > "$H/Downloads/mixed-bad.com"; rl() { rm -f "$B/systemd-run.log" "$B/notify-send.log"; }; rl
pc "$H/Downloads/secret.zip" "$H/Downloads/mixed-bad.com"
ok 'grep -q "secret.zip	can.t be scanned (password-protected)$" "$D/mountain/protect/unverified" && [[ -e $H/Downloads/secret.zip && ! -e $D/mountain/quarantine/secret.zip ]] && ! grep -q "Threat blocked: secret" "$B/notify-send.log"' "S16: a password-protected archive is listed, kept in place, not quarantined"
ok '[[ ! -e $H/Downloads/mixed-bad.com && -e $D/mountain/quarantine/mixed-bad.com ]]' "S16: a real threat in the same scan is still quarantined"
echo MIXED > "$H/Downloads/mixed.zip"; echo LIMITBIG > "$H/Downloads/limit.zip"; echo fine > "$H/Downloads/victim.pdf"; printf 'FORGE:%s
' "$H/Downloads/victim.pdf" > "$H/Downloads/forger.com"; rl
pc "$H/Downloads/mixed.zip" "$H/Downloads/limit.zip" "$H/Downloads/victim.pdf" "$H/Downloads/forger.com"
ok '[[ ! -e $H/Downloads/mixed.zip && -e $D/mountain/quarantine/mixed.zip ]]' "S16: a file with both LOCKED and FOUND lines is quarantined (FOUND wins)"
ok 'grep -q "limit.zip	too large to scan$" "$D/mountain/protect/unverified" && [[ -e $H/Downloads/limit.zip ]]' "a Heuristics.Limits.Exceeded file is listed as too large to scan, not quarantined"
ok 'grep -q "Unverified file" "$B/notify-send.log"' "a file that can not be scanned also gets one notification"
ok '[[ -e $H/Downloads/victim.pdf && ! -e $D/mountain/quarantine/victim.pdf && -e $D/mountain/quarantine/forger.com ]]' "a forged result line does not quarantine another file"
# extracted archives: 5+ new files under one subfolder = one scan, one calm result; fewer = no notification at all
rl() { rm -f "$B/systemd-run.log" "$B/notify-send.log"; }
mkdir -p "$H/Documents/ex"; for i in 1 2 3 4 5 6; do echo fine$i > "$H/Documents/ex/f$i.txt"; done
rl; pc "$H"/Documents/ex/*
ok '[[ $(grep -c "^--collect$" "$B/systemd-run.log") == 1 && $(cat "$B/notify-send.log") == "Checked 6 extracted files: no threats found." ]]' "6 extracted files: one scan, one result notification"
mkdir -p "$H/Documents/ey"; for i in 1 2 3; do echo fine$i > "$H/Documents/ey/f$i.txt"; done
rl; pc "$H/Documents/ey/f1.txt" "$H/Documents/ey/f2.txt" "$H/Documents/ey/f3.txt"
ok '[[ ! -e $B/systemd-run.log && ! -e $B/notify-send.log ]]' "3 normal files in a subfolder: no scan, no notification"
mkdir -p "$H/Documents/ez"; for i in 1 2 3 4 5; do echo fine$i > "$H/Documents/ez/f$i.png"; done; echo EVIL > "$H/Documents/ez/bad.txt"
rl; pc "$H"/Documents/ez/*
ok '[[ ! -e $H/Documents/ez/bad.txt && -e $D/mountain/quarantine/bad.txt ]] && ! grep -q Checked "$B/notify-send.log" && grep -q "Threat blocked: bad.txt" "$B/notify-send.log"' "a threat in an extracted .txt is quarantined and replaces the clean notice"
mkdir -p "$H/Documents/ew"; for i in 1 2 3 4 5; do echo fine$i > "$H/Documents/ew/f$i.txt"; done
rl; pc "$H"/Documents/ew/*; echo EVIL > "$H/Documents/ew/late.txt"; rl; pc "$H/Documents/ew/late.txt"
ok '[[ ! -e $H/Documents/ew/late.txt && -e $D/mountain/quarantine/late.txt ]]' "a threat arriving in the next burst of the same extraction is still scanned"
# v7.2: a new folder whose files arrive in small bursts (4, then 2) is still an extraction: the EICAR-as-.txt hole
mkdir -p "$H/Documents/ev"; for i in 1 2 3 4; do echo fine$i > "$H/Documents/ev/f$i.txt"; done
rl; pc "$H/Documents/ev"; echo fine5 > "$H/Documents/ev/f5.txt"; echo EVIL > "$H/Documents/ev/late.txt"; rl; pc "$H/Documents/ev/f5.txt" "$H/Documents/ev/late.txt"
ok '[[ ! -e $H/Documents/ev/late.txt && -e $D/mountain/quarantine/late.txt ]]' "a threat named .txt in a new folder is caught even when the folder fills in small bursts"
mkdir -p "$H/Documents/eu/sub"; rl; pc "$H/Documents/eu"; echo EVIL > "$H/Documents/eu/sub/deep.txt"; rl; pc "$H/Documents/eu/sub/deep.txt"
ok '[[ ! -e $H/Documents/eu/sub/deep.txt && -e $D/mountain/quarantine/deep.txt ]]' "...and in a subfolder of the new folder"
mkdir -p "$H/Documents/proj/.git"; for i in 1 2 3 4 5 6; do echo fine$i > "$H/Documents/proj/f$i.txt"; done
rl; pc "$H"/Documents/proj/*.txt
ok '[[ ! -e $B/systemd-run.log && ! -e $B/notify-send.log ]]' "a git clone / project copy (6 files under a .git folder) is not an extracted archive: no scan, no notice"
rm -rf "$T"; exit $rc
