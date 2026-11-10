# Ordly – Feature-Liste

Alle Funktionen und Ideen mit Status, Aufwand und Einschätzung. Die Reihenfolge
der Umsetzung steht in [KONZEPT.md](KONZEPT.md), die Schalter in der App in
[FEATURE-SCHALTER.md](FEATURE-SCHALTER.md).

**Stand:** 9. November 2026 · ✅ = in der App · ⬜ = noch nicht umgesetzt

## Auf einen Blick

### ✅ Schon in der App

| ID | Funktion | Seit | Schalter |
| --- | --- | --- | --- |
| F3 | Einsortieren-Knopf im Editor | MVP | `sortButton` |
| F1 | Ankreuzlisten pro Kategorie | Version 2 | pro Kategorie |
| F4 | Eigene Kategorien | Version 2 | – |
| F6 | Manuelles Sortieren mit Favoritenleiste | Version 2 | `automaticSorting`, `favoritesBar` |
| F9 | Auf das Nötigste kürzen | Version 2 | pro Kategorie |
| I1 | Notizen mit mehreren Themen aufteilen | Version 2 | `splitNotes` |
| I2 | Lernen aus Korrekturen | Version 2 | läuft immer |
| I4 | Suche | Version 2 | `search` |
| I5 | Papierkorb | Version 2 | `trash` |
| F2 | Textbearbeitung: korrigieren, ausformulieren | Version 3 | pro Kategorie |
| I17 | „Ändern“ in der Rückmeldung | Version 4 | `quickChange` |
| I18 | Verarbeitungsprotokoll | Version 4 | `processingLog` |
| I19 | Gleiche Einträge zusammenfassen | Version 4 | `mergeDuplicates` |
| I20 | Einkaufsliste nach Abteilungen | Version 4 | `aisleGrouping` |
| I21 | Neue Kategorien vorschlagen | Version 4 | `categorySuggestions` |
| I22 | Wiedervorlage per Mitteilung | Version 4 | `reminders` |
| I23 | Fristen erkennen | Version 4 | `deadlines` |
| I24 | Ähnliche Notizen erkennen | Version 4 | `similarNotes` |
| I25 | Kategorien mit Face ID sperren | Version 4 | `categoryLock` |
| I26 | Notizen anheften | Version 4 | `pinning` |
| I28 | Einführung beim ersten Start | Version 4 | `introduction` |
| I29 | Alle Notizen | Version 5 | `allNotes` |
| I30 | Neue Notiz aus den Listen | Version 5 | `newNoteButton` |
| I31 | Import aus Apple Notizen | Version 5 | `importNotes` |
| I32 | Kategorien in der Übersicht verwalten | Version 5 | `manageCategories` |
| I33 | Sonstiges neu sortieren | Version 5 | `resortOther` |
| I34 | Alle Daten löschen | Version 5 | – (immer da) |
| I35 | Vorschläge in Sonstiges | Version 5 | `otherSuggestions` |
| I36 | Alle Notizen neu sortieren | Version 5 | `resortAll` |
| I37 | Kategorien anordnen | Version 5 | `arrangeCategories` |
| I38 | ✅ | **Funktionen-Tour:** ganz oben in den Einstellungen, stellt alle Funktionen in elf Stationen mit kleinen Animationen vor; ausgeschaltete Funktionen lassen sich direkt einschalten | klein | Ein Test sorgt dafür, dass neue Funktionen in der Tour landen |
| I39 | ✅ | **Listen im Editor wie in Apple Notizen:** Checklisten mit antippbaren Kreisen, Aufzählung, Strichliste, nummerierte Liste, Ein- und Ausrücken über eine Leiste über der Tastatur; Return setzt die Liste fort, leerer Eintrag beendet sie, „-“, „*“ und „[]“ mit Leerzeichen beginnen eine. Listen aus Apple Notizen werden beim Import umgewandelt, früher importierte Notizen einmalig | mittel | Text bleibt reiner Text (`○`/`●`, `•`, `–`, `1.`), damit iCloud, Sprachmodell und Widgets unverändert funktionieren |
| F7 | Termine in den Kalender | Version 5 | `calendarEvents` |
| F8 | Fotos in Notizen | Version 5 | `images` |
| I3 | An Erinnerungen übergeben | Version 5 | `remindersApp` |
| I6 | Widgets für Home- und Sperrbildschirm | Version 5 | `widgets` |
| I10 | Link-Vorschau | Version 5 | `linkPreviews` |
| I11 | Archiv statt Löschen | Version 5 | `archive` |
| I12 | iCloud-Sync | Version 5 | `iCloudSync` |
| F5 | Rückfrage bei Unsicherheit (ohne Live-Teil) | Version 6 | `askWhenUnsure` |

