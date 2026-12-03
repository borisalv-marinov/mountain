#!/usr/bin/env bash
# Download gate helper: reads the kernel's refusal line right and trusts the right thing (no SELinux needed here).
set -uo pipefail
g=$(dirname "$0")/../files/system/usr/libexec/mountain-gate
bad=0; ok() { if [[ $2 == "$3" ]]; then echo "PASS $1"; else echo "FAIL $1: got '$2' want '$3'"; bad=1; fi; }
tc='tcontext=unconfined_u:object_r:mountain_download_t:s0 tclass=file permissive=0'
sc='scontext=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023'

ok "auditd line" "$(bash "$g" parse "type=AVC msg=audit(1733.1:99): avc:  denied  { execute } for  pid=42 comm=\"dolphin\" name=\"tool.AppImage\" dev=\"vda3\" ino=1234 $sc $tc")" $'1234\ttool.AppImage'
ok "journal line, execute_no_trans" "$(bash "$g" parse "avc:  denied  { execute_no_trans } for  pid=7 comm=\"bash\" name=\"x\" dev=\"vda3\" ino=55 $sc $tc")" $'55\tx'
ok "hex-encoded name (spaces): inode only" "$(bash "$g" parse "avc:  denied  { execute } for  pid=7 comm=\"bash\" name=6D7920676F6F64 dev=\"vda3\" ino=56 $sc $tc")" $'56\t'
ok "another label is ignored" "$(bash "$g" parse "avc:  denied  { execute } for pid=1 name=\"y\" ino=9 $sc tcontext=system_u:object_r:user_tmp_t:s0 tclass=file" || echo none)" none
ok "a read refusal is ignored" "$(bash "$g" parse "avc:  denied  { read } for pid=1 name=\"y\" ino=9 $sc $tc" || echo none)" none
ok "a folder refusal is ignored" "$(bash "$g" parse "avc:  denied  { execute } for pid=1 name=\"d\" ino=9 $sc tcontext=unconfined_u:object_r:mountain_download_t:s0 tclass=dir" || echo none)" none

export HOME=/tmp/gate-home XDG_CONFIG_HOME=/tmp/gate-home/.config
mkdir -p "$XDG_CONFIG_HOME"; printf 'XDG_DOWNLOAD_DIR="$HOME/Downloads"\n' > "$XDG_CONFIG_HOME/user-dirs.dirs"
ok "a file right in Downloads: the file" "$(bash "$g" target /tmp/gate-home/Downloads/game.AppImage)" /tmp/gate-home/Downloads/game.AppImage
ok "inside an unpacked folder: the whole folder" "$(bash "$g" target "/tmp/gate-home/Downloads/My Game/bin/game")" "/tmp/gate-home/Downloads/My Game"
ok "moved out of Downloads: the file" "$(bash "$g" target /tmp/gate-home/Apps/tool)" /tmp/gate-home/Apps/tool
ok "watch refuses a non-root user" "$( (( EUID )) && { bash "$g" watch 2>&1; echo "rc=$?"; } || echo 'root only rc=2')" $'root only\nrc=2'
rm -rf /tmp/gate-home
exit $bad
