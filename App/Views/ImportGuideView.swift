import SwiftUI
import UIKit

/// Feature I31: erklärt, wie man Apple Notizen über einen Kurzbefehl nach Ordly holt.
struct ImportGuideView: View {
    @Environment(\.openURL) private var openURL
    @State private var copied = false

    /// Beschreibung für den Assistenten in der Kurzbefehle-App.
    static let prompt = """
        Baue genau diese drei Schritte, ohne weitere Aktionen und ohne etwas anzuzeigen:
        1. „Notizen suchen“ ohne Filter, „Beschränken“ aus.
        2. „Mit jedem Objekt aus Notizen wiederholen“.
        3. Innerhalb der Wiederholung, also vor „Wiederholung beenden“: die Ordly-Aktion „Notiz in Ordly importieren“ mit Text = Eigenschaft „Text“ von „Objekt wiederholen“, Erstellt am = Eigenschaft „Erstellungsdatum“ von „Objekt wiederholen“, Ordner = Eigenschaft „Ordner“ von „Objekt wiederholen“.
        """

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: "square.and.arrow.down.on.square")
                        .font(.system(size: 40))
                        .foregroundStyle(.tint)
                    Text("Deine Apple Notizen in Ordly")
                        .font(.title2.bold())
                    Text("Apple erlaubt anderen Apps nicht, direkt auf deine Notizen zuzugreifen. Mit einem Kurzbefehl geht es trotzdem: Er liest alle Notizen aus und gibt sie einzeln an Ordly weiter. Den Kurzbefehl musst du nur einmal einrichten.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            Section {
                Step(number: 1, title: "Beschreibung kopieren") {
                    Text("Kopiere diesen Text. Er beschreibt den Kurzbefehl so, dass der Assistent in der Kurzbefehle-App ihn für dich baut.")
                    Text(Self.prompt)
                        .font(.footnote)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.tertiarySystemFill)))
                        .textSelection(.enabled)
                    Button(copied ? "Kopiert" : "Text kopieren", systemImage: copied ? "checkmark" : "doc.on.doc") {
                        UIPasteboard.general.string = Self.prompt
                        withAnimation { copied = true }
                    }
                    .buttonStyle(.bordered)
                }
                Step(number: 2, title: "Neuen Kurzbefehl anlegen") {
                    Text("Tippe unten auf „Kurzbefehle öffnen“. Fragt die App, was der Kurzbefehl tun soll, füge den kopierten Text ein und schicke ihn ab.")
                }
                Step(number: 3, title: "Ergebnis prüfen") {
                    Text("Der Assistent macht oft kleine Fehler. Der fertige Kurzbefehl muss so aussehen, genau in dieser Reihenfolge:")
                    ActionBlock(symbol: "note.text", color: .yellow, title: Text("\(ActionBlock.token("Notiz", repeated: false)) suchen"))
                    ActionBlock(symbol: "repeat", color: .gray, title: Text("Mit jedem Objekt aus \(ActionBlock.token("Notiz", repeated: false)) wiederholen"))
                    ActionBlock(
                        symbol: "square.and.arrow.down",
                        color: .orange,
                        title: Text("\(ActionBlock.token("Text")) in Ordly importieren"),
                        fields: [("Erstellt am", "Erstellungsdatum"), ("Ordner", "Ordner")],
                        indented: true
                    )
                    ActionBlock(symbol: "repeat", color: .gray, title: Text("Wiederholung beenden"))
                    Text("So behebst du die häufigsten Fehler:")
                    Fix(text: "Steht da „Notiz anzeigen“ oder eine andere Aktion? Mit ✕ löschen.")
                    Fix(text: "Steht die Ordly-Aktion unter „Wiederholung beenden“? Gedrückt halten und zwischen „wiederholen“ und „Wiederholung beenden“ ziehen.")
                    Fix(text: "Steht in der Ordly-Aktion nur grau „Text“? Antippen und „Objekt wiederholen“ einsetzen.")
                    Fix(text: "Wichtig: Tippe danach das blaue „Objekt wiederholen“ an und wähle die Eigenschaft „Text“. Sonst meldet Kurzbefehle „Keine Konvertierung von Notiz in Text“. Richtig ist es, wenn dort „Text in Ordly importieren“ mit blauem „Text“ steht.")
                    Fix(text: "Fehlen „Erstellt am“ und „Ordner“? Tippe in der Ordly-Aktion auf ›. Bei „Erstellt am“ „Objekt wiederholen“ einsetzen, antippen und „Erstellungsdatum“ wählen. Bei „Ordner“ genauso „Ordner“ wählen. Steht dort nur grau „Ordner“, ist noch nichts eingesetzt. Ohne Erstellungsdatum bekommen alle Notizen das Datum des Imports.")
                }
                Step(number: 4, title: "Ausführen") {
                    Text("Tippe auf ▶︎. Beim ersten Mal fragt iOS, ob der Kurzbefehl auf deine Notizen zugreifen darf. Bei vielen Notizen kann es etwas dauern.")
                    Fix(text: "Meldet iOS „Diese Aktion versucht, … Notizen-Objekte zu teilen. Dies ist nicht erlaubt“? Öffne Einstellungen → Apps → Kurzbefehle → Erweitert, schalte „Teilen großer Datenmengen erlauben“ ein und starte den Kurzbefehl erneut.")
                }
            } header: {
                Text("Kurzbefehl einrichten")
            }

            Section {
                Button("Kurzbefehle öffnen", systemImage: "square.2.layers.3d") {
                    if let url = URL(string: "shortcuts://create-shortcut") {
                        openURL(url)
                    }
                }
                .fontWeight(.semibold)
            }

            Section {
                DisclosureGroup("Kurzbefehl von Hand bauen") {
                    Step(number: 1, title: "Notizen suchen") {
                        Text("Tippe auf „Bearbeiten“ und füge die Aktion „Notizen suchen“ der Notizen-App hinzu. Lass die Filter leer, dann findet sie alle Notizen. „Beschränken“ bleibt aus.")
                    }
                    Step(number: 2, title: "Jede Notiz durchgehen") {
                        Text("Füge „Mit jedem Objekt wiederholen“ hinzu. Die Aktion übernimmt automatisch die gefundenen Notizen, darunter erscheint „Wiederholung beenden“.")
                    }
                    Step(number: 3, title: "An Ordly übergeben") {
                        Text("Suche nach „Ordly“ und ziehe „Notiz in Ordly importieren“ zwischen „Mit jedem Objekt aus Notiz wiederholen“ und „Wiederholung beenden“. Tippe auf „Text“, setze „Objekt wiederholen“ ein, tippe es nochmal an und wähle die Eigenschaft „Text“.")
                    }
                    Step(number: 4, title: "Datum und Ordner mitgeben") {
                        Text("Tippe in der Ordly-Aktion auf den Pfeil ›. Setze bei „Erstellt am“ „Objekt wiederholen“ ein, tippe es an und wähle „Erstellungsdatum“. Genauso bei „Ordner“, dort wählst du „Ordner“.")
                    }
                }
            } footer: {
                Text("Falls der Assistent nicht das Richtige baut oder du lieber selbst Aktionen zusammenstellst.")
            }

            Section("Was danach passiert") {
                Info(symbol: "folder", text: "Heißt ein Ordner in Apple Notizen genau wie eine deiner Kategorien, z. B. „Einkaufsliste“, landen seine Notizen direkt dort.")
                Info(symbol: "sparkles", text: "Alle anderen Notizen sortiert Ordly ein, sobald du die App öffnest. Du siehst sie solange unter „Noch nicht sortiert“.")
                Info(symbol: "calendar", text: "Importierte Notizen sortieren sich still ein: keine Rückmeldung pro Notiz und keine automatischen Kalendereinträge.")
            }

            Section("Gut zu wissen") {
                Info(symbol: "arrow.clockwise", text: "Du kannst den Kurzbefehl gefahrlos mehrmals ausführen. Bereits importierte Notizen überspringt Ordly, so kommen auch neue Notizen später dazu. Wurde eine Notiz beim Einsortieren unvollständig, stellt ein erneuter Import sie wieder her.")
                Info(symbol: "checkmark.shield", text: "Deine Apple Notizen bleiben unverändert. Ordly legt nur Kopien an.")
                Info(symbol: "lock", text: "Gesperrte Notizen gibt Apple nicht heraus. Entsperre sie vorher, wenn sie mit sollen.")
                Info(symbol: "photo", text: "Übernommen wird nur der Text. Fotos, Zeichnungen und der Haken-Status von Checklisten kommen nicht mit.")
            }
        }
        .navigationTitle("Apple Notizen importieren")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct Step<Content: View>: View {
    let number: Int
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Circle().fill(.tint))
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 6 }
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.headline)
                content
                    .font(.subheadline)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Nachgebauter Aktionsblock wie in der Kurzbefehle-App, damit man ihn wiedererkennt.
