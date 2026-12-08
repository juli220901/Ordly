# Ordly

**Einfach losschreiben, die App sortiert.**
Eine iOS-Notiz-App ohne Ordner und Tags: Beim Schließen sortiert Apples
On-Device-Sprachmodell jede Notiz automatisch in die passende Kategorie.
Keine Cloud, kein Account, alles bleibt auf dem iPhone.

[![CI](https://github.com/juli220901/sortedNotes/actions/workflows/ci.yml/badge.svg)](https://github.com/juli220901/sortedNotes/actions/workflows/ci.yml)
![iOS 26](https://img.shields.io/badge/iOS-26-black?logo=apple)
![Swift](https://img.shields.io/badge/Swift-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-SwiftData-0A84FF)
![Lizenz: MIT](https://img.shields.io/badge/Lizenz-MIT-green)

<p align="center">
  <img src="docs/images/demo.gif" width="260" alt="Demo: Notiz schreiben, App schließen, Notiz ist einsortiert">
</p>

<p align="center">
  <img src="docs/images/onboarding.png" width="200" alt="Kategorien beim ersten Start auswählen">
  <img src="docs/images/kategorien.png" width="200" alt="Kategorien mit KI-Vorschlag für eine neue Kategorie">
  <img src="docs/images/einkaufsliste-dunkel.png" width="200" alt="Einkaufsliste nach Abteilungen gruppiert, Dunkelmodus">
  <img src="docs/images/todos.png" width="200" alt="To-dos mit automatisch erkannten Fristen">
</p>

## Die Idee

Man öffnet die App und hat sofort ein leeres Blatt vor sich. Man schreibt einfach
los. Sobald man die App schließt, ordnet ein Sprachmodell **lokal auf dem Gerät**
die Notiz einer Kategorie zu, etwa „Einkaufsliste“, „Ideen & Projekte“ oder
„Filme & Serien“. Was nirgends passt, landet in „Sonstiges“.

**Leitprinzip:** Die App bleibt schlicht. Jede Zusatzfunktion lässt sich unter
Einstellungen → Funktionen einzeln an- und ausschalten.

## Funktionen

- **Automatisches Sortieren** in 35 vordefinierte oder eigene Kategorien, ohne Training
- **Notizen aufteilen:** „Milch kaufen, Zahnarzt anrufen“ landet in zwei Kategorien
- **Kategorie-Vorschläge:** Die App schlägt neue Kategorien vor, wenn sich Notizen häufen
- **Intelligente Listen:** Einkaufslisten nach Supermarkt-Abteilungen gruppiert, doppelte Einträge zusammengefasst
- **Termine und Fristen erkennen** und mit einem Tipp in den Kalender oder in Erinnerungen übernehmen
- **Fotos in Notizen**, deren Inhalt beim Sortieren mit ausgewertet wird
- **Import aus Apple Notizen** über eine Kurzbefehl-Aktion
- Widgets, Suche, Archiv, Papierkorb, Wiedervorlage, Link-Vorschau
- **Gesperrte Kategorien** mit Face ID, z. B. für Passwörter
- Optional: iCloud-Sync zwischen Geräten

Alle 37 Funktionen mit Schalter sind in [docs/FEATURE-SCHALTER.md](docs/FEATURE-SCHALTER.md) dokumentiert.

## So funktioniert das Sortieren

```mermaid
flowchart LR
    A[Notiz] --> B[NoteProcessor<br/>aufteilen, Fotos, Termine]
    B --> C[NoteSorter]
    C --> D{{NoteClassifier}}
    D --> E[Foundation Models<br/>on-device]
    E --> C
    C --> F[Kategorie<br/>oder Sonstiges]
```

- Das Modell bekommt bei jedem Aufruf die aktiven Kategorien samt Kurzbeschreibung
  übergeben. Deshalb funktionieren auch eigene Kategorien ohne Training.
- Das Sprachmodell steckt hinter dem Protokoll `NoteClassifier`. Die Sortierlogik
  lässt sich so ohne Modell testen.
- **Messbar statt nach Gefühl:** `Tools/SortingBenchmark` prüft den Prompt gegen ein
  Entwicklungsset aus 217 realistischen Schnellnotizen (kurz, klein geschrieben, mit
  Tippfehlern) plus ein getrenntes Prüfset mit 108 Notizen. Über alle Kategorien sortiert das
  Modell **77 %** der Notizen auf Anhieb richtig; mit der optionalen Rückfrage bei
  Unsicherheit wären es **86 %**.

## Technik

| Bereich | Umsetzung |
| --- | --- |
| Oberfläche | SwiftUI, Editor als `UITextView` mit Linien und Listen |
| Daten | SwiftData, CloudKit-tauglich |
| Sprachmodell | Apple **Foundation Models Framework** (Apple Intelligence, on-device) |
| Integrationen | WidgetKit, App Intents, EventKit, Vision, LocalAuthentication |
| Projekt | XcodeGen (`project.yml`), kein eingechecktes `.xcodeproj` |
| Tests | 156 Tests in `SortedNotesCore`, laufen auch auf Linux |
| CI | GitHub Actions: Tests auf Linux, iOS-Build und automatische Screenshots auf macOS |

### Aufbau

| Ordner | Inhalt |
| --- | --- |
| `App/` | iOS-App (SwiftUI, SwiftData, Foundation Models) |
| `Widgets/` | Widget-Erweiterung, liest nur einen Snapshot aus der App Group |
| `Packages/SortedNotesCore/` | Plattformunabhängige Logik: Kategorien, Prompt, Sortierung, Tests |
| `Tools/SortingBenchmark/` | Misst die Sortierqualität des Prompts |
| `scripts/` | Hilfsskripte, z. B. Screenshots im Simulator |
| `docs/` | [Konzept](docs/KONZEPT.md), [Feature-Ideen](docs/FEATURES.md), [Feature-Schalter](docs/FEATURE-SCHALTER.md) |

## Selbst ausprobieren

**Voraussetzungen:** Mac mit Apple-Chip, macOS 26, Xcode 26 und
[XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).
Zum Sortieren braucht es ein iPhone ab 15 Pro mit Apple Intelligence, oder den
Simulator auf einem Mac mit Apple Intelligence.

```bash
xcodegen generate
open SortedNotes.xcodeproj
```

Für ein echtes iPhone in Xcode unter *Signing & Capabilities* das eigene Team
auswählen. Nach jedem `git pull` mit neuen Dateien einmal `xcodegen generate` ausführen.

Tests der Kernlogik (auch ohne Xcode, z. B. auf Linux):

```bash
cd Packages/SortedNotesCore && swift test
```

### Demo-Modus

Mit dem Startargument `-demo <szene>` startet die App mit Beispieldaten in einem
temporären Speicher, z. B. `onboarding`, `editor`, `categories`, `einkauf`,
`settings`, `papierkorb` oder `stil`. Die CI erzeugt damit bei jedem Push
Screenshots aller Szenen.

Lokal geht das mit einem Befehl (baut die App und legt die Bilder in `screenshots/` ab):

```bash
scripts/local-screenshots.sh                                  # alle Szenen
SCENES="onboarding categories" scripts/local-screenshots.sh   # nur diese
```

## Lizenz

[MIT](LICENSE)
