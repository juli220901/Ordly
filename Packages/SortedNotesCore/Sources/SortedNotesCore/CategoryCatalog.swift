/// Die Vorauswahl an Kategorien, aus der man beim ersten Start wählt.
public enum CategoryCatalog {
    public static let otherID = "sonstiges"

    /// Auffangkategorie, immer aktiv.
    public static let other = NoteCategory(
        id: otherID, name: "Sonstiges", symbol: "tray",
        hint: "Alles, was in keine andere Kategorie passt"
    )

    public static let selectable: [NoteCategory] = [
        NoteCategory(id: "einkauf", name: "Einkaufsliste", symbol: "cart",
                     hint: "Was man im Laden besorgen muss: Lebensmittel, Getränke, Drogerieartikel, Haushaltsbedarf, oft als Liste. Nicht: größere Wünsche für sich selbst"),
        NoteCategory(id: "todo", name: "To-dos", symbol: "checklist",
                     hint: "Allgemeine Aufgaben und Erledigungen: abholen, wegbringen, anrufen, beantragen, verlängern"),
        NoteCategory(id: "termine", name: "Termine & Erinnerungen", symbol: "calendar",
                     hint: "Nur mit konkretem Datum, Wochentag oder Uhrzeit: Verabredungen, Fristen, Geburtstage"),
        // Früher getrennt in „Business-Ideen“ und „Projektideen“ (`projekte`), siehe `mergedIDs`.
        NoteCategory(id: "business", name: "Ideen & Projekte", symbol: "lightbulb",
                     hint: "Ideen für ein eigenes Geschäft und private Vorhaben: Start-up, Produkt, Dienstleistung, Geld verdienen, Basteln, Bauen, Heimwerken, Elektronik, eigene App- oder Website-Ideen. Nicht: der eigene Job, Code, Befehle, Pflanzenpflege, Putzen"),
        NoteCategory(id: "coding", name: "Coding & Software", symbol: "chevron.left.forwardslash.chevron.right",
                     hint: "Alles mit Code und Computern: Code-Schnipsel, Terminal- und Shell-Befehle, Git, Docker, Python, Conda, Installationsanleitungen, Server, Fehlermeldungen, Programmieren lernen"),
        NoteCategory(id: "filme", name: "Filme & Serien", symbol: "film",
                     hint: "Filme, Serien, Staffeln, Dokus, Streaming, Kino, Schauspieler"),
        NoteCategory(id: "buecher", name: "Bücher", symbol: "book",
                     hint: "Bücher, Romane, Sachbücher, Hörbücher, Autoren, Leseliste, Leseeindrücke"),
        NoteCategory(id: "musik", name: "Musik", symbol: "music.note",
                     hint: "Songs, Lieder, Alben, Bands, Künstler, Playlists, Konzerte, Instrument spielen"),
        NoteCategory(id: "podcasts", name: "Podcasts", symbol: "mic",
                     hint: "Podcasts, Podcast-Folgen und Episoden, die man hören will"),
        NoteCategory(id: "spiele", name: "Spiele", symbol: "gamecontroller",
                     hint: "Videospiele, Konsole, PC-Spiele, Brettspiele, Kartenspiele, Spieleabend"),
        NoteCategory(id: "rezepte", name: "Rezepte & Kochen", symbol: "fork.knife",
                     hint: "Rezepte, Zutaten und Zubereitung, Gerichte zum Nachkochen, Backen. Nicht: Restaurants"),
        NoteCategory(id: "restaurants", name: "Restaurants & Cafés", symbol: "cup.and.saucer",
                     hint: "Lokale zum Essen und Trinken gehen: Restaurants, Cafés, Bars, Imbiss, Brunch"),
        NoteCategory(id: "reisen", name: "Reisen", symbol: "airplane",
                     hint: "Urlaub und Reisen mit Übernachtung: Reiseziele, Flüge, Unterkünfte, Packlisten, Roadtrips"),
        NoteCategory(id: "ausfluege", name: "Ausflüge & Events", symbol: "ticket",
                     hint: "Freizeit ohne Übernachtung: Tagesausflüge, Museen, Ausstellungen, Märkte, Feste, Freizeitparks, Events"),
        NoteCategory(id: "geschenke", name: "Geschenkideen", symbol: "gift",
                     hint: "Geschenkideen für andere Personen: Geburtstag, Weihnachten, Jahrestag, Mitbringsel"),
        NoteCategory(id: "wuensche", name: "Wunschliste", symbol: "star",
                     hint: "Dinge, die man sich selbst wünscht oder irgendwann kaufen möchte, größere Anschaffungen"),
        NoteCategory(id: "arbeit", name: "Arbeit", symbol: "briefcase",
                     hint: "Der eigene Job: Meetings, Kollegen, Chef, Kunden, Berichte, Präsentationen, Projekte im Beruf, Gehalt"),
        NoteCategory(id: "uni", name: "Schule & Uni", symbol: "graduationcap",
                     hint: "Schule, Studium, Ausbildung: Vorlesungen, Hausaufgaben, Hausarbeiten, Referate, Klausuren, Lernen"),
        NoteCategory(id: "wissen", name: "Wissen & Fakten", symbol: "brain.head.profile",
                     hint: "Interessante Fakten und Wissensfragen: Natur, Wissenschaft, Technik, Geschichte, Dinge zum Nachschlagen"),
        NoteCategory(id: "zitate", name: "Zitate & Sprüche", symbol: "quote.bubble",
                     hint: "Zitate, Sprüche, Lebensweisheiten, schöne Sätze und Formulierungen von anderen"),
        NoteCategory(id: "gedanken", name: "Gedanken & Tagebuch", symbol: "text.book.closed",
                     hint: "Persönliche Gedanken, Gefühle, Stimmung, Erlebnisse des Tages, Tagebuch, Reflexionen"),
        NoteCategory(id: "traeume", name: "Träume", symbol: "moon.stars",
                     hint: "Nächtliche Träume und Albträume, die man festhalten will"),
        NoteCategory(id: "ziele", name: "Ziele & Vorsätze", symbol: "flag",
                     hint: "Persönliche Ziele, Vorsätze, neue Gewohnheiten, Dinge, die man an sich ändern will"),
        NoteCategory(id: "gesundheit", name: "Gesundheit", symbol: "heart",
                     hint: "Die eigene Gesundheit: Arzt, Symptome, Schmerzen, Medikamente, Vitamine, Wohlbefinden. Nicht: Tiere"),
        NoteCategory(id: "sport", name: "Sport & Fitness", symbol: "figure.run",
                     hint: "Training, Workouts, Übungen, Laufen, Schwimmen, Fitnessstudio, Sportkurse"),
        NoteCategory(id: "finanzen", name: "Finanzen", symbol: "eurosign",
                     hint: "Geld, Ausgaben, Budget, Sparen, Konto, Verträge, Abos, Versicherungen, Rechnungen, Steuern"),
        NoteCategory(id: "haushalt", name: "Haushalt & Wohnung", symbol: "house",
                     hint: "Wohnung und Haus: Putzen, Reparaturen, Geräte, Möbel, Einrichtung, Wartung. Nicht: Pflanzen"),
        NoteCategory(id: "garten", name: "Garten & Pflanzen", symbol: "leaf",
                     hint: "Garten, Balkon, Zimmerpflanzen: Pflanzen, gießen, umtopfen, säen, Rasen, Blumen, Kräuter"),
        NoteCategory(id: "kleidung", name: "Kleidung & Mode", symbol: "tshirt",
                     hint: "Kleidung, Schuhe, Outfits, Mode, Größen, Kleiderschrank"),
        NoteCategory(id: "auto", name: "Auto & Mobilität", symbol: "car",
                     hint: "Auto, Fahrrad, Motorrad, Bahn: Werkstatt, Reifen, TÜV, Wartung, Parken, Tanken"),
        NoteCategory(id: "haustiere", name: "Haustiere", symbol: "pawprint",
                     hint: "Haustiere: Hund, Katze, Kleintiere, Aquarium, Tierarzt, Futter, Pflege"),
        NoteCategory(id: "passwoerter", name: "Passwörter & Zugänge", symbol: "key",
                     hint: "Zugangsdaten: Passwörter, PINs, Benutzernamen, E-Mail-Logins, WLAN-Schlüssel, Codes, Kundennummern. Nicht: Geld und Verträge"),
        NoteCategory(id: "personen", name: "Personen & Kontakte", symbol: "person.2",
                     hint: "Infos über bestimmte Personen: Namen, Telefonnummern, Adressen, Vorlieben, wer wer ist"),
        NoteCategory(id: "kreativ", name: "Kreative Ideen", symbol: "paintpalette",
                     hint: "Ideen für eigene kreative Werke: Geschichten, Gedichte, Bilder, Fotos, Videos, Songtexte, Kunst"),
        NoteCategory(id: "links", name: "Links & Apps", symbol: "link",
                     hint: "Webseiten, URLs, Apps, Programme und Online-Tools, die man sich anschauen will"),
    ]

