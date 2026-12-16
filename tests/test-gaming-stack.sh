#!/usr/bin/env bash
# Gaming stack by test (plan Task 5). Run it ON the installed system (the vm-test VM, or the burner PC), as the desktop user, inside the
# session: it checks that what a gaming PC needs is there, without rebuilding what Bazzite already ships.
#   bash tests/test-gaming-stack.sh [--flavor mountain|mountain-nvidia]     (default: detected; env MOUNTAIN_FLAVOR also works)
# Prints one line per check: PASS|FAIL|UNTESTED|INFO <item>. Exit 1 when any row is FAIL. UNTESTED = this machine cannot show it
# (the VM has no real GPU), never a pass. INFO = recorded only.
# Env (tests): MOUNTAIN_UDEV_DIRS (udev rule dirs), MOUNTAIN_DRI (render node glob), MOUNTAIN_DETECT_VIRT (command), MOUNTAIN_CMDLINE, MOUNTAIN_SPLIT_LOCK_MITIGATE.
rc=0
row() { echo "$1 $2"; [[ $1 == FAIL ]] && rc=1; return 0; }
have() { command -v "$1" >/dev/null 2>&1; }
chk() { if eval "$2" >/dev/null 2>&1; then row PASS "$1"; else row FAIL "$1"; fi; }

flavor=${MOUNTAIN_FLAVOR:-}
[[ ${1:-} == --flavor ]] && flavor=${2:-}
if [[ -z $flavor ]]; then # nvidia image = Bazzite's nvidia base: it carries the nvidia driver package
  if rpm -qa 2>/dev/null | grep -qiE '^(kmod-nvidia|nvidia-driver|akmod-nvidia)'; then flavor=mountain-nvidia; else flavor=mountain; fi
fi
[[ $flavor == mountain || $flavor == mountain-nvidia ]] || { echo "usage: test-gaming-stack.sh [--flavor mountain|mountain-nvidia]"; exit 2; }
echo "INFO flavor: $flavor"

for c in steam gamescope mangohud; do chk "$c is installed" "have $c"; done
# gamemoderun: Bazzite removes the gamemode package on purpose (build_files/bazzite/08-install-steam-lutris.sh, see tests/check-image.sh), and
# Mountain's own mountain-gamemode service does the job; so absent is the documented state (docs/HARDWARE.md), not a failure
if have gamemoderun; then row PASS "gamemoderun is installed"; else row INFO "gamemoderun is not installed (Bazzite removes gamemode; mountain-gamemode covers Game Mode)"; fi

udev_dirs=${MOUNTAIN_UDEV_DIRS:-"/usr/lib/udev/rules.d /etc/udev/rules.d"}
chk "steam-devices udev rules present (controllers work without root)" "ls $(printf '%s/*steam*.rules ' $udev_dirs) 2>/dev/null | grep -q ."

dri=${MOUNTAIN_DRI:-/dev/dri/renderD*}
virt() { "${MOUNTAIN_DETECT_VIRT:-systemd-detect-virt}" -q --vm >/dev/null 2>&1; }
# a VM has a render node too (virtio-gpu) but no VA-API driver and no real card: that is not a GPU to judge (vm-test 49675818244)
has_gpu() { compgen -G "$dri" >/dev/null && ! virt; }
if have vulkaninfo; then
  if timeout 60 vulkaninfo --summary >/dev/null 2>&1; then row PASS "vulkaninfo --summary runs"
  elif has_gpu; then row FAIL "vulkaninfo --summary runs (a real GPU is present but Vulkan failed)"
  else row UNTESTED "vulkaninfo --summary runs (no real GPU on this machine (none, or a virtual one))"; fi
else row FAIL "vulkaninfo is installed"; fi
if have vainfo; then
  if timeout 30 vainfo >/dev/null 2>&1; then row PASS "vainfo runs (hardware video decode)"
  elif has_gpu; then row FAIL "vainfo runs (a real GPU is present but VA-API failed)"
  else row UNTESTED "vainfo runs (no real GPU on this machine (none, or a virtual one))"; fi
else row FAIL "vainfo is installed"; fi

if have ffmpeg; then
  dec=$(ffmpeg -hide_banner -decoders 2>/dev/null)
  chk "ffmpeg decodes AV1 in software (libdav1d)" "grep -qw libdav1d <<<\"\$dec\""
  chk "ffmpeg decodes H.264" "grep -qw h264 <<<\"\$dec\""
else row FAIL "ffmpeg is installed"; fi

if have flatpak; then
  chk "Heroic (Flatpak) is installed" "flatpak list --app --columns=application | grep -qx com.heroicgameslauncher.hgl"
  chk "Moonlight (Flatpak, game streaming) is installed" "flatpak list --app --columns=application | grep -qx com.moonlight_stream.Moonlight"
else row FAIL "flatpak is installed"; fi

# systemd units: the unit must be known and active when systemd runs it
unit() { # SCOPE(system|user) UNIT LABEL
  local s=$1 u=$2 l=$3 a=()
  [[ $s == user ]] && a=(--user)
  have systemctl || { row UNTESTED "$l (no systemctl here)"; return; }
  if systemctl "${a[@]}" is-active --quiet "$u" 2>/dev/null; then row PASS "$l"
  else row FAIL "$l ($(systemctl "${a[@]}" is-active "$u" 2>&1 | head -1))"; fi
}
unit system scx_loader.service "scx_loader.service is active (CPU scheduler)"
unit user mountain-gamemode.service "mountain-gamemode.service is active in this session (Game Mode)"

# NVIDIA: nvidia-smi belongs on the NVIDIA image only
if [[ $flavor == mountain-nvidia ]]; then
  if have nvidia-smi; then
    if has_gpu || compgen -G "/dev/nvidia*" >/dev/null; then chk "nvidia-smi sees the card" "nvidia-smi -L"
    else row UNTESTED "nvidia-smi sees the card (no NVIDIA device on this machine); the command is installed"; fi
  else row FAIL "nvidia-smi is installed on the NVIDIA image"; fi
else
  have nvidia-smi && row FAIL "nvidia-smi is not on the non-NVIDIA image" || row PASS "nvidia-smi is not on the non-NVIDIA image"
fi

# Record only (plan: do not add the kernel argument): the split-lock behaviour of this kernel
cmd=$(cat "${MOUNTAIN_CMDLINE:-/proc/cmdline}" 2>/dev/null)
sl=$(cat "${MOUNTAIN_SPLIT_LOCK_MITIGATE:-/proc/sys/kernel/split_lock_mitigate}" 2>/dev/null)
row INFO "split-lock: cmdline has split_lock_detect=$(grep -o 'split_lock_detect=[^ ]*' <<<"$cmd" | head -1 | cut -d= -f2) (empty = kernel default); kernel.split_lock_mitigate=${sl:-n/a}"
exit $rc