### ⬜ Noch nicht umgesetzt

| ID | Funktion | Geplant | Aufwand |
| --- | --- | --- | --- |
| F5 | Live-Klassifikation während des Schreibens (Rückfrage ist da) | offen | mittel |
| I7 | Siri, Kurzbefehle, Action-Button | Version 5 | mittel |
| I8 | Teilen-Menü | Version 5 | mittel |
| I9 | Eigener Diktier-Knopf | offen | klein |
| I13 | Export und Teilen einer Kategorie | offen | klein |
| I14 | Englisch und weitere Sprachen | offen | mittel |
| I15 | Plan B für ältere iPhones | offen | mittel |
| I16 | Apple Watch | offen | groß |
| I27 | Gemeinsame Liste | offen, I12 ist jetzt da | groß |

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
**Status: ✅ umgesetzt (Version 2).**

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
**Status: ✅ umgesetzt (Version 3).**

Umsetzung nach dem ersten Test:
- „Rechtschreibung korrigieren“ ist ein eigener Schalter pro Kategorie und
  lässt sich mit Original, Kürzen und Ankreuzliste kombinieren.
- „Ausformuliert“ hat Stile: *Fließtext*, *Stichpunkte*, *Kurz & knapp*.
  Den Stil „Strukturiert“ gibt es nicht mehr, er lieferte schlechte Ergebnisse.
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
**Status: ✅ umgesetzt (MVP).**

Der Knopf „Einsortieren“ oben rechts im Editor sortiert die Notiz sofort.

### F4 – Eigene Kategorien
**Status: ✅ umgesetzt (Version 2).**

Eigene Kategorien mit Name und Symbol anlegen.

- **Umsetzbarkeit:** sehr gut
- **Aufwand:** klein bis mittel
- **Einschätzung:** Das Modell bekommt die Kategorien bei jeder Sortierung
  frisch übergeben, eigene Kategorien funktionieren deshalb ohne Training.
  Damit die Zuordnung gut klappt, braucht jede Kategorie eine kurze
  Beschreibung („Wofür ist die Kategorie?“). Die kann man selbst eingeben
  oder vom Modell vorschlagen lassen.

### F5 – Live-Klassifikation mit Rückfrage bei Unsicherheit
**Status: Rückfrage ✅ umgesetzt (Version 6), Schalter `askWhenUnsure`, standardmäßig aus.
Live-Klassifikation während des Schreibens ⬜ noch offen.**

**Umsetzung der Rückfrage:** Das Modell wird ein zweites Mal mit umgekehrter
Reihenfolge der Kategorien gefragt. Weicht die Antwort ab, zeigt der Hinweis
nach dem Sortieren „Oder …?“. Gemessen mit `Tools/SortingBenchmark --rueckfrage`
(alle Kategorien, Entwicklungsset): Die Hauptwahl bleibt bei 77 %, mit Rückfrage
wären 86 % richtig. Nachgefragt wird bei 39 % der Notizen, gut die Hälfte davon
unnötig. Das Modell selbst eine Alternative nennen zu lassen, war unbrauchbar
(3 von 55 Fehlern abgefangen, Hauptwahl sank auf 73 %). Nachteil: Sortieren
dauert doppelt so lange.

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
**Status: ✅ umgesetzt (Version 2).**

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
**Status: ✅ umgesetzt (Version 5).** Schalter `calendarEvents` („Termine in den Kalender“).

Notizen wie „Zahnarzt Dienstag 14 Uhr“ als Termin in den Kalender eintragen.

