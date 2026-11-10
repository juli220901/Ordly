immer wenn etwas fertig ist (ein feature oder so automatisch branch in main mergen und den feature branch löschen)

du musst dich nicht um altbestände kümmern da die app nur mit demo daten momentan genutzt wird und deshalb keine unnötigen kompabilitäts sachen gemacht werdne müssen


# Ordly

iOS-Notiz-App (iOS 26, SwiftUI, SwiftData), die Notizen mit Apples
Foundation Models Framework lokal in Kategorien sortiert. Konzept und
Ausbaustufen: `docs/KONZEPT.md`, Feature-Ideen: `docs/FEATURES.md`.
UI-Texte und Doku auf Deutsch.

**Leitprinzip:** Die App bleibt schlicht. Beim Öffnen gibt es nur das leere
Blatt. Jede Zusatzfunktion mit sichtbaren Elementen in der Oberfläche
bekommt einen Fall in `AppFeature` (SortedNotesCore) und damit automatisch
einen Schalter unter Einstellungen → Funktionen. Jede Funktion wird in
`docs/FEATURE-SCHALTER.md` eingetragen und im Code mit `Feature <ID>`
markiert, damit sie sich leicht wieder entfernen lässt.

## Aufbau

- `Packages/SortedNotesCore`: plattformunabhängige Logik (nur Foundation),
  läuft und wird getestet auf Linux. Neue Logik möglichst hier ablegen.
- `App/`: SwiftUI-App. `FoundationModelsClassifier` kapselt das Sprachmodell
  hinter dem Protokoll `NoteClassifier`.
- `Widgets/`: Widget-Erweiterung `OrdlyWidgets`, liest nur die Datei, die
  die App in die App Group schreibt (`WidgetSync`), nie die Datenbank.
- `project.yml`: XcodeGen-Projekt; `SortedNotes.xcodeproj` wird nicht eingecheckt.
  `App/Info.plist` und die `.entitlements` erzeugt XcodeGen aus `project.yml`.
- SwiftData-Modelle bleiben CloudKit-tauglich (iCloud-Sync): jedes Feld mit
  Standardwert oder optional, jede Beziehung optional, kein `.unique`.

## Testen

- Cloud-Sitzungen haben keine lokale Swift-Toolchain. Getestet wird über
  GitHub Actions (`.github/workflows/ci.yml`):
  - `core-tests`: `swift test` für `SortedNotesCore` auf Linux (günstig)
  - `ios`: XcodeGen, Simulator-Build und Screenshots aus dem Demo-Modus
    (`scripts/screenshots.sh`). Screenshots, `build-warnings.txt` und
    `INFO.txt` landen als einzelner Commit auf dem Branch `ci-ergebnisse`
    (`git fetch origin ci-ergebnisse`), weil Artefakt-Downloads aus der
    Cloud-Umgebung blockiert sind.
- Das Repo ist privat: macOS-Minuten zählen zehnfach. Unnötige Pushes
  vermeiden, Änderungen bündeln.
- Das Sprachmodell läuft nicht in der CI. Echte Sortierqualität wird auf
  einem Gerät mit Apple Intelligence getestet.
- Sortierqualität messen auf einem Mac mit macOS 26 und Apple Intelligence:
  `caffeinate -dis swift run --package-path Tools/SortingBenchmark -c release SortingBenchmark [alle|standard] [--pruefset] [--nur <id>] [--lernen <n>] [--vorfilter sortieren|<n>] [--vorfilter-recall]`.
  Eine einzelne Notiz prüfen (beide Antworten der doppelten Prüfung und die
  Import-Entscheidung): `... SortingBenchmark [alle|standard] --text "<Notiz>"`.
  Testnotizen: `SortingTestSet` in SortedNotesCore, `cases` ist das
  Entwicklungsset, `holdout` das Prüfset. Auf das Prüfset nicht optimieren,
  nur am Ende gegenprüfen. Das Tool nutzt per Symlink denselben
  `FoundationModelsClassifier.swift` wie die App. Unterschiede bis etwa 3 %
  sind Rauschen: Das Modell reagiert auf jede Prompt-Änderung mit Verschiebungen.
