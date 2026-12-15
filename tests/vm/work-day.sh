#!/usr/bin/env bash
# vm-test (run as the test user, in the session): the "work day" load for the RAM baseline (plan Task 1): Edge, VS Code, Discord and
# Vesktop open together. Prints how many of the four have a process after the wait. Close them afterwards with closeall.sh.
flatpak run com.microsoft.Edge --no-first-run about:blank >/dev/null 2>&1 &
/usr/share/code/code --no-sandbox >/dev/null 2>&1 &
flatpak run com.discordapp.Discord >/dev/null 2>&1 &
flatpak run dev.vencord.Vesktop >/dev/null 2>&1 &
sleep "${1:-45}"
n=0; for p in msedge code Discord vesktop; do pgrep -fi -- "$p" >/dev/null && n=$((n+1)); done
echo "work-day apps running: $n/4"