So funktioniert es:
- Die App erkennt in einer Notiz ein **Datum und eine Uhrzeit**, z. B.
  „Dienstag 14 Uhr“, „morgen um 9:30“, „12.11. von 19 bis 21 Uhr“. Datum und
  Uhrzeit rechnet der Code aus, nicht das Sprachmodell (`AppointmentDetector`,
  baut auf dem Fristen-Erkenner aus I23 auf). „Um 3“ wird zu 15 Uhr, „abends
  um 8“ zu 20 Uhr, „07:30“ bleibt morgens.
- Der **Titel** ist die erste Zeile ohne Datum und Uhrzeit („Zahnarzt“), die
  ganze Notiz steht in den Notizen des Termins. Ohne Endzeit dauert ein
  Termin eine Stunde.
- Nur ein Datum ohne Uhrzeit reicht in der Kategorie „Termine & Erinnerungen“,
  dann wird es ein ganztägiger Termin. In anderen Kategorien nicht, sonst
  wäre jede Frist („bis Freitag“) ein Termin.
- Die App **schlägt den Termin vor** und man bestätigt ihn selbst: in der
  Rückmeldung nach dem Sortieren, unter der geöffneten Notiz und im
  Kontextmenü („In Kalender eintragen“). Vergangene Termine werden nicht
  vorgeschlagen, eingetragene als „Im Kalender“ markiert.
- Eingetragen wird mit Apples Dialog „Neues Ereignis“, in dem man alles noch
  ändern kann. Der Dialog braucht seit iOS 17 **keine Kalender-Berechtigung**:
  Ordly kann den Kalender weder lesen noch selbst etwas eintragen.
- Einstellung **„Termine eintragen“** unter dem Schalter (`CalendarEntryMode`):
  *Vorschlagen* (Knopf im Hinweis), *Dialog direkt öffnen* (Standard: Der
  Dialog erscheint gleich nach dem Sortieren, nach dem Schließen der App beim
  nächsten Öffnen) oder *Automatisch eintragen*. Dafür erlaubt man einmal,
  Termine hinzuzufügen (nur Schreiben, kein Lesen). Der Termin landet im
  Standardkalender, der Hinweis zeigt „Im Kalender: …“ und öffnet beim
  Antippen den Kalender an dem Tag. Rückgängig machen geht nur in der
  Kalender-App, weil Ordly ohne Leserecht eigene Termine nicht wiederfindet.

- **Umsetzbarkeit:** gut
- **Aufwand:** mittel
- **Offen:** Der Titel wird per Regeln gebildet. Bei langen Sätzen könnte ihn
  später das Sprachmodell kürzen. Das gleiche Prinzip für die
  **Erinnerungen-App** ist I3.

### F8 – Bilder in Notizen
**Status: ✅ umgesetzt (Version 5).** Schalter `images` („Fotos in Notizen“).

So funktioniert es:
- Foto-Knopf oben im Editor: aus der Mediathek, mit der Kamera oder aus der
  Zwischenablage. Die Fotos stehen als Leiste über der Tastatur und gehören
  zum Entwurf, bis die Notiz gespeichert wird. Eine Notiz darf auch nur aus
  Fotos bestehen.
- Gespeichert werden die Fotos verkleinert (längste Kante 2048 Pixel, JPEG)
  außerhalb der Datenbank (`NoteImage`, `.externalStorage`).
- Vor dem Sortieren liest Vision Text und grobe Bildinhalte aus
  (`ImageAnalyzer`), daraus baut `ImageContext` den Text fürs Modell.
  Notizen mit Fotos werden nicht aufgeteilt.
- In der Liste zeigt jede Notiz ihr erstes Foto, in der geöffneten Notiz
  steht die Bilderleiste unter dem Text (Antippen = groß, teilen, entfernen).
  In Ankreuzlisten stehen Notizen mit Fotos in einem eigenen Abschnitt.
- Die Suche findet auch Text auf Fotos.

Ursprüngliche Einschätzung:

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
**Status: ✅ umgesetzt (Version 2).**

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

