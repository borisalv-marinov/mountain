#!/usr/bin/env bash
# vm-test (run as the test user, in the session): the "work day" load for the RAM baseline (plan Task 1): Edge, VS Code, Discord and
# Vesktop open together. Prints how many of the four have a process after the wait, and which are missing. Close them afterwards with
# closeall.sh. The apps start through the user manager (systemd-run --user), like the Start menu does: a bare "app &" from the test's
# sudo shell has no WAYLAND_DISPLAY and never opens a window (vm-test 49661544538: 0/4 running).
start() { systemd-run --user --quiet --collect "$@" >/dev/null 2>&1; }
start flatpak run com.microsoft.Edge --no-first-run about:blank
start /usr/share/code/code --no-sandbox
start flatpak run com.discordapp.Discord
start flatpak run dev.vencord.Vesktop
sleep "${1:-45}"
n=0; missing=""
for spec in "Edge=msedge" "VSCode=/usr/share/code/code" "Discord=[Dd]iscord" "Vesktop=[Vv]esktop"; do
  if pgrep -f -- "${spec#*=}" >/dev/null; then n=$((n+1)); else missing="$missing ${spec%%=*}"; fi
done
echo "work-day apps running: $n/4${missing:+ (missing:$missing)}"
