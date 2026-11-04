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
**Status: umgesetzt (Version 2).**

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
**Status: umgesetzt (Version 3).**

Umsetzung nach dem ersten Test:
- „Rechtschreibung korrigieren“ ist ein eigener Schalter pro Kategorie und
  lässt sich mit Original, Kürzen und Ankreuzliste kombinieren.
- „Ausformuliert“ hat Stile: *Strukturiert* (Titel, Kernsatz, Stichpunkte),
  *Fließtext*, *Stichpunkte*, *Kurz & knapp*.
- Einleitungen wie „Ich habe eine Business-Idee, und zwar …“ fallen weg.
- Das Modell liefert Titel, Text und Stichpunkte als feste Felder; das Format
  setzt die App zusammen.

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
**Status: umgesetzt (Version 2).**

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
**Status: umgesetzt (Version 2).**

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

### F8 – Bilder in Notizen
Fotos aus der Mediathek, Kamera oder Zwischenablage an eine Notiz hängen,
z. B. ein Foto vom Buchcover, einem Rezept oder einem Weinetikett.

- **Umsetzbarkeit:** gut, mit einer Einschränkung beim Sortieren
- **Aufwand:** mittel bis groß
- **Einschätzung:** Bilder speichern und anzeigen ist Standard (SwiftData
  mit externer Speicherung). Für die Oberfläche empfehle ich eine
  **Bilderleiste unter dem Text** statt Bildern mitten im Text: Das ist
  deutlich einfacher und bleibt schlicht.
  **Einschränkung:** Apples Sprachmodell versteht nur Text, keine Bilder.
  Für das Sortieren liest die App deshalb vorher mit Apples
  Vision-Framework aus dem Bild aus, was sie kann: Text im Bild (Buchtitel,
  Rezept, Plakat) und grobe Bildinhalte (z. B. „Essen“, „Pflanze“). Das
  bekommt das Modell zusammen mit dem Notiztext. Bilder mit Text werden so
  gut sortiert, reine Fotos ohne Text eher grob, im Zweifel landen sie in
  „Sonstiges“.
- Eigener Schalter unter „Funktionen“ (Bild-Knopf im Editor).

### F9 – Auf das Nötigste kürzen, pro Kategorie
**Status: umgesetzt (Version 2).**

Pro Kategorie einstellbar: Statt des ganzen Satzes wird nur das Wesentliche
gespeichert.

- „Ich muss noch Milch und zwei Packungen Eier kaufen“ → Einkaufsliste:
  *Milch*, *2 Packungen Eier*
- „Unbedingt mal Dune Teil 3 anschauen“ → Filme: *Dune Teil 3*

- **Umsetzbarkeit:** sehr gut
- **Aufwand:** klein bis mittel (sobald es Einstellungen pro Kategorie gibt, F1)
- **Einschätzung:** Eine der Stärken des On-Device-Modells: Mit *guided
  generation* gibt es direkt eine saubere Liste von Einträgen zurück.
  Mengen und wichtige Details (Marke, Größe) bleiben erhalten. Hängt eng mit
  F1 (Ankreuzlisten) und I1 (Notizen aufteilen) zusammen: Alle drei laufen im
  selben Schritt nach dem Sortieren. Der **Originalsatz bleibt gespeichert**
  und ist mit einem Tipp sichtbar, falls beim Kürzen etwas verloren ging.
- Einstellung pro Kategorie, wie F2: *Original*, *korrigiert*,
  *ausformuliert*, *auf das Nötigste gekürzt*.

---

## Zusätzliche Ideen

| ID | Idee | Aufwand | Kurz-Einschätzung |
| --- | --- | --- | --- |
| I1 | ✅ **Notizen mit mehreren Themen aufteilen** („Milch und Dune 3 schauen“ → Einkaufsliste + Filme) | mittel | War schon für Version 2 geplant, gute Ergänzung zu F1 |
| I2 | ✅ **Lernen aus Korrekturen:** Verschiebt man eine Notiz manuell, wird sie als Beispiel in künftige Prompts aufgenommen | klein | Günstig und verbessert die Sortierung spürbar, ganz ohne Training |
| I3 | **Erinnerungen-App:** To-dos und Einkaufsliste nach Erinnerungen übernehmen | mittel | Gleiche Technik wie F7 |
| I4 | ✅ **Suche** über alle Notizen | klein | Einfach, wird mit vielen Notizen wichtig |
| I5 | ✅ **Rückgängig / Papierkorb** für gelöschte und verschobene Notizen | klein | Gibt Sicherheit, falls etwas falsch sortiert wurde |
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

## Weitere Ideen (nach Version 3)

Umgesetzt in Version 4, alle mit eigenem Schalter, siehe [FEATURE-SCHALTER.md](FEATURE-SCHALTER.md).
I27 ist offen, weil es iCloud-Sync und einen bezahlten Developer-Account braucht.

| ID | Idee | Aufwand | Kurz-Einschätzung |
| --- | --- | --- | --- |
| I17 | ✅ **„Ändern“ in der Rückmeldung:** Im Hinweis „Einsortiert in Filme“ direkt eine andere Kategorie wählen | klein | Schnellste Korrektur, füttert I2 (Lernen aus Korrekturen) |
| I18 | ✅ **Verarbeitungsprotokoll** (Entwickleroption): Original, Kategorie und Ergebnis der letzten Notizen ansehen | klein | Hilft sehr beim Feintuning der Prompts am Gerät |
| I19 | ✅ **Einkaufsliste zusammenführen:** doppelte Einträge erkennen („Milch“ zweimal → „Milch ×2“) | klein | War bei F1 schon angedacht |
| I20 | ✅ **Einkaufsliste nach Abteilungen gruppieren** (Obst & Gemüse, Kühlregal, Drogerie …) | mittel | Modell ordnet Einträge zu, spart Wege im Laden |
| I21 | ✅ **Neue Kategorie vorschlagen:** Landen viele ähnliche Notizen in „Sonstiges“, schlägt die App eine passende Kategorie vor | mittel | Hält „Sonstiges“ klein, ohne dass man selbst planen muss |
| I22 | ✅ **Wiedervorlage:** Notiz zu einem Zeitpunkt erneut anzeigen („in 3 Tagen“, „Samstag“) per Mitteilung | mittel | Einfacher als Kalender (F7), ganz lokal |
| I23 | ✅ **Fristen in To-dos erkennen** und anzeigen („bis Freitag“), überfällige oben | mittel | Teil der Vorarbeit für F7 |
| I24 | ✅ **Doppelte Ideen erkennen:** Ähnliche Notizen in einer Kategorie zum Zusammenführen anbieten | mittel | Besonders für Business- und Projektideen |
| I25 | ✅ **Kategorie sperren** mit Face ID (z. B. Tagebuch, Finanzen) | klein | Privatsphäre, passt zu „alles lokal“ |
| I26 | ✅ **Notizen anheften** innerhalb einer Kategorie | klein | Wichtiges bleibt oben |
| I27 | **Gemeinsame Liste** (z. B. Einkaufsliste mit Partner) über iCloud-Freigabe | groß | Braucht I12 (iCloud-Sync) |
| I28 | ✅ **Kurze Einführung beim ersten Start:** eine Beispielnotiz, die sich vor den Augen einsortiert | klein | Erklärt das Konzept ohne Text |