| ID | Status | Idee | Aufwand | Kurz-Einschätzung |
| --- | --- | --- | --- | --- |
| I1 | ✅ | **Notizen mit mehreren Themen aufteilen** („Milch und Dune 3 schauen“ → Einkaufsliste + Filme) | mittel | War schon für Version 2 geplant, gute Ergänzung zu F1 |
| I2 | ✅ | **Lernen aus Korrekturen:** Verschiebt man eine Notiz manuell, wird sie als Beispiel in künftige Prompts aufgenommen. Nur Beispiele, die der neuen Notiz ähneln (gemeinsame Wortstämme), kommen in den Prompt, weil das Modell sonst die Kategorien der Beispiele blind übernimmt | klein | Günstig, ganz ohne Training. Gemessen mit `Tools/SortingBenchmark --lernen` |
| I3 | ✅ | **Erinnerungen-App:** To-dos und Einkaufsliste nach Erinnerungen übernehmen | mittel | Gleiches Prinzip wie F7 (Vorschlag, Bestätigen) |
| I4 | ✅ | **Suche** über alle Notizen | klein | Einfach, wird mit vielen Notizen wichtig |
| I5 | ✅ | **Rückgängig / Papierkorb** für gelöschte und verschobene Notizen | klein | Gibt Sicherheit, falls etwas falsch sortiert wurde |
| I6 | ✅ | **Widget und Sperrbildschirm:** Schnellnotiz mit einem Tipp, Anzeige der Einkaufsliste | mittel | Passt zum „schnell aufschreiben“-Gedanken |
| I7 | ⬜ | **Siri, Kurzbefehle und Action-Button:** „Notiere: …“ | mittel | Notizen ohne App zu öffnen |
| I8 | ⬜ | **Teilen-Menü:** Links, Texte und Bilder aus anderen Apps an Ordly schicken | mittel | z. B. Rezept-Link aus Safari → Rezepte |
| I9 | ⬜ | **Diktieren:** Notiz per Sprache | klein | iOS-Diktat geht schon; eigener Mikrofon-Knopf wäre bequemer |
| I10 | ✅ | **Links aufbereiten:** Titel und Vorschaubild einer Webseite anzeigen | klein | Für „Links & Apps“, „Rezepte“ |
| I11 | ✅ | **Archiv statt Löschen** für erledigte Notizen | klein | Kategorien bleiben übersichtlich |
| I12 | ✅ | **iCloud-Sync** zwischen iPhone, iPad und Mac | mittel | Mit SwiftData + CloudKit gut machbar |
| I13 | ⬜ | **Export** (Text/Markdown, Teilen einer Kategorie) | klein | z. B. Einkaufsliste an Partner schicken |
| I14 | ⬜ | **Englisch und weitere Sprachen** | mittel | Texte übersetzen, Prompt mehrsprachig |
| I15 | ⬜ | **Plan B für ältere iPhones** ohne Apple Intelligence (Ähnlichkeitsvergleich mit NaturalLanguage) | mittel | Mit F6 (manuell) zum Teil schon abgedeckt |
| I16 | ⬜ | **Apple Watch:** Notiz diktieren, Einkaufsliste abhaken | groß | Später, wenn der Rest steht |

## Weitere Ideen (nach Version 3)

Bis auf I27 in Version 4 umgesetzt, alle mit eigenem Schalter, siehe
[FEATURE-SCHALTER.md](FEATURE-SCHALTER.md). I27 ist offen, weil es iCloud-Sync
und einen bezahlten Developer-Account braucht.

