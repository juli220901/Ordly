#!/usr/bin/env bash
# Installiert die App im iOS-Simulator und macht Screenshots der Demo-Szenen.
# Aufruf: scripts/screenshots.sh <Pfad zur .app> <Ausgabeordner>
#
# Optional über Umgebungsvariablen:
#   SCENES="editor einkauf"   nur diese Szenen (Standard: alle)
#   DARK_SCENES="einkauf"     diese Szenen zusätzlich im Dunkelmodus
#   SCREENSHOT_DELAY=8        Sekunden zwischen App-Start und Screenshot
set -euo pipefail

APP_PATH="$1"
OUT_DIR="$2"
BUNDLE_ID="com.juli220901.sortednotes"
ALL_SCENES="einfuehrung onboarding editor categories einkauf todo business settings kategorien favoriten papierkorb stil protokoll import termin foto archiv fortschritt neusortieren tour listen"
read -r -a SCENES <<< "${SCENES:-$ALL_SCENES}"
# Dunkelmodus nur für einige Szenen, um CI-Minuten zu sparen.
DARK_SCENES=" ${DARK_SCENES:-einkauf} "

# Führt einen Befehl mit Zeitlimit aus. Der Simulator-Dienst (CoreSimulatorService)
# hängt sich gelegentlich auf, dann warten simctl-Befehle sonst endlos.
with_timeout() {
  local seconds="$1"; shift
  perl -e 'alarm shift; exec @ARGV' "$seconds" "$@"
}

simulator_hangs() {
  echo "FEHLER: Der iOS-Simulator reagiert nicht ($1)." >&2
  echo "Abhilfe: xcrun simctl shutdown all; killall -9 com.apple.CoreSimulator.CoreSimulatorService" >&2
  echo "Danach das Skript erneut starten." >&2
  exit 1
}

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

# Nur booten und warten, wenn der Simulator nicht schon läuft:
# `bootstatus -b` kann bei einem bereits gestarteten Gerät endlos hängen.
if ! xcrun simctl list devices booted | grep -q "$UDID"; then
  with_timeout 120 xcrun simctl boot "$UDID" 2>/dev/null || true
  with_timeout 300 xcrun simctl bootstatus "$UDID" -b || simulator_hangs "Booten"
fi
with_timeout 30 xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 \
  --wifiBars 3 --cellularBars 4 || true
with_timeout 120 xcrun simctl install "$UDID" "$APP_PATH" || simulator_hangs "Installieren"

for scene in "${SCENES[@]}"; do
  styles=(light)
  [[ "$DARK_SCENES" == *" $scene "* ]] && styles+=(dark)
  for style in "${styles[@]}"; do
    with_timeout 30 xcrun simctl ui "$UDID" appearance "$style" || simulator_hangs "Darstellung"
    with_timeout 30 xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
    PID=$(with_timeout 60 xcrun simctl launch "$UDID" "$BUNDLE_ID" -demo "$scene" -AppleLanguages "(de)" -AppleLocale de_DE \
      | awk '{print $NF}') || simulator_hangs "App starten"
    sleep "${SCREENSHOT_DELAY:-8}"
    if ps -p "$PID" > /dev/null 2>&1; then
      echo "$scene-$style: läuft" >> "$OUT_DIR/status.txt"
    else
      echo "$scene-$style: ABGESTÜRZT (PID $PID)" >> "$OUT_DIR/status.txt"
    fi
    with_timeout 30 xcrun simctl io "$UDID" screenshot "$OUT_DIR/${scene}-${style}.png" > /dev/null 2>&1 \
      || simulator_hangs "Screenshot"
    echo "$scene-$style"
  done
done

with_timeout 30 xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true

# Absturzberichte der App mitnehmen, gekürzt auf den Anfang mit Ursache und Stack.
for report in ~/Library/Logs/DiagnosticReports/SortedNotes*; do
  if [ -f "$report" ]; then
    head -c 20000 "$report" > "$OUT_DIR/crash-$(basename "$report").txt"
  fi
done

echo "Screenshots in $OUT_DIR:"
ls "$OUT_DIR"
