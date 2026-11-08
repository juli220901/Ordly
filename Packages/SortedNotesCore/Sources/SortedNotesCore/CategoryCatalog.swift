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
                     hint: "Dinge, die man kaufen will, Lebensmittel, Drogerie, Besorgungen"),
        NoteCategory(id: "todo", name: "To-dos", symbol: "checklist",
                     hint: "Aufgaben, die man erledigen muss"),
        NoteCategory(id: "termine", name: "Termine & Erinnerungen", symbol: "calendar",
                     hint: "Nur mit konkretem Datum, Wochentag oder Uhrzeit: Verabredungen, Fristen, Geburtstage"),
        NoteCategory(id: "business", name: "Business-Ideen", symbol: "lightbulb",
                     hint: "Geschäftsideen, Start-up-Ideen, Produktideen, Ideen zum Geldverdienen"),
        NoteCategory(id: "projekte", name: "Projektideen", symbol: "hammer",
                     hint: "Private Projekte, Basteln, Heimwerken, Programmieren"),
        NoteCategory(id: "filme", name: "Filme & Serien", symbol: "film",
                     hint: "Filme und Serien, die man schauen will oder gesehen hat"),
        NoteCategory(id: "buecher", name: "Bücher", symbol: "book",
                     hint: "Bücher, die man lesen will, Leseeindrücke, Autoren"),
        NoteCategory(id: "musik", name: "Musik", symbol: "music.note",
                     hint: "Songs, Alben, Künstler, Konzerte"),
        NoteCategory(id: "podcasts", name: "Podcasts", symbol: "mic",
                     hint: "Podcasts und Folgen, die man hören will"),
        NoteCategory(id: "spiele", name: "Spiele", symbol: "gamecontroller",
                     hint: "Videospiele, Brettspiele, Spieleideen"),
        NoteCategory(id: "rezepte", name: "Rezepte & Kochen", symbol: "fork.knife",
                     hint: "Rezepte, Gerichte zum Nachkochen, Kochideen"),
        NoteCategory(id: "restaurants", name: "Restaurants & Cafés", symbol: "cup.and.saucer",
                     hint: "Restaurants, Cafés und Bars, die man ausprobieren will"),
        NoteCategory(id: "reisen", name: "Reisen", symbol: "airplane",
                     hint: "Reiseziele, Urlaubsplanung, Packlisten"),
        NoteCategory(id: "ausfluege", name: "Ausflüge & Events", symbol: "ticket",
                     hint: "Ausflugsziele, Veranstaltungen, Freizeitideen"),
        NoteCategory(id: "geschenke", name: "Geschenkideen", symbol: "gift",
                     hint: "Geschenkideen für andere Personen"),
        NoteCategory(id: "wuensche", name: "Wunschliste", symbol: "star",
                     hint: "Dinge, die man sich selbst wünscht oder irgendwann kaufen möchte"),
        NoteCategory(id: "arbeit", name: "Arbeit", symbol: "briefcase",
                     hint: "Berufliches, Meetings, Kollegen, Aufgaben im Job"),
        NoteCategory(id: "uni", name: "Schule & Uni", symbol: "graduationcap",
                     hint: "Vorlesungen, Hausaufgaben, Prüfungen, Lernstoff"),
        NoteCategory(id: "wissen", name: "Wissen & Fakten", symbol: "brain.head.profile",
                     hint: "Interessante Fakten, Dinge, die man gelernt hat oder nachschlagen will"),
        NoteCategory(id: "zitate", name: "Zitate & Sprüche", symbol: "quote.bubble",
                     hint: "Zitate, Sprüche, schöne Formulierungen"),
        NoteCategory(id: "gedanken", name: "Gedanken & Tagebuch", symbol: "text.book.closed",
                     hint: "Persönliche Gedanken, Gefühle, Tagebucheinträge, Reflexionen"),
        NoteCategory(id: "traeume", name: "Träume", symbol: "moon.stars",
                     hint: "Nächtliche Träume, die man festhalten will"),
        NoteCategory(id: "ziele", name: "Ziele & Vorsätze", symbol: "flag",
                     hint: "Persönliche Ziele, Vorsätze, Gewohnheiten"),
        NoteCategory(id: "gesundheit", name: "Gesundheit", symbol: "heart",
                     hint: "Arzttermine, Symptome, Medikamente, Wohlbefinden"),
        NoteCategory(id: "sport", name: "Sport & Fitness", symbol: "figure.run",
                     hint: "Training, Workouts, Sportziele"),
        NoteCategory(id: "finanzen", name: "Finanzen", symbol: "eurosign",
                     hint: "Geld, Ausgaben, Verträge, Rechnungen, Steuern"),
        NoteCategory(id: "haushalt", name: "Haushalt & Wohnung", symbol: "house",
                     hint: "Putzen, Reparaturen, Einrichtung, Dinge für die Wohnung"),
        NoteCategory(id: "garten", name: "Garten & Pflanzen", symbol: "leaf",
                     hint: "Garten, Zimmerpflanzen, Pflanzenpflege"),
        NoteCategory(id: "kleidung", name: "Kleidung & Mode", symbol: "tshirt",
                     hint: "Kleidung, Outfits, Mode"),
        NoteCategory(id: "auto", name: "Auto & Mobilität", symbol: "car",
                     hint: "Auto, Fahrrad, Werkstatt, Verkehr"),
        NoteCategory(id: "haustiere", name: "Haustiere", symbol: "pawprint",
                     hint: "Haustiere, Tierarzt, Futter"),
        NoteCategory(id: "personen", name: "Personen & Kontakte", symbol: "person.2",
                     hint: "Infos über Personen, Namen, Kontaktdaten, Leute, die man anrufen will"),
        NoteCategory(id: "kreativ", name: "Kreative Ideen", symbol: "paintpalette",
                     hint: "Ideen für Texte, Bilder, Musik, Videos, Kunst"),
        NoteCategory(id: "links", name: "Links & Apps", symbol: "link",
                     hint: "Webseiten, Links, Apps und Tools, die man sich anschauen will"),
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
    public static let defaultOptions: [String: CategoryOptions] = [
        "einkauf": CategoryOptions(display: .checklist, textProcessing: .shortened, groupsByAisle: true),
        "todo": CategoryOptions(display: .checklist, textProcessing: .original, detectsDeadlines: true),
        "termine": CategoryOptions(detectsDeadlines: true),
        "filme": CategoryOptions(display: .text, textProcessing: .shortened),
        "buecher": CategoryOptions(display: .text, textProcessing: .shortened),
    ]

    public static func category(withID id: String) -> NoteCategory? {
        lookup[id]
    }

    private static let lookup = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
}
