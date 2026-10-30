# sortedNotes – Konzept

## Idee

Man öffnet die App und hat sofort ein leeres Blatt vor sich (weiß oder liniert).
Man schreibt einfach los. Sobald man die App schließt, sortiert ein kleines
Sprachmodell **lokal auf dem iPhone** die Notiz in eine passende Kategorie,
zum Beispiel „Einkaufsliste“, „Business-Ideen“ oder „Filme & Serien“.

- Beim ersten Start wählt man aus einer großen Vorauswahl die Kategorien aus,
  die man nutzen möchte.
- Sortiert wird nur in die ausgewählten Kategorien.
- Was nirgends passt, landet in **„Sonstiges“** (immer vorhanden).
- Keine Cloud, keine API: Alles bleibt auf dem Gerät.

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

### Version 2

- [ ] Notizen mit mehreren Themen automatisch aufteilen
  („Milch, Eier und Dune 3 schauen“ → Einkaufsliste + Filme)
- [ ] Pro Kategorie wählbar: Darstellung als Ankreuzliste (z. B. Einkaufsliste)
- [ ] Eigene Kategorien anlegen

### Version 3

- [ ] Pro Kategorie wählbare Textbearbeitung: korrigieren, schön aufbereiten,
      ausformulieren
- [ ] iCloud-Sync zwischen Geräten
- [ ] Widgets, Siri/Kurzbefehle

### Ideen für später

- Englisch und weitere Sprachen
- Plan B ohne Apple Intelligence für ältere iPhones (Ähnlichkeitsvergleich
  mit dem NaturalLanguage-Framework)
- Suche über alle Notizen
