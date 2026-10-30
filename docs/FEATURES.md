# sortedNotes – Feature-Liste

Gesammelte Ideen für spätere Versionen, mit Einschätzung von Aufwand und
Umsetzbarkeit. Die Reihenfolge der Umsetzung steht in [KONZEPT.md](KONZEPT.md).

## Leitprinzip

**Die App bleibt schlicht.** Beim Öffnen gibt es immer nur das leere Blatt.
Jede Zusatzfunktion, die man in der Oberfläche sieht, ist in den
Einstellungen unter „Funktionen“ einzeln **an- und ausschaltbar**
(umgesetzt über `AppFeature`). Neue Funktionen sind standardmäßig aus, außer
sie stören den einfachen Ablauf nicht.

**Aufwand:** klein (wenige Stunden), mittel (1–2 Tage), groß (mehrere Tage).
Gemeint ist der Aufwand für die Umsetzung inklusive Testen am Gerät.

---

## Vom Nutzer gewünscht

### F1 – Einstellungen pro Kategorie: Darstellung als Ankreuzliste
Für jede Kategorie einstellbar, wie die Notizen dargestellt werden, z. B. als
Liste mit Checkboxen (Einkaufsliste, To-dos).

- **Umsetzbarkeit:** gut
- **Aufwand:** mittel
- **Einschätzung:** Notizen werden in Einträge zerlegt: zuerst einfach nach
  Zeilen und Kommas, bei Bedarf mit Hilfe des Modells („Milch Eier Brot“ →
  drei Einträge). Abgehakte Einträge wandern nach unten und lassen sich
  gesammelt löschen. Gleiche Einträge (z. B. zweimal „Milch“) können
  zusammengeführt werden.
- Die Einstellungen pro Kategorie sind die Grundlage für F2.

### F2 – Textbearbeitung pro Kategorie: korrigieren oder ausformulieren
Pro Kategorie wählbar: *aus*, *nur Rechtschreibung/Grammatik korrigieren* oder
*schön ausformulieren*.

- **Umsetzbarkeit:** gut, mit Einschränkungen
- **Aufwand:** mittel
- **Einschätzung:** Das Korrigieren kann das On-Device-Modell gut.
  Beim Ausformulieren ist das kleine Modell brauchbar, aber nicht auf dem
  Niveau großer Cloud-Modelle. Wichtig: Der **Originaltext bleibt immer
  gespeichert** und man kann jederzeit zurückwechseln. Läuft im Anschluss an
  das Sortieren und braucht pro Notiz ein paar Sekunden.

### F3 – Button zum Sortieren vor dem Schließen
- **Status: erledigt (MVP).** Der Knopf „Einsortieren“ oben rechts im Editor
  sortiert die Notiz sofort.

### F4 – Eigene Kategorien
Eigene Kategorien mit Name und Symbol anlegen.

- **Umsetzbarkeit:** sehr gut
- **Aufwand:** klein bis mittel
- **Einschätzung:** Das Modell bekommt die Kategorien bei jeder Sortierung
  frisch übergeben, eigene Kategorien funktionieren deshalb ohne Training.
  Damit die Zuordnung gut klappt, braucht jede Kategorie eine kurze
  Beschreibung („Wofür ist die Kategorie?“). Die kann man selbst eingeben
  oder vom Modell vorschlagen lassen.

### F5 – Live-Klassifikation mit Rückfrage bei Unsicherheit
Schon während des Schreibens wird klassifiziert. Ist sich das Modell unsicher,
werden die zwei wahrscheinlichsten Kategorien angezeigt und man tippt die
richtige an.

- **Umsetzbarkeit:** machbar, mit Einschränkungen
- **Aufwand:** mittel bis groß
- **Einschätzung:** Live geht gut: nach ~1–2 Sekunden Tipp-Pause eine
  Anfrage, das Ergebnis erscheint als kleiner Vorschlag über der Tastatur
  („→ Einkaufsliste“).
  **Einschränkung:** Apples Modell liefert keine echten
  Wahrscheinlichkeiten. Die Unsicherheit muss man anders schätzen, z. B.
  indem das Modell eine Rangfolge mit Selbsteinschätzung zurückgibt oder
  mehrfach gefragt wird, ob die Antwort stabil bleibt. Das funktioniert,
  braucht aber Feintuning am Gerät.
