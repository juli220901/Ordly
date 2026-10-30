# sortedNotes

Einfach losschreiben, die App sortiert. Notizen werden beim Schließen der App
von Apples On-Device-Sprachmodell automatisch in Kategorien einsortiert.

Das Konzept und die Ausbaustufen stehen in [docs/KONZEPT.md](docs/KONZEPT.md).

## Voraussetzungen

- Mac mit Apple-Chip, macOS 26, Xcode 26
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`
- Zum Sortieren: iPhone ab 15 Pro mit eingeschaltetem Apple Intelligence
  (oder der Simulator auf einem Mac mit Apple Intelligence)

## Projekt öffnen

Das Xcode-Projekt wird aus `project.yml` erzeugt und nicht eingecheckt:

```bash
xcodegen generate
open SortedNotes.xcodeproj
```

Für dein iPhone in Xcode unter *Signing & Capabilities* dein Team auswählen.
Nach jedem `git pull` mit neuen Dateien einmal `xcodegen generate` ausführen.

## Aufbau

| Ordner | Inhalt |
| --- | --- |
| `App/` | iOS-App (SwiftUI, SwiftData, Foundation Models) |
| `Packages/SortedNotesCore/` | Plattformunabhängige Logik: Kategorien, Prompt, Sortierung, Tests |
| `scripts/` | Hilfsskripte, z. B. Screenshots im Simulator |
| `.github/workflows/` | CI: Tests auf Linux, iOS-Build und Screenshots auf macOS |

## Demo-Modus

Mit dem Startargument `-demo <szene>` startet die App mit Beispieldaten in
einem temporären Speicher (`onboarding`, `editor`, `categories`, `einkauf`, `settings`, `kategorien`, `favoriten`, `papierkorb`, `stil`).
Die CI nutzt das für Screenshots.
