#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

approved='^(animate_diff_pop|teal_and_orange|cyberpunk_neon|bleach_bypass|warm_film|cool_moonlight)$'
fail=0
count=0

while IFS= read -r -d '' file; do
  count=$((count + 1))
  lower="$(printf '%s' "$file" | tr '[:upper:]' '[:lower:]')"

  if [[ "$lower" == *presetpro* || "$lower" == *stockpresets* ]]; then
    echo "check-lut-assets: third-party LUT path: $file" >&2
    fail=1
    continue
  fi

  base="$(basename "$lower" .cube)"
  normalized="${base//[ -]/_}"
  if [[ ! "$normalized" =~ $approved ]]; then
    echo "check-lut-assets: unapproved LUT: $file" >&2
    fail=1
  fi
done < <(find . -path './.git' -prune -o -path './build' -prune -o -path './.dart_tool' -prune -o -type f -iname '*.cube' -print0)

if (( fail > 0 )); then
  exit 1
fi

if (( count == 0 )); then
  echo "no LUT assets found"
else
  echo "LUT assets ok: $count file(s)"
fi
