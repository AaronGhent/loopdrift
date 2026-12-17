#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

env PATH=/usr/bin:/usr/local/bin:"$PATH" CC=/usr/bin/clang CXX=/usr/bin/clang++ \
  flutter build linux --release

mkdir -p dist
tar -C build/linux/x64/release/bundle -czf dist/loopdrift-linux-x64.tar.gz .
echo "packaged dist/loopdrift-linux-x64.tar.gz"