| ID | Status | Idee | Aufwand | Kurz-Einschätzung |
| --- | --- | --- | --- | --- |
| I17 | ✅ | **„Ändern“ in der Rückmeldung:** Im Hinweis „Einsortiert in Filme“ direkt eine andere Kategorie wählen | klein | Schnellste Korrektur, füttert I2 (Lernen aus Korrekturen) |
| I18 | ✅ | **Verarbeitungsprotokoll** (Entwickleroption): Original, Kategorie und Ergebnis der letzten Notizen ansehen | klein | Hilft sehr beim Feintuning der Prompts am Gerät |
| I19 | ✅ | **Einkaufsliste zusammenführen:** doppelte Einträge erkennen („Milch“ zweimal → „Milch ×2“) | klein | War bei F1 schon angedacht |
| I20 | ✅ | **Einkaufsliste nach Abteilungen gruppieren** (Obst & Gemüse, Kühlregal, Drogerie …) | mittel | Modell ordnet Einträge zu, spart Wege im Laden |
| I21 | ✅ | **Neue Kategorie vorschlagen:** Landen viele ähnliche Notizen in „Sonstiges“, schlägt die App eine passende Kategorie vor | mittel | Hält „Sonstiges“ klein, ohne dass man selbst planen muss |
| I22 | ✅ | **Wiedervorlage:** Notiz zu einem Zeitpunkt erneut anzeigen („in 3 Tagen“, „Samstag“) per Mitteilung | mittel | Ganz lokal, ergänzt den Kalender (F7) |
| I23 | ✅ | **Fristen in To-dos erkennen** und anzeigen („bis Freitag“), überfällige oben | mittel | Grundlage für die Datumserkennung von F7 |
| I24 | ✅ | **Doppelte Ideen erkennen:** Ähnliche Notizen in einer Kategorie zum Zusammenführen anbieten | mittel | Besonders für Business- und Projektideen |
| I25 | ✅ | **Kategorie sperren** mit Face ID (z. B. Tagebuch, Finanzen) | klein | Privatsphäre, passt zu „alles lokal“ |
| I26 | ✅ | **Notizen anheften** innerhalb einer Kategorie | klein | Wichtiges bleibt oben |
| I27 | ⬜ | **Gemeinsame Liste** (z. B. Einkaufsliste mit Partner) über iCloud-Freigabe | groß | Braucht I12 (iCloud-Sync) |
| I28 | ✅ | **Kurze Einführung beim ersten Start:** eine Beispielnotiz, die sich vor den Augen einsortiert | klein | Erklärt das Konzept ohne Text |
| I29 | ✅ | **Alle Notizen:** Eintrag oben in der Kategorien-Übersicht mit allen Notizen, neueste zuerst, jeweils mit Kategorie | klein | Ohne gesperrte und archivierte Notizen |
| I30 | ✅ | **Neue Notiz aus den Listen:** Knopf unten rechts in Kategorien und Listen wie in Apple Notizen, springt zum leeren Blatt | klein | Teil des Notizen-Designs |
| I31 | ✅ | **Import aus Apple Notizen** über eine Kurzbefehl-Aktion: Ordner mit gleichem Namen wie eine Kategorie landen direkt dort, der Rest wird still einsortiert, Doppel werden übersprungen | mittel | Apple bietet keinen direkten Zugriff auf Notizen |
| I32 | ✅ | **Kategorien in der Übersicht verwalten:** unten in der Kategorien-Übersicht auswählen und neue anlegen | klein | Gleiche Ansichten wie in den Einstellungen |
| I33 | ✅ | **Sonstiges neu sortieren:** Knopf in „Sonstiges“ und Hinweis nach neuen Kategorien; von Hand verschobene Notizen bleiben | klein | Dazu: Inhaltsfilter-Ablehnung wird im lockeren Modus wiederholt und im Protokoll mit Grund vermerkt |
| I34 | ✅ | **Alle Daten löschen:** Knopf ganz unten in den Einstellungen mit Sicherheitsabfrage, setzt die App wie frisch installiert zurück | klein | Ohne Schalter |
| I35 | ✅ | **Vorschläge in Sonstiges:** Importierte und neu sortierte Notizen werden doppelt geprüft (zweite Frage mit umgekehrter Reihenfolge); nur eine stabile Antwort zählt, sonst landen sie in „Sonstiges“ mit Knöpfen für bis zu drei mögliche Kategorien | klein | Kostet beim Import zwei bis vier Modellaufrufe pro Notiz |
| I36 | ✅ | **Alle Notizen neu sortieren:** Knopf in den Einstellungen unter Kategorien, z. B. nach neuen Kategorien oder wenn Ordly aus Korrekturen gelernt hat. Von Hand verschobene, abgehakte und gesperrte Notizen bleiben | klein | Unsichere landen in „Sonstiges“ mit Vorschlägen (I35) |
| I37 | ✅ | **Kategorien anordnen:** in der Übersicht oben anheften (Wischen oder langes Drücken) und über „Bearbeiten“ verschieben; „Sonstiges“ bleibt unten | klein | Reihenfolge für das Sprachmodell bleibt unverändert |
