#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
flutter build apk --release --split-per-abi
mkdir -p dist
for abi in armeabi-v7a arm64-v8a x86_64; do
  cp "build/app/outputs/flutter-apk/app-${abi}-release.apk" \
    "dist/loopdrift-android-${abi}-release.apk"
done
echo "packaged dist/loopdrift-android-{armeabi-v7a,arm64-v8a,x86_64}-release.apk"
if [[ -f android/key.properties ]]; then
  echo "signed with android/key.properties"
else
  echo "note: android/key.properties is missing, so these APKs use the debug signing key."
fi
