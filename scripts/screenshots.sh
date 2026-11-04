#!/usr/bin/env bash
# Installiert die App im iOS-Simulator und macht Screenshots der Demo-Szenen.
# Aufruf: scripts/screenshots.sh <Pfad zur .app> <Ausgabeordner>
set -euo pipefail

APP_PATH="$1"
OUT_DIR="$2"
BUNDLE_ID="com.juli220901.sortednotes"
SCENES=(einfuehrung onboarding editor categories einkauf todo business settings kategorien favoriten papierkorb stil protokoll)
# Dunkelmodus nur für einige Szenen, um CI-Minuten zu sparen.
DARK_SCENES=" editor categories einkauf settings "

mkdir -p "$OUT_DIR"

# Neuestes verfügbares iPhone mit „Pro“ im Namen (ohne Max) wählen.
UDID=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
candidates = []
for runtime in sorted(devices):
    if ".iOS-" not in runtime:
        continue
    for d in devices[runtime]:
        if d["name"].startswith("iPhone") and "Pro" in d["name"] and "Max" not in d["name"]:
            candidates.append(d)
print(candidates[-1]["udid"])
')
echo "Simulator: $UDID"

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 \
  --wifiBars 3 --cellularBars 4 || true
xcrun simctl install "$UDID" "$APP_PATH"

for scene in "${SCENES[@]}"; do
  styles=(light)
  [[ "$DARK_SCENES" == *" $scene "* ]] && styles+=(dark)
  for style in "${styles[@]}"; do
    xcrun simctl ui "$UDID" appearance "$style"
    xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
    xcrun simctl launch "$UDID" "$BUNDLE_ID" -demo "$scene" -AppleLanguages "(de)" -AppleLocale de_DE
    sleep 4
    xcrun simctl io "$UDID" screenshot "$OUT_DIR/${scene}-${style}.png"
  done
done

xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
echo "Screenshots in $OUT_DIR:"
ls "$OUT_DIR"
