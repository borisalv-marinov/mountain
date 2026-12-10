#!/usr/bin/env bash
# Runs shellcheck at error level over every tracked shell script (by extension or shebang). Warnings are left alone
# (audit: 0 errors today; this keeps it at 0). Skipped when shellcheck is not installed (ubuntu runners have it).
cd "$(dirname "$0")/.." || exit 1
command -v shellcheck >/dev/null || { echo "skip: shellcheck not installed"; exit 0; }
bad=0; n=0
while IFS= read -r f; do
  [[ -f $f ]] || continue
  if [[ $f == *.sh ]] || head -c 80 "$f" | grep -qE '^#!.*(ba)?sh'; then
    n=$((n + 1))
    tr -d '\r' < "$f" | shellcheck -S error -s bash - >/dev/null 2>&1 || { echo "FAIL: shellcheck error in $f"; bad=1; }
  fi
done < <(git ls-files)
(( bad )) && exit 1
echo "ok: shellcheck found no errors in $n scripts"
