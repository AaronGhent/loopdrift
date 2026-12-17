#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

files=(tool/*.sh .githooks/pre-commit)
for file in "${files[@]}"; do
  bash -n "$file"
done

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck "${files[@]}"
else
  echo "check-shell: shellcheck not installed; bash -n passed."
fi
