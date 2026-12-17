#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

python3 - <<'PY'
from pathlib import Path

path = Path('coverage/lcov.info')
if not path.exists():
    raise SystemExit('coverage-summary: missing coverage/lcov.info')

files = {}
current = None
for line in path.read_text().splitlines():
    if line.startswith('SF:'):
        current = line[3:]
        files.setdefault(current, [0, 0])
    elif line.startswith('DA:') and current:
        parts = line[3:].split(',')
        if len(parts) >= 2:
            files[current][0] += 1
            files[current][1] += 1 if int(parts[1]) > 0 else 0

def report(label, entries):
    total = sum(total for _, total in entries)
    hit = sum(hit for hit, _ in entries)
    percent = 100 * hit / total if total else 0
    print(f'{label}: {hit}/{total} = {percent:.1f}%')

report('all', [(hit, total) for total, hit in files.values()])
hand = [
    (hit, total)
    for file, (total, hit) in files.items()
    if not file.endswith(('.g.dart', '.freezed.dart', '.mocks.dart'))
]
report('hand-written', hand)
PY
