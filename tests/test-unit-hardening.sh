#!/usr/bin/env bash
# Every Mountain system service has the hardening drop-in with the required switches (audit #2).
# Static only: the real exposure score needs `systemd-analyze security` in the VM (tests/vm/unit-security.sh).
cd "$(dirname "$0")/.." || exit 1
d=files/system/usr/lib/systemd/system
need=(NoNewPrivileges=yes ProtectKernelModules=yes ProtectControlGroups=yes RestrictSUIDSGID=yes LockPersonality=yes SystemCallArchitectures=native)
bad=0
for u in "$d"/mountain-*.service; do
  n=${u##*/}; f=$d/$n.d/10-mountain-hardening.conf
  [[ -f $f ]] || { echo "FAIL: $n has no $f"; bad=1; continue; }
  for k in "${need[@]}"; do grep -qxF "$k" "$f" || { echo "FAIL: $n lacks $k"; bad=1; }; done
done
(( bad )) && exit 1
echo "ok: every mountain-*.service has the hardening drop-in"
