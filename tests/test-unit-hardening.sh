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
  for k in "${need[@]}"; do
    # freshclam changes SELinux domain on exec; no-new-privileges makes that fail (found in the VM): these two are exempt on purpose
    [[ $k == NoNewPrivileges=yes && $n == mountain-virus-definitions*.service ]] && { grep -qx 'NoNewPrivileges=yes' "$f" && { echo "FAIL: $n must not set NoNewPrivileges (SELinux transition)"; bad=1; }; continue; }
    grep -qxF "$k" "$f" || { echo "FAIL: $n lacks $k"; bad=1; }
  done
done
# systemd takes a trailing "# comment" as part of the value (VM run 48329086621: MemoryMax=1600M # ... was ignored as invalid)
if t=$(grep -rnE '^[A-Z][A-Za-z]+=.*[[:space:]]#' files/system/usr/lib/systemd/ files/system/etc/systemd 2>/dev/null); then echo "FAIL: trailing comment on a unit setting:"; echo "$t"; bad=1; fi
(( bad )) && exit 1
echo "ok: every mountain-*.service has the hardening drop-in, no trailing comments on settings"
