/// Testnotizen mit erwarteter Kategorie, um die Sortierqualität eines
/// `NoteClassifier` zu messen (siehe `Tools/SortingBenchmark`).
public struct SortingTestCase: Hashable, Sendable {
    public let text: String
    /// Die Kategorie, in die die Notiz gehört.
    public let expected: String
    /// Weitere Kategorien, die ebenfalls als richtig gelten (mehrdeutige Notizen).
    public let alsoAccepted: [String]

    public init(_ text: String, _ expected: String, alsoAccepted: [String] = []) {
        self.text = text
        self.expected = expected
        self.alsoAccepted = alsoAccepted
    }

    /// Kategorien, die bei den aktiven Kategorien `activeIDs` als richtig gelten.
    /// Ist keine davon aktiv, gehört die Notiz nach „Sonstiges“.
    public func acceptedIDs(activeIDs: Set<String>) -> Set<String> {
        let accepted = Set([expected] + alsoAccepted).intersection(activeIDs)
        return accepted.isEmpty ? [CategoryCatalog.otherID] : accepted
    }

    /// Die Kategorie, die bei den aktiven Kategorien in erster Linie erwartet wird.
    public func primaryID(activeIDs: Set<String>) -> String {
        if activeIDs.contains(expected) { return expected }
        return alsoAccepted.first(where: activeIDs.contains) ?? CategoryCatalog.otherID
    }
}

