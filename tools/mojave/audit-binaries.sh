#!/usr/bin/env bash
set -euo pipefail
root="${1:?Usage: bash audit-binaries.sh /path/to/install-or-app}"
[[ -d "$root" ]] || exit 2
failed=0
count=0
while IFS= read -r -d '' f; do
  file -b "$f" | grep -q 'Mach-O' || continue
  count=$((count+1))
  if ! lipo -verify_arch x86_64 "$f" >/dev/null 2>&1; then
    echo "FAIL architecture: $f"; failed=1; continue
  fi
  versions="$(otool -arch x86_64 -l "$f" | awk '/cmd LC_BUILD_VERSION/{mode=1;next} /cmd LC_VERSION_MIN_MACOSX/{mode=2;next} /cmd /{mode=0} mode==1 && $1=="minos"{print $2} mode==2 && $1=="version"{print $2}')"
  if [[ -z "$versions" ]]; then
    echo "FAIL missing deployment metadata: $f"; failed=1
  elif ! printf '%s\n' "$versions" | awk -F. '$1>10 || ($1==10 && $2>14) || ($1==10 && $2==14 && $3>6){bad=1} END{exit bad}'; then
    echo "FAIL minimum OS $versions: $f"; failed=1
  fi
  otool -arch x86_64 -L "$f"
done < <(find "$root" -type f -print0)
[[ "$count" -gt 0 ]] || { echo "No Mach-O files found"; exit 2; }
echo "Audited $count Mach-O files; architecture/minimum OS result: $failed"
exit "$failed"
