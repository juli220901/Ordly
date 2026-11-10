# Ordly – Konzept

## Idee

Man öffnet die App und hat sofort ein leeres Blatt vor sich (weiß oder liniert).
Man schreibt einfach los. Sobald man die App schließt, sortiert ein kleines
Sprachmodell **lokal auf dem iPhone** die Notiz in eine passende Kategorie,
zum Beispiel „Einkaufsliste“, „Ideen & Projekte“ oder „Filme & Serien“.

- Beim ersten Start wählt man aus einer großen Vorauswahl die Kategorien aus,
  die man nutzen möchte.
- Sortiert wird nur in die ausgewählten Kategorien.
- Was nirgends passt, landet in **„Sonstiges“** (immer vorhanden).
- Keine Cloud, keine API: Alles bleibt auf dem Gerät.

## Leitprinzip

**Die App bleibt schlicht.** Beim Öffnen gibt es immer nur das leere Blatt.
Jede Zusatzfunktion lässt sich in den Einstellungen einzeln an- und
ausschalten. Alle gesammelten Feature-Ideen mit Einschätzung stehen in
[FEATURES.md](FEATURES.md).

## Technische Entscheidungen

| Thema | Entscheidung |
| --- | --- |
| Plattform | iPhone, ab iOS 26 |
| Oberfläche | SwiftUI (Editor als `UITextView` für die Linien) |
| Speicherung | SwiftData, lokal |
| Sprachmodell | Apples **Foundation Models Framework** (Apple Intelligence, on-device) |
| Geräte | ab iPhone 15 Pro (Voraussetzung für Apple Intelligence) |
| Sprache | Deutsch |
| Projekt | XcodeGen (`project.yml`), App-Logik als Swift Package `SortedNotesCore` |

### Sortieren beim Schließen

iOS gibt einer App nach dem Schließen nur wenige Sekunden Rechenzeit. Deshalb:

1. Beim Schließen wird der Text sofort als *unsortierte* Notiz gespeichert.
2. Danach wird versucht, sie im Hintergrund einzusortieren.
3. Was dabei nicht fertig wird (oder wenn das Modell gerade nicht verfügbar
   ist), wird beim nächsten Öffnen nachgeholt. Es geht nie etwas verloren.

Zusätzlich gibt es im Editor einen Knopf „Einsortieren“, um sofort zu sortieren.

### Wie das Modell sortiert

Das Modell bekommt die Liste der ausgewählten Kategorien (mit kurzer
Beschreibung) und die Notiz. Über *guided generation* darf es nur mit einer
der erlaubten Kategorie-IDs antworten. Unbekannte Antworten oder Fehler
landen in „Sonstiges“.

## Ausbaustufen

### Version 1 (MVP)

- [x] Beim Start leeres Notizfeld, wahlweise weiß oder liniert
- [x] Onboarding mit großer Kategorie-Auswahl, „Sonstiges“ immer dabei
- [x] Automatisches Sortieren beim Schließen, Nachholen beim nächsten Öffnen
- [x] Übersicht der Kategorien mit ihren Notizen
- [x] Notizen bearbeiten, verschieben, löschen
- [x] Lokale Speicherung mit SwiftData

Die IDs verweisen auf [FEATURES.md](FEATURES.md).

### Version 2 – Kontrolle und Einstellungen

- [x] Einstellungsbereich „Funktionen“ zum An- und Ausschalten
- [x] F6 Manuelles Sortieren mit Favoritenleiste (+ Schalter „Automatisch sortieren“)
- [x] F4 Eigene Kategorien
- [x] F1 Einstellungen pro Kategorie, Ankreuzlisten
- [x] F9 Auf das Nötigste kürzen (pro Kategorie, zusammen mit F1)
- [x] I1 Notizen mit mehreren Themen aufteilen
- [x] I2 Lernen aus Korrekturen
- [x] I4 Suche
- [x] I5 Papierkorb (Wiederherstellen statt Rückgängig)

### Version 3 – Mehr KI

- [x] F2 Textbearbeitung pro Kategorie (korrigieren, ausformulieren)
- [x] F5 Rückfrage bei Unsicherheit (Schalter `askWhenUnsure`)
- [ ] F5 Live-Klassifikation während des Schreibens
- [ ] F8 Bilder in Notizen (mit Texterkennung fürs Sortieren)

### Version 4 – Alltag

Alle mit Schalter, Übersicht in [FEATURE-SCHALTER.md](FEATURE-SCHALTER.md).

- [x] I17 „Ändern“ in der Rückmeldung
- [x] I18 Verarbeitungsprotokoll
- [x] I19 Gleiche Einträge zusammenfassen, I20 Abteilungen
- [x] I21 Neue Kategorien vorschlagen
- [x] I22 Wiedervorlage, I23 Fristen
- [x] I24 Ähnliche Notizen, I25 Kategorien sperren, I26 Anheften
- [x] I28 Einführung

### Version 5 – Anbindungen

- [x] F7 Kalender
- [ ] I3 Erinnerungen
- [ ] I6 Widgets, I7 Siri/Kurzbefehle, I8 Teilen-Menü
- [ ] I12 iCloud-Sync

Weitere Ideen ohne feste Version: siehe [FEATURES.md](FEATURES.md).