public enum SortingTestSet {
    /// Entwicklungsset: Hierauf wird der Prompt optimiert.
    /// Mehrere Notizen pro Kategorie, im Stil echter Schnellnotizen:
    /// kurz, oft klein geschrieben, mit Tippfehlern und Umgangssprache.
    public static let cases: [SortingTestCase] = [
        // einkauf
        .init("Milch, Eier, Brot, Butter", "einkauf"),
        .init("noch tomaten und zwiebeln holen", "einkauf"),
        .init("Klopapier und Spülmittel sind fast leer", "einkauf", alsoAccepted: ["haushalt"]),
        .init("Haferflocken 2x, Bananen, Hafermilch", "einkauf"),
        .init("Zahnpasta, Duschgel, Rasierklingen", "einkauf"),
        .init("für die party: chips, cola, bier, eis", "einkauf"),

        // todo
        .init("Steuererklärung abschicken", "todo", alsoAccepted: ["finanzen"]),
        .init("Mama zurückrufen", "todo", alsoAccepted: ["personen"]),
        .init("paket bei der post abholen", "todo"),
        .init("Fahrradschloss reparieren lassen", "todo", alsoAccepted: ["auto"]),
        .init("Bewerbung fertig schreiben und abschicken", "todo", alsoAccepted: ["arbeit"]),
        .init("Pfandflaschen wegbringen", "todo"),
        .init("Personalausweis verlängern", "todo"),

        // termine
        .init("Freitag 19 Uhr Essen mit Lisa", "termine"),
        .init("Geburtstag Oma am 14. März", "termine"),
        .init("Zahnarzt Dienstag 8:30", "termine", alsoAccepted: ["gesundheit"]),
        .init("morgen 15 uhr call mit dem vermieter", "termine"),
        .init("Elternabend am 3.12. um 18 Uhr", "termine"),
        .init("Kündigungsfrist Fitnessstudio endet am 30.6.", "termine", alsoAccepted: ["finanzen", "sport"]),

        // business
        .init("App, die Notizen automatisch sortiert und dafür Geld verlangt", "business"),
        .init("Abo-Box für regionale Snacks aus kleinen Manufakturen", "business"),
        .init("Idee: Plattform, auf der Studenten Nachhilfe gegen Bezahlung anbieten", "business"),
        .init("Food Truck mit veganen Burgern auf Festivals", "business"),
        .init("SaaS für Handwerker: Termine und Rechnungen in einer App", "business"),
        .init("könnte man gebrauchte Kinderkleidung im Abo vermieten?", "business"),

        // business (früher projekte)
        .init("Hochbeet aus alten Paletten bauen", "business", alsoAccepted: ["garten"]),
        .init("Raspberry Pi als Wetterstation fürs Fenster", "business"),
        .init("eigene Website mit Astro aufsetzen", "business", alsoAccepted: ["coding"]),
        .init("Regal fürs Arbeitszimmer selber bauen", "business", alsoAccepted: ["haushalt"]),
        .init("altes Rennrad restaurieren und neu lackieren", "business", alsoAccepted: ["auto"]),
        .init("Smart-Home-Lampen mit Home Assistant steuern", "business", alsoAccepted: ["coding"]),

        // coding
        .init("python3 -m venv .venv\nsource .venv/bin/activate\npip install -r requirements.txt", "coding"),
        .init("Docker: ROS2 starten mit docker start ros2 und docker exec -it ros2 bash", "coding"),
        .init("conda env list, conda create -n mein_env python=3.11", "coding"),
        .init("git rebase -i HEAD~3 zum Zusammenfassen von Commits", "coding"),
        .init("Fehler: ModuleNotFoundError: No module named 'numpy'", "coding"),
        .init("SSH-Key erzeugen: ssh-keygen -t ed25519", "coding"),

        // filme
        .init("Dune Part Two", "filme"),
        .init("Severance Staffel 2 weiterschauen", "filme"),
        .init("Film-Tipp von Tom: Past Lives", "filme"),
        .init("Oppenheimer endlich mal gucken", "filme"),
        .init("The Bear gesehen, richtig gut", "filme"),
        .init("Dokus über Tiefsee auf Netflix", "filme"),

        // buecher
        .init("Der Schwarm von Frank Schätzing", "buecher"),
        .init("buch: Atomic Habits", "buecher"),
        .init("Kafka am Strand lesen", "buecher"),
        .init("Der Report der Magd fand ich krass, Fortsetzung lesen", "buecher"),
        .init("Krimis von Nele Neuhaus anschauen", "buecher"),
        .init("Sachbuch über Pilze, Empfehlung aus dem Buchladen", "buecher"),

        // musik
        .init("Neues Album von Billie Eilish anhören", "musik"),
        .init("Song aus dem Café: irgendwas mit 'golden hour'", "musik"),
        .init("Playlist für die Autofahrt machen", "musik"),
        .init("Konzert von Peter Fox im Sommer", "musik", alsoAccepted: ["ausfluege", "termine"]),
        .init("Bon Iver – Holocene", "musik"),
        .init("gitarre üben: Akkorde F und Bm", "musik", alsoAccepted: ["kreativ"]),

        // podcasts
        .init("Podcast: Lage der Nation", "podcasts"),
        .init("Folge von Hotel Matze mit Kurt Krömer", "podcasts"),
        .init("Fest & Flauschig neue Folge", "podcasts"),
        .init("Podcast-Empfehlung zu Geschichte: Geschichten aus der Geschichte", "podcasts"),
        .init("Huberman Folge über Schlaf hören", "podcasts", alsoAccepted: ["gesundheit"]),

        // spiele
        .init("Zelda Tears of the Kingdom weiterspielen", "spiele"),
        .init("Brettspiel Flügelschlag für den Spieleabend", "spiele"),
        .init("Baldur's Gate 3 im Sale?", "spiele"),
        .init("Catan Erweiterung Seefahrer", "spiele"),
        .init("Spielidee: Roguelike, in dem man einen Leuchtturm verteidigt", "spiele", alsoAccepted: ["kreativ", "business"]),
        .init("Mario Kart Turnier mit den Jungs", "spiele"),

        // rezepte
        .init("Shakshuka: Tomaten, Paprika, Eier, Kreuzkümmel", "rezepte"),
        .init("Omas Apfelkuchen Rezept aufschreiben", "rezepte"),
        .init("Pasta mit Zitrone und Parmesan nachkochen", "rezepte"),
        .init("Bananenbrot ohne Zucker, 3 reife Bananen, 200g Mehl", "rezepte"),
        .init("Curry mit Kichererbsen und Kokosmilch, 30 min köcheln", "rezepte"),
        .init("Sauerteig ansetzen, 1:1 Mehl und Wasser", "rezepte"),

        // restaurants
        .init("Neues Ramen-Lokal in der Südstadt ausprobieren", "restaurants"),
        .init("Café Fräulein Frost, guter Kuchen", "restaurants"),
        .init("Pizzeria Da Mario soll super sein", "restaurants"),
        .init("Rooftop-Bar am Hafen mal testen", "restaurants"),
        .init("Brunch im Café Glück, reservieren!", "restaurants"),
        .init("vietnamesisch essen gehen, Tipp von Jana: Pho 88", "restaurants"),

        // reisen
        .init("Lissabon im Frühling", "reisen"),
        .init("Packliste: Pass, Adapter, Sonnencreme, Ladekabel", "reisen"),
        .init("Interrail durch Skandinavien", "reisen"),
        .init("Flüge nach Tokio checken", "reisen"),
        .init("Roadtrip Norwegen, Fähre ab Kiel", "reisen"),
        .init("Ferienwohnung in Südtirol für August suchen", "reisen"),

        // ausfluege
        .init("Klettergarten im Harz", "ausfluege", alsoAccepted: ["sport"]),
        .init("Weihnachtsmarkt in Esslingen besuchen", "ausfluege"),
        .init("Flohmarkt am Sonntag im Mauerpark", "ausfluege"),
        .init("Kunstausstellung im Museum Ludwig", "ausfluege"),
        .init("Tagesausflug zum Bodensee mit dem Rad", "ausfluege", alsoAccepted: ["reisen"]),
        .init("Escape Room mit der Arbeitsgruppe", "ausfluege", alsoAccepted: ["spiele"]),

        // geschenke
        .init("Geschenk für Papa: guter Whisky", "geschenke"),
        .init("Lena wünscht sich ein Fotobuch", "geschenke"),
        .init("Weihnachtsgeschenk Schwester: Kopfhörer?", "geschenke"),
        .init("Jahrestag: Gutschein fürs Kochkurs-Wochenende", "geschenke"),
        .init("Mitbringsel für die Einweihungsparty", "geschenke"),
        .init("Tim mag Lego, vielleicht das Botanical Set", "geschenke"),

        // wuensche
        .init("Irgendwann mal eine gute Espressomaschine", "wuensche"),
        .init("Kindle Paperwhite hätte ich gern", "wuensche"),
        .init("neue Laufschuhe, wenn die alten durch sind", "wuensche", alsoAccepted: ["sport", "kleidung"]),
        .init("Wunsch: E-Bike", "wuensche"),
        .init("Steam Deck hätte schon was", "wuensche", alsoAccepted: ["spiele"]),

        // arbeit
        .init("Meeting mit dem Vertrieb vorbereiten", "arbeit"),
        .init("Quartalsbericht bis Ende des Monats", "arbeit"),
        .init("Kollege Stefan fragen wegen Urlaubsvertretung", "arbeit"),
        .init("Feedback für die Präsentation vom Chef einarbeiten", "arbeit"),
        .init("Code-Review für das Login-Feature", "arbeit"),
        .init("Gehaltsgespräch: Argumente sammeln", "arbeit"),

        // uni
        .init("Klausur Statistik am 12.2. lernen", "uni", alsoAccepted: ["termine"]),
        .init("Hausarbeit Kapitel 3 Literatur suchen", "uni"),
        .init("Vorlesung Mikroökonomie nacharbeiten", "uni"),
        .init("Mathe-Hausaufgaben Seite 47 Nr. 3", "uni"),
        .init("Referat über Photosynthese vorbereiten", "uni"),
        .init("Lerngruppe für Organische Chemie gründen", "uni"),

        // wissen
        .init("Oktopusse haben drei Herzen", "wissen"),
        .init("Warum ist der Himmel blau? Rayleigh-Streuung", "wissen"),
        .init("nachschlagen: Unterschied zwischen ETF und Fonds", "wissen", alsoAccepted: ["finanzen"]),
        .init("Honig wird nie schlecht", "wissen"),
        .init("Die Chinesische Mauer ist vom All aus nicht sichtbar", "wissen"),
        .init("Wie funktioniert eigentlich eine Wärmepumpe?", "wissen"),

        // zitate
        .init("„Der Weg ist das Ziel.“", "zitate"),
        .init("Zitat von Seneca: Nicht weil es schwer ist, wagen wir es nicht", "zitate"),
        .init("Spruch von Opa: Wer nicht fragt, bleibt dumm", "zitate"),
        .init("Wie Mark Twain sagte: Gib jedem Tag die Chance, der schönste deines Lebens zu werden", "zitate"),
        .init("schöner Satz aus dem Film: „Wir sind alle aus Sternenstaub.“", "zitate"),

        // gedanken
        .init("Heute war irgendwie ein komischer Tag, fühle mich leer", "gedanken"),
        .init("Bin dankbar für das Gespräch mit Anna gestern", "gedanken"),
        .init("Vielleicht sollte ich weniger Zeit am Handy verbringen", "gedanken", alsoAccepted: ["ziele"]),
        .init("Manchmal frage ich mich, ob ich den richtigen Job habe", "gedanken"),
        .init("Liebes Tagebuch, heute endlich mit Max geredet", "gedanken"),
        .init("Mir fällt auf, dass ich sonntags immer schlecht drauf bin", "gedanken"),

        // traeume
        .init("Geträumt, ich kann fliegen und war über dem Meer", "traeume"),
        .init("Traum: Prüfung verschlafen, alle Zähne ausgefallen", "traeume"),
        .init("komischer traum letzte nacht mit einem sprechenden hund", "traeume"),
        .init("Hab wieder von der alten Schule geträumt", "traeume"),
        .init("Albtraum: wurde in einem Labyrinth verfolgt", "traeume"),

        // ziele
        .init("Dieses Jahr einen Halbmarathon laufen", "ziele", alsoAccepted: ["sport"]),
        .init("Jeden Tag 10 Minuten meditieren", "ziele"),
        .init("Vorsatz: kein Alkohol im Januar", "ziele"),
        .init("Bis Ende des Jahres B2 in Spanisch", "ziele"),
        .init("Mehr lesen, mindestens ein Buch pro Monat", "ziele", alsoAccepted: ["buecher"]),
        .init("Gewohnheit: früher ins Bett, spätestens 23 Uhr", "ziele"),

        // gesundheit
        .init("Ibuprofen nur nach dem Essen nehmen", "gesundheit"),
        .init("Kopfschmerzen seit drei Tagen, beobachten", "gesundheit"),
        .init("Hausarzt wegen Überweisung zum Orthopäden fragen", "gesundheit", alsoAccepted: ["todo"]),
        .init("Vitamin D im Winter nicht vergessen", "gesundheit"),
        .init("Allergietest machen lassen", "gesundheit"),
        .init("Rücken tut weh nach dem Sitzen", "gesundheit"),

        // sport
        .init("Brust/Trizeps: Bankdrücken 4x8, Dips 3x10", "sport"),
        .init("5 km in 27 Minuten gelaufen", "sport"),
        .init("Yoga-Kurs mittwochs ausprobieren", "sport"),
        .init("Klimmzüge: Ziel 10 am Stück", "sport", alsoAccepted: ["ziele"]),
        .init("Schwimmen gehen, 30 Bahnen", "sport"),
        .init("Trainingsplan für die nächsten 4 Wochen", "sport"),

        // finanzen
        .init("Handyvertrag kündigen, zu teuer", "finanzen"),
        .init("Stromrechnung 84 € überwiesen", "finanzen"),
        .init("Sparplan auf 150 € pro Monat erhöhen", "finanzen"),
        .init("Lisa schuldet mir noch 20 €", "finanzen", alsoAccepted: ["personen"]),
        .init("Kfz-Versicherung vergleichen", "finanzen", alsoAccepted: ["auto"]),
        .init("Budget November: Miete 750, Essen 300, Freizeit 150", "finanzen"),

        // passwoerter
        .init("WLAN-Passwort Gäste: Sonnenblume42", "passwoerter", alsoAccepted: ["haushalt"]),
        .init("Netflix Login: lisa.m@example.com / Kino123", "passwoerter", alsoAccepted: ["filme"]),
        .init("PIN Fahrradschloss 4711", "passwoerter", alsoAccepted: ["auto"]),
        .init("Benutzername Uni-Portal: s4821923", "passwoerter", alsoAccepted: ["uni"]),
        .init("Apple-ID Wiederherstellungsschlüssel: K7PQ-9XLM-22RT", "passwoerter"),
        .init("Zugangsdaten Router: admin / x8Fk2pLq", "passwoerter", alsoAccepted: ["haushalt"]),

        // haushalt
        .init("Bad putzen und Fenster wischen", "haushalt"),
        .init("Wasserhahn in der Küche tropft", "haushalt"),
        .init("Glühbirne im Flur austauschen", "haushalt"),
        .init("Sofa für das Wohnzimmer, eher grau oder grün?", "haushalt", alsoAccepted: ["wuensche"]),
        .init("Kühlschrank abtauen", "haushalt"),
        .init("Waschmaschine entkalken", "haushalt"),

        // garten
        .init("Monstera umtopfen", "garten"),
        .init("Tomaten im Mai aussäen", "garten"),
        .init("Rasen vertikutieren", "garten"),
        .init("Basilikum auf dem Balkon geht ein, zu viel Wasser?", "garten"),
        .init("Orchidee nur einmal pro Woche gießen", "garten"),
        .init("Blumenzwiebeln im Herbst setzen", "garten"),

        // kleidung
        .init("Outfit für die Hochzeit: dunkelblauer Anzug", "kleidung"),
        .init("Winterjacke ist kaputt, Reißverschluss", "kleidung"),
        .init("Jeans in 32/32 passt am besten", "kleidung"),
        .init("Kleiderschrank ausmisten und spenden", "kleidung", alsoAccepted: ["haushalt"]),
        .init("Weiße Sneaker zu dem beigen Mantel", "kleidung"),

        // auto
        .init("Reifenwechsel im Oktober", "auto"),
        .init("TÜV läuft im März ab", "auto", alsoAccepted: ["termine"]),
        .init("Ölstand prüfen", "auto"),
        .init("Fahrrad: Kette ölen, Bremsen nachstellen", "auto"),
        .init("Parkplatz am Bahnhof kostet 8 € am Tag", "auto"),
        .init("Werkstatt wegen Klappern vorne rechts", "auto"),

        // haustiere
        .init("Katzenfutter Nassfutter Huhn", "haustiere", alsoAccepted: ["einkauf"]),
        .init("Bello zum Tierarzt, Impfung", "haustiere"),
        .init("Wurmkur für die Katze", "haustiere"),
        .init("Hundeschule Kurs für Welpen", "haustiere"),
        .init("Aquarium Wasser wechseln", "haustiere"),
        .init("Kaninchen brauchen mehr Heu", "haustiere"),

        // personen
        .init("Jonas Handynummer: 0151 2345678", "personen"),
        .init("Nachbarin heißt Frau Becker, hat zwei Kinder", "personen"),
        .init("Markus von der Party, arbeitet bei Bosch", "personen"),
        .init("Kleidergröße von Lisa: M, Schuhe 39", "personen", alsoAccepted: ["geschenke"]),
        .init("Adresse von Tante Ute: Lindenstraße 12, 50667 Köln", "personen"),
        .init("Sarah ist Vegetarierin und mag keinen Koriander", "personen"),

        // kreativ
        .init("Kurzgeschichte über einen Leuchtturmwärter, der nie schläft", "kreativ"),
        .init("Fotoserie: Hände von alten Menschen", "kreativ"),
        .init("Idee für ein YouTube-Video: 30 Tage nur mit Bargeld", "kreativ"),
        .init("Liedzeile: Der Regen fällt wie Konfetti", "kreativ", alsoAccepted: ["musik"]),
        .init("Aquarell malen: Sonnenuntergang über Feldern", "kreativ"),
        .init("Gedicht über den Herbst schreiben", "kreativ"),

        // links
        .init("https://www.figma.com angucken", "links"),
        .init("App Notion als Tagebuch ausprobieren", "links", alsoAccepted: ["gedanken"]),
        .init("Tool zum Bilder freistellen: remove.bg", "links"),
        .init("Artikel bei heise.de über KI-Chips lesen", "links", alsoAccepted: ["wissen"]),
        .init("Raycast für den Mac installieren", "links"),
        .init("Website mit kostenlosen Icons: lucide.dev", "links"),

        // sonstiges
        .init("asdf", "sonstiges"),
        .init("Test", "sonstiges"),
        .init("blau", "sonstiges"),
        .init("Der Schlüssel liegt in der zweiten Schublade", "sonstiges", alsoAccepted: ["haushalt"]),
        .init("Seltsames Geräusch heute Nacht gehört", "sonstiges"),
    ]
    /// Prüfset: Wird beim Optimieren nicht angeschaut, nur zum Gegenprüfen am Ende,
    /// damit der Prompt nicht auf das Entwicklungsset überangepasst wird.
    /// Bewusst anders formuliert (länger, Tippfehler, Mischformen).
    public static let holdout: [SortingTestCase] = [
        .init("Wir brauchen noch Kaffee, Nudeln und so Backpapier", "einkauf"),
        .init("rewe: avocado, limetten, koriander, tortillas", "einkauf"),
        .init("Drogerie – Sonnencreme, Pflaster, Deo", "einkauf"),
        .init("Nicht vergessen das Formular für die Krankenkasse auszufüllen", "todo", alsoAccepted: ["gesundheit", "finanzen"]),
        .init("Rasenmäher zurück zu Peter bringen", "todo"),
        .init("muss noch die Wohnungsübergabe-Fotos hochladen", "todo"),
        .init("Hochzeit von Kathi und Ben am 21. Juni in Freiburg", "termine"),
        .init("Do 10:00 Bürgeramt, Termin-Nr. 4471", "termine"),
        .init("in 2 wochen Abgabe vom Mietvertrag-Nachtrag", "termine"),
        .init("Marktplatz für Leihwerkzeug in der Nachbarschaft, Gebühr pro Ausleihe", "business"),
        .init("Kurse für Senioren, wie man Smartphones benutzt – könnte man als Firma anbieten", "business"),
        .init("Startup-Idee: KI-Tool, das Rechnungen automatisch prüft", "business"),
        .init("Lampe aus Treibholz basteln", "business"),
        .init("Discord-Bot für unsere Gruppe programmieren der an Geburtstage erinnert", "business", alsoAccepted: ["coding"]),
        .init("npm run dev geht nicht mehr, port 3000 belegt -> lsof -i :3000 und kill", "coding"),
        .init("Vogelhaus mit den Kindern bauen", "business"),
        .init("Breaking Bad nochmal von vorne", "filme"),
        .init("die neue Staffel von Stranger Things kommt raus", "filme"),
        .init("Filme von Wes Anderson die ich noch nicht kenne", "filme"),
        .init("Tschick von Wolfgang Herrndorf", "buecher"),
        .init("Hörbuch oder lesen: Die Mitternachtsbibliothek", "buecher"),
        .init("Bücherei: Harry Potter Band 5 zurückgeben", "buecher", alsoAccepted: ["todo"]),
        .init("Songs von Element of Crime für die Playlist", "musik"),
        .init("Plattenladen hatte die Vinyl von Daft Punk", "musik"),
        .init("Coldplay Tickets Vorverkauf", "musik", alsoAccepted: ["ausfluege"]),
        .init("Gemischtes Hack Folge über Urlaub", "podcasts"),
        .init("Kennt ihr den Podcast Baywatch Berlin? anhören", "podcasts"),
        .init("True-Crime-Podcast den Anna empfohlen hat: Mordlust", "podcasts"),
        .init("Stardew Valley mit Lukas im Koop", "spiele"),
        .init("Wingspan oder Azul für Weihnachten mit der Familie", "spiele", alsoAccepted: ["geschenke"]),
        .init("PS5 Spiel Astro Bot soll super sein", "spiele"),
        .init("Gnocchi selbst machen: Kartoffeln kochen, mit Mehl und Ei verkneten", "rezepte"),
        .init("Marinade für Grillgemüse: Olivenöl, Knoblauch, Rosmarin", "rezepte"),
        .init("Linsensuppe wie bei Mama", "rezepte"),
        .init("Burgerladen in Ehrenfeld, Tipp von Kollegen", "restaurants"),
        .init("Sushi-Restaurant Kyoto in der Altstadt mal testen", "restaurants"),
        .init("Weinbar mit Tapas, irgendwo am Rathausplatz", "restaurants"),
        .init("Städtetrip Kopenhagen, Hostel buchen", "reisen"),
        .init("Visum für Vietnam beantragen?", "reisen", alsoAccepted: ["todo"]),
        .init("Campingplatz an der Ostsee für Pfingsten", "reisen"),
        .init("Zoo mit den Neffen", "ausfluege"),
        .init("Lichterfest im Stadtpark", "ausfluege"),
        .init("Wanderung zum Wasserfall, ca. 12 km", "ausfluege", alsoAccepted: ["sport"]),
        .init("Für Mama zum 60.: Wellness-Gutschein", "geschenke"),
        .init("Idee für Wichteln, max 15 €: Kerze oder Socken", "geschenke"),
        .init("Kollegin geht in Rente, was schenken wir?", "geschenke", alsoAccepted: ["arbeit"]),
        .init("Eines Tages: Plattenspieler", "wuensche"),
        .init("Hätte gern eine richtig gute Regenjacke", "wuensche", alsoAccepted: ["kleidung"]),
        .init("Traum-Gadget: Drohne mit Kamera", "wuensche"),
        .init("Onboarding für die neue Praktikantin planen", "arbeit"),
        .init("Kundentermin Müller GmbH Angebot überarbeiten", "arbeit"),
        .init("Jira-Tickets für den Sprint aufräumen", "arbeit"),
        .init("Seminar Soziologie Text von Bourdieu lesen", "uni"),
        .init("Bachelorarbeit Gliederung mit Betreuer besprechen", "uni"),
        .init("Vokabeln Englisch Unit 4", "uni"),
        .init("Bananen sind botanisch gesehen Beeren, Erdbeeren nicht", "wissen"),
        .init("Licht braucht ca. 8 Minuten von der Sonne zur Erde", "wissen"),
        .init("Was ist eigentlich der Unterschied zwischen Virus und Bakterie?", "wissen"),
        .init("„Es ist nicht wenig Zeit, die wir haben, sondern viel Zeit, die wir nicht nutzen.“", "zitate"),
        .init("Lieblingsspruch: Erstens kommt es anders und zweitens als man denkt", "zitate"),
        .init("Goethe: Auch aus Steinen, die einem in den Weg gelegt werden, kann man Schönes bauen", "zitate"),
        .init("Fühle mich in letzter Zeit total gestresst und weiß nicht warum", "gedanken"),
        .init("Gestern lange mit Papa geredet, war schön, ihn so offen zu erleben", "gedanken"),
        .init("Ich glaube, ich bin glücklicher, wenn ich morgens rausgehe", "gedanken"),
        .init("Hab geträumt, dass unser Haus unter Wasser steht", "traeume"),
        .init("Im Traum war ich wieder 10 und bei Oma im Garten", "traeume"),
        .init("Wieder dieser Traum, wo ich den Zug verpasse", "traeume"),
        .init("2025: Schulden abbezahlen und 3 Monatsgehälter Rücklage", "ziele", alsoAccepted: ["finanzen"]),
        .init("Ich will mich mehr bei Freunden melden", "ziele"),
        .init("Ziel: jeden Morgen kalt duschen", "ziele"),
        .init("Blutdruck 135/85 heute morgen", "gesundheit"),
        .init("Magnesium gegen die Wadenkrämpfe probieren", "gesundheit"),
        .init("Seit Tagen Halsschmerzen, wenn's nicht besser wird zum Arzt", "gesundheit"),
        .init("Beintag: Kniebeugen 5x5, Ausfallschritte, Wadenheben", "sport"),
        .init("Bouldern Donnerstag mit Kai", "sport", alsoAccepted: ["termine"]),
        .init("Laufen: Intervalle 6x400m", "sport"),
        .init("Netflix-Abo kostet jetzt 13,99, kündigen?", "finanzen"),
        .init("Nebenkostenabrechnung prüfen, 240 € Nachzahlung", "finanzen"),
        .init("Tagesgeld bei der neuen Bank 3,2 %", "finanzen"),
        .init("Dübel für die Gardinenstange", "haushalt", alsoAccepted: ["einkauf"]),
        .init("Schimmel im Bad hinter der Dusche", "haushalt"),
        .init("Staubsaugerbeutel wechseln", "haushalt"),
        .init("Kräuter auf der Fensterbank: Thymian mag es trocken", "garten"),
        .init("Hecke schneiden bevor die Vögel brüten", "garten"),
        .init("Gurken auf dem Balkon haben Mehltau", "garten"),
        .init("Hemd zur Reinigung bringen", "kleidung", alsoAccepted: ["todo"]),
        .init("Stil-Idee: Rollkragen unter Sakko", "kleidung"),
        .init("Schuhgröße bei Adidas eher 43 statt 44", "kleidung"),
        .init("Bahncard 50 läuft aus", "auto", alsoAccepted: ["finanzen", "termine"]),
        .init("Scheibenwischer quietschen", "auto"),
        .init("Fahrrad-Schlauch 28 Zoll", "auto", alsoAccepted: ["einkauf"]),
        .init("Katze kotzt seit zwei Tagen, beobachten", "haustiere"),
        .init("Hundesitter für das Wochenende fragen", "haustiere"),
        .init("Krallen schneiden beim Meerschweinchen", "haustiere"),
        .init("Neuer Kollege: Ahmed, Teams-Chat, sitzt im 3. Stock", "personen", alsoAccepted: ["arbeit"]),
        .init("Klaras Freund heißt Nico", "personen"),
        .init("Handwerker Herr Yilmaz 0176 99887766", "personen"),
        .init("Comic-Idee: ein Pinguin, der Angst vor Wasser hat", "kreativ"),
        .init("Tattoo-Motiv: Welle im japanischen Stil", "kreativ"),
        .init("Podcast-Idee für mich selbst: Gespräche mit Handwerkern", "kreativ", alsoAccepted: ["business", "podcasts"]),
        .init("youtube.com/watch?v=dQw4w9WgXcQ", "links"),
        .init("App für Gewohnheiten: Streaks", "links", alsoAccepted: ["ziele"]),
        .init("Obsidian Plugins anschauen", "links"),
        .init("xyz", "sonstiges"),
        .init("ok", "sonstiges"),
        .init("Fahrstuhl im Büro riecht komisch", "sonstiges", alsoAccepted: ["arbeit"]),
        .init("login fürs elster portal: max.k / passwort steht im ordner nicht", "passwoerter", alsoAccepted: ["finanzen"]),
        .init("Spotify – mail: jule99@example.com pw: Lalala!88", "passwoerter", alsoAccepted: ["musik"]),
    ]
}
