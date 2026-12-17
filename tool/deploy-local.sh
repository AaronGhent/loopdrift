#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

if ! command -v flutter >/dev/null 2>&1; then
  echo "deploy-local: flutter is not on PATH." >&2
  exit 1
fi

if ! command -v adb >/dev/null 2>&1; then
  echo "deploy-local: adb is not on PATH." >&2
  exit 1
fi

die() {
  echo "deploy-local: $*" >&2
  exit 1
}

device="$(adb devices | awk '$2 == "device" { print $1; exit }')"
if [[ -z "$device" ]]; then
  die "no adb device is connected. Connect the Android TV or run adb connect first."
fi

echo "deploy-local: building release APK for $device"
flutter build apk --release --target-platform android-arm

apk="build/app/outputs/flutter-apk/app-release.apk"
[[ -f "$apk" ]] || die "missing $apk"

echo "deploy-local: installing $apk"
adb -s "$device" install -r "$apk"

echo "deploy-local: launching Loopdrift"
adb -s "$device" shell am force-stop nz.aghent.loopdrift
adb -s "$device" shell am start -n nz.aghent.loopdrift/.MainActivity >/dev/null

echo "deploy-local: done on $device"
