#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

patterns='firebase_analytics|firebase_crashlytics|firebase_performance|sentry_flutter|sentry|appcenter|segment_analytics|amplitude_flutter|mixpanel_flutter|google_analytics|datadog_flutter_plugin|bugsnag_flutter|posthog_flutter|newrelic|instabug'
files=()

for file in pubspec.yaml pubspec.lock; do
  if [[ -f "$file" ]]; then
    files+=("$file")
  fi
done

if (( ${#files[@]} > 0 )); then
  if grep -Eiq "$patterns" "${files[@]}"; then
    echo "check-no-telemetry: telemetry package found" >&2
    grep -Ein "$patterns" "${files[@]}" >&2 || true
    exit 1
  fi
fi

if [[ -f android/app/src/main/AndroidManifest.xml ]]; then
  if grep -Eiq 'firebase|crashlytics|com\.google\.android\.gms\.analytics|segment|amplitude|mixpanel|sentry' android/app/src/main/AndroidManifest.xml; then
    echo "check-no-telemetry: telemetry entry found in AndroidManifest.xml" >&2
    grep -Ein 'firebase|crashlytics|com\.google\.android\.gms\.analytics|segment|amplitude|mixpanel|sentry' android/app/src/main/AndroidManifest.xml >&2 || true
    exit 1
  fi
fi

echo "no telemetry packages found"
