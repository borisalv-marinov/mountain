#!/usr/bin/env bash
# Proves tests/test-gaming-stack.sh itself: it fails when a piece is missing, passes when everything is there, and marks what a machine
# without a GPU cannot show as UNTESTED. Uses fake commands, runs anywhere.
cd "$(dirname "$0")/.." || exit 1
bad=0; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
eq() { [[ $2 == "$3" ]] && echo "PASS $1" || { echo "FAIL $1: got '$2' want '$3'"; bad=1; }; }
mk() { printf '#!/bin/sh\n%s\n' "${2:-exit 0}" > "$T/bin/$1"; chmod +x "$T/bin/$1"; }
fresh() { rm -rf "$T/bin" "$T/udev" "$T/dri"; mkdir -p "$T/bin" "$T/udev" "$T/dri"; : > "$T/active"; }
run() { PATH="$T/bin:/usr/bin:/bin" MOUNTAIN_UDEV_DIRS="$T/udev" MOUNTAIN_DRI="$T/dri/renderD*" MOUNTAIN_CMDLINE="$T/cmdline" \
  MOUNTAIN_SPLIT_LOCK_MITIGATE="$T/slm" MOUNTAIN_DETECT_VIRT="${VIRT:-$T/bin/novirt}" bash tests/test-gaming-stack.sh "$@"; }
full() { # every piece present, no GPU
  fresh; for c in steam gamescope mangohud gamemoderun vulkaninfo vainfo; do mk $c; done
  mk ffmpeg 'echo " V....D libdav1d   dav1d AV1"; echo " V....D h264   H.264"'
  mk flatpak 'echo com.heroicgameslauncher.hgl; echo com.moonlight_stream.Moonlight'
  mk systemctl 'u=$(for a; do :; done; echo $a); grep -qx "$u" '"$T"'/active'
  printf 'scx_loader.service\nmountain-gamemode.service\n' > "$T/active"
  : > "$T/udev/60-steam-input.rules"; echo "quiet" > "$T/cmdline"; echo 1 > "$T/slm"
}
full; o=$(run --flavor mountain); eq "everything present: exit 0" "$?" 0
grep -q '^PASS vulkaninfo' <<<"$o"; eq "vulkaninfo PASS" "$?" 0
grep -q '^INFO split-lock' <<<"$o"; eq "split-lock is recorded" "$?" 0
grep -q '^PASS nvidia-smi is not on' <<<"$o"; eq "plain image: no nvidia-smi is the pass" "$?" 0
o=$(fresh; run --flavor mountain); eq "empty system: exit 1" "$?" 1
for c in steam gamescope mangohud; do grep -q "^FAIL $c is installed" <<<"$o"; eq "missing $c is a FAIL" "$?" 0; done
full; mk vulkaninfo 'exit 1'; o=$(run --flavor mountain); grep -q '^UNTESTED vulkaninfo' <<<"$o"; eq "vulkaninfo broken, no GPU: UNTESTED" "$?" 0
full; mk vainfo 'exit 1'; o=$(run --flavor mountain); eq "vainfo broken, no GPU: still exit 0" "$?" 0
grep -q '^UNTESTED vainfo' <<<"$o"; eq "vainfo broken, no GPU: UNTESTED" "$?" 0
: > "$T/dri/renderD128"; o=$(run --flavor mountain); eq "vainfo broken with a GPU: exit 1" "$?" 1
full; rm "$T/bin/gamemoderun"; o=$(run --flavor mountain); eq "no gamemoderun: exit 0 (documented, Bazzite removes it)" "$?" 0
grep -q '^INFO gamemoderun' <<<"$o"; eq "no gamemoderun is recorded as INFO" "$?" 0
full; mk vainfo 'exit 1'; : > "$T/dri/renderD128"; mk isvm 'exit 0'; o=$(VIRT=$T/bin/isvm run --flavor mountain); eq "virtual GPU with a render node: exit 0" "$?" 0
grep -q '^UNTESTED vainfo' <<<"$o"; eq "virtual GPU: vainfo is UNTESTED" "$?" 0
full; : > "$T/active"; o=$(run --flavor mountain); eq "scx and gamemode inactive: exit 1" "$?" 1
grep -q '^FAIL scx_loader' <<<"$o"; eq "scx_loader FAIL named" "$?" 0
full; mk ffmpeg 'echo " V....D h264 H.264"'; o=$(run --flavor mountain); grep -q '^FAIL ffmpeg decodes AV1' <<<"$o"; eq "no libdav1d is a FAIL" "$?" 0
full; mk flatpak 'echo com.heroicgameslauncher.hgl'; o=$(run --flavor mountain); grep -q '^FAIL Moonlight' <<<"$o"; eq "no Moonlight is a FAIL" "$?" 0
full; rm "$T/udev/60-steam-input.rules"; o=$(run --flavor mountain); grep -q '^FAIL steam-devices' <<<"$o"; eq "no steam udev rules is a FAIL" "$?" 0
full; run --flavor mountain-nvidia >/dev/null; eq "nvidia image without nvidia-smi: exit 1" "$?" 1
mk nvidia-smi; o=$(run --flavor mountain-nvidia); eq "nvidia image with nvidia-smi, no card: exit 0" "$?" 0
grep -q '^UNTESTED nvidia-smi' <<<"$o"; eq "no card: UNTESTED" "$?" 0
run --flavor mountain >/dev/null; eq "nvidia-smi on the plain image: exit 1" "$?" 1
run --flavor bogus >/dev/null 2>&1; eq "unknown flavor: exit 2" "$?" 2
(( bad )) && { echo "gaming stack self-test: FAILED"; exit 1; }; echo "gaming stack self-test: ok"
