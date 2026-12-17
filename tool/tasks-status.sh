#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
file="${1:-$root/docs/tasks.md}"

if [[ ! -f "$file" ]]; then
  echo "tasks-status: missing $file" >&2
  exit 1
fi

open=0
closed=0
malformed=0
last=-1

while IFS= read -r line; do
  if [[ "$line" =~ ^[[:space:]]*-[[:space:]]\[[[:space:]]\][[:space:]]+([0-9]+)\.[[:space:]] ]]; then
    number="${BASH_REMATCH[1]}"
    open=$((open + 1))
  elif [[ "$line" =~ ^[[:space:]]*-[[:space:]]\[[xX]\][[:space:]]+([0-9]+)\.[[:space:]] ]]; then
    number="${BASH_REMATCH[1]}"
    closed=$((closed + 1))
  elif [[ "$line" =~ ^[[:space:]]*-[[:space:]]\[[^]]*\][[:space:]] ]]; then
    echo "tasks-status: malformed checkbox: $line" >&2
    malformed=$((malformed + 1))
    continue
  else
    continue
  fi

  if (( number <= last )); then
    echo "tasks-status: task number $number is not greater than $last" >&2
    malformed=$((malformed + 1))
  fi
  last=$number
done < "$file"

printf 'open=%d closed=%d\n' "$open" "$closed"

if (( malformed > 0 )); then
  exit 1
fi
