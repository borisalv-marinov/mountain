#!/usr/bin/env bash
# v7.7 download gate: load the SELinux module (a program from the internet runs only after you trust it). The build fails
# when the policy does not take it or the label rule does not reach a home folder: never ship the gate half on.
set -euo pipefail
semodule -X 300 -i /usr/share/selinux/packages/mountain/mountain-gate.cil
semodule -l | grep -qx mountain-gate
# /var/home is where Fedora Atomic keeps homes (/home links there): both must label Downloads
for h in /home/mountaintest /var/home/mountaintest; do
  matchpathcon -m dir "$h/Downloads" | grep -q ':mountain_download_t:' || { echo "download-gate: $h/Downloads not labelled"; matchpathcon -m dir "$h/Downloads"; exit 1; }
done
