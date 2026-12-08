#!/usr/bin/env bash
# Baut die App für den Simulator und macht lokal Screenshots der Demo-Szenen.
# Aufruf (im Projektordner):
#   scripts/local-screenshots.sh                          alle Szenen
#   SCENES="onboarding categories" scripts/local-screenshots.sh   nur diese
# Ergebnis: Ordner screenshots/ (nicht eingecheckt)
set -euo pipefail
cd "$(dirname "$0")/.."

xcodegen generate --quiet
echo "Baue App für den Simulator ..."
xcodebuild build \
  -project SortedNotes.xcodeproj \
  -scheme SortedNotes \
  -configuration Debug \
  -destination "generic/platform=iOS Simulator" \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  -quiet 2>&1 | grep -E "error:" || true
test -d build/Build/Products/Debug-iphonesimulator/SortedNotes.app

rm -rf screenshots
SCREENSHOT_DELAY="${SCREENSHOT_DELAY:-5}" \
  scripts/screenshots.sh build/Build/Products/Debug-iphonesimulator/SortedNotes.app screenshots
open screenshots