/// Eingesetzte Werte („Objekt wiederholen“ mit Eigenschaft) erscheinen blau wie dort.
private struct ActionBlock: View {
    let symbol: String
    let color: Color
    let title: Text
    /// Zusätzliche Felder, die nach Tippen auf › erscheinen: Name und eingesetzter Wert.
    var fields: [(name: String, value: String)] = []
    var indented = false

    /// Ein eingesetzter Wert, blau, bei „Objekt wiederholen“ mit dem Wiederholen-Symbol davor.
    static func token(_ text: String, repeated: Bool = true) -> Text {
        if repeated {
            return Text("\(Image(systemName: "repeat")) \(text)").foregroundStyle(.blue)
        }
        return Text(text).foregroundStyle(.blue)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(color))
                title
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.primary)
                if !fields.isEmpty {
                    Image(systemName: "chevron.down.circle")
                        .font(.footnote)
                        .foregroundStyle(.blue)
                }
            }
            .padding(10)
            ForEach(fields, id: \.name) { field in
                Divider()
                HStack {
                    Text(field.name)
                        .font(.footnote)
                    Spacer(minLength: 8)
                    Self.token(field.value)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.blue.opacity(0.12)))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.tertiarySystemFill)))
        .padding(.leading, indented ? 16 : 0)
    }
}

/// Ein Hinweis zum Beheben eines Fehlers im Kurzbefehl.
private struct Fix: View {
    let text: String

    var body: some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: "wrench.adjustable")
                .foregroundStyle(.tint)
        }
        .font(.subheadline)
    }
}

private struct Info: View {
    let symbol: String
    let text: String

    var body: some View {
        Label {
            Text(text)
                .font(.subheadline)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(.tint)
        }
    }
}