- Passt gut mit F6 zusammen: Der Vorschlag kann einfach der erste Button der
  Kategorie-Leiste sein.

### F6 – Manuelles Sortieren mit Favoritenleiste
Zusätzlich oder statt der KI: Nach dem Schreiben tippt man direkt auf eine
Kategorie. Dafür gibt es eine selbst zusammengestellte Leiste mit häufig
genutzten Kategorien über der Tastatur.

- **Umsetzbarkeit:** sehr gut
- **Aufwand:** klein bis mittel
- **Einschätzung:** Einfach umzusetzen und funktioniert auf jedem iPhone,
  auch ohne Apple Intelligence. Einstellbar: *automatisch (KI)*, *manuell*
  oder *beides* (KI sortiert, außer man hat selbst eine Kategorie angetippt).
  Die „plain“-Version ohne KI bleibt so jederzeit möglich.

### F7 – Kalender-Anbindung
Notizen wie „Zahnarzt Dienstag 14 Uhr“ als Termin in den Kalender eintragen.

- **Umsetzbarkeit:** gut
- **Aufwand:** mittel
- **Einschätzung:** Mit Apples EventKit und dem Sprachmodell (Datum, Uhrzeit,
  Titel als strukturierte Ausgabe). Sicherer Ablauf: Die App **schlägt den
  Termin vor**, und man bestätigt mit einem Tipp. Das Modell vertut sich
  manchmal bei relativen Angaben wie „übermorgen“, die Datumsberechnung
  macht deshalb der Code. Braucht die Kalender-Berechtigung.
- Gleiches Prinzip für die **Erinnerungen-App** (To-dos, Einkaufsliste),
  siehe I3.

---

## Zusätzliche Ideen

| ID | Idee | Aufwand | Kurz-Einschätzung |
| --- | --- | --- | --- |
| I1 | **Notizen mit mehreren Themen aufteilen** („Milch und Dune 3 schauen“ → Einkaufsliste + Filme) | mittel | War schon für Version 2 geplant, gute Ergänzung zu F1 |
| I2 | **Lernen aus Korrekturen:** Verschiebt man eine Notiz manuell, wird sie als Beispiel in künftige Prompts aufgenommen | klein | Günstig und verbessert die Sortierung spürbar, ganz ohne Training |
| I3 | **Erinnerungen-App:** To-dos und Einkaufsliste nach Erinnerungen übernehmen | mittel | Gleiche Technik wie F7 |
| I4 | **Suche** über alle Notizen | klein | Einfach, wird mit vielen Notizen wichtig |
| I5 | **Rückgängig / Papierkorb** für gelöschte und verschobene Notizen | klein | Gibt Sicherheit, falls etwas falsch sortiert wurde |
| I6 | **Widget und Sperrbildschirm:** Schnellnotiz mit einem Tipp, Anzeige der Einkaufsliste | mittel | Passt zum „schnell aufschreiben“-Gedanken |
| I7 | **Siri, Kurzbefehle und Action-Button:** „Notiere: …“ | mittel | Notizen ohne App zu öffnen |
| I8 | **Teilen-Menü:** Links, Texte und Bilder aus anderen Apps an sortedNotes schicken | mittel | z. B. Rezept-Link aus Safari → Rezepte |
| I9 | **Diktieren:** Notiz per Sprache | klein | iOS-Diktat geht schon; eigener Mikrofon-Knopf wäre bequemer |
| I10 | **Links aufbereiten:** Titel und Vorschaubild einer Webseite anzeigen | klein | Für „Links & Apps“, „Rezepte“ |
| I11 | **Archiv statt Löschen** für erledigte Notizen | klein | Kategorien bleiben übersichtlich |
| I12 | **iCloud-Sync** zwischen iPhone, iPad und Mac | mittel | Mit SwiftData + CloudKit gut machbar |
| I13 | **Export** (Text/Markdown, Teilen einer Kategorie) | klein | z. B. Einkaufsliste an Partner schicken |
| I14 | **Englisch und weitere Sprachen** | mittel | Texte übersetzen, Prompt mehrsprachig |
| I15 | **Plan B für ältere iPhones** ohne Apple Intelligence (Ähnlichkeitsvergleich mit NaturalLanguage) | mittel | Mit F6 (manuell) zum Teil schon abgedeckt |
| I16 | **Apple Watch:** Notiz diktieren, Einkaufsliste abhaken | groß | Später, wenn der Rest steht |