    /// Alle Kategorien, „Sonstiges“ zuletzt.
    public static let all: [NoteCategory] = selectable + [other]

    /// Vorausgewählt beim ersten Start.
    public static let defaultSelectionIDs = [
        "einkauf", "todo", "business", "filme", "buecher", "rezepte", "geschenke",
    ]

    /// Vorausgewählte Favoriten für die Favoritenleiste.
    public static let defaultFavoriteIDs = ["einkauf", "todo", "filme", "business"]

    /// Voreinstellungen pro Kategorie, alle anderen nutzen `CategoryOptions()`.
    /// Leitlinien:
    /// - Listen zum Abarbeiten (Einkauf, Aufgaben, Watchlists) werden Ankreuzlisten.
    /// - Ideen und Vorhaben werden ausformuliert, damit man sie später versteht.
    /// - Persönliches und Wörtliches (Tagebuch, Zitate, Kreatives, Träume) bleibt unangetastet.
    /// - Nie korrigiert wird, wo jedes Zeichen zählt: Passwörter, Links, Namen und Nummern.
    public static let defaultOptions: [String: CategoryOptions] = [
        // Listen zum Abhaken
        "einkauf": CategoryOptions(display: .checklist, textProcessing: .shortened, corrects: true, groupsByAisle: true),
        "todo": CategoryOptions(display: .checklist, corrects: true, detectsDeadlines: true),
        "haushalt": CategoryOptions(display: .checklist, corrects: true, detectsDeadlines: true),
        "filme": CategoryOptions(display: .checklist, textProcessing: .shortened, corrects: true),
        "buecher": CategoryOptions(display: .checklist, textProcessing: .shortened, corrects: true),
        "podcasts": CategoryOptions(display: .checklist, textProcessing: .shortened, corrects: true),
        "spiele": CategoryOptions(display: .checklist, textProcessing: .shortened, corrects: true),
        "restaurants": CategoryOptions(display: .checklist, textProcessing: .shortened, corrects: true),
        "wuensche": CategoryOptions(display: .checklist, textProcessing: .shortened, corrects: true),

        // Ideen und Vorhaben: ausformuliert
        "business": CategoryOptions(textProcessing: .polished, corrects: true, polishStyle: .sentences),
        "ziele": CategoryOptions(textProcessing: .polished, corrects: true, polishStyle: .bullets),
        "rezepte": CategoryOptions(textProcessing: .polished, corrects: true, polishStyle: .bullets),
        "wissen": CategoryOptions(textProcessing: .polished, corrects: true, polishStyle: .concise),

        // Eigener Text, nur korrigiert, mit Fristen
        "termine": CategoryOptions(corrects: true, detectsDeadlines: true),
        "arbeit": CategoryOptions(corrects: true, detectsDeadlines: true),
        "uni": CategoryOptions(corrects: true, detectsDeadlines: true),
        "finanzen": CategoryOptions(corrects: true, detectsDeadlines: true),
        "gesundheit": CategoryOptions(corrects: true, detectsDeadlines: true),
        "auto": CategoryOptions(corrects: true, detectsDeadlines: true),
        "reisen": CategoryOptions(corrects: true, detectsDeadlines: true),
        "ausfluege": CategoryOptions(corrects: true, detectsDeadlines: true),
        "geschenke": CategoryOptions(corrects: true, detectsDeadlines: true),

        // Eigener Text, nur korrigiert
        "sport": CategoryOptions(corrects: true),
        "garten": CategoryOptions(corrects: true),
        "kleidung": CategoryOptions(corrects: true),
        "haustiere": CategoryOptions(corrects: true),

        // Code und Befehle müssen Zeichen für Zeichen stimmen: nie korrigieren.
        "coding": CategoryOptions(),

        // Zugangsdaten sind sensibel: gesperrt (Feature I25), solange die Sperre eingeschaltet ist.
        "passwoerter": CategoryOptions(isLocked: true),

        // Bewusst Original, ohne Eintrag: gedanken, traeume, zitate, kreativ, musik
        // (Songtexte), personen (Namen, Nummern), links (URLs).
    ]

    /// Zusammengelegte Kategorien: alte Kennung → neue. Gespeicherte Auswahl,
    /// Beispiele, Notizen und Widgets werden beim Laden umgeschrieben.
    public static let mergedIDs: [String: String] = ["projekte": "business"]

    /// Aktuelle Kennung, auch für Kennungen zusammengelegter Kategorien.
    public static func currentID(for id: String) -> String {
        mergedIDs[id] ?? id
    }

    public static func category(withID id: String) -> NoteCategory? {
        lookup[id]
    }

    private static let lookup = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
}
