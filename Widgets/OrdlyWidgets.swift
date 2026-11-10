import AppIntents
import SortedNotesCore
import SwiftUI
import WidgetKit

// Feature I6: Widgets für Home- und Sperrbildschirm. Die Daten schreibt die App
// (`WidgetSync`) als kleine Datei in die gemeinsame App Group.

@main
struct OrdlyWidgets: WidgetBundle {
    var body: some Widget {
        QuickNoteWidget()
        ChecklistWidget()
    }
}

// MARK: Daten

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct SnapshotProvider: TimelineProvider {
    static let preview = WidgetSnapshot(
        isEnabled: true,
        list: .init(categoryID: "einkauf", title: "Einkaufsliste", symbol: "cart",
                    items: ["Hafermilch", "Eier ×2", "Tomaten", "Basilikum"], openCount: 4),
        updatedAt: .now
    )

    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: .now, snapshot: Self.preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(SnapshotEntry(date: .now, snapshot: context.isPreview ? Self.preview : Self.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        // Neu geladen wird, wenn die App etwas ändert (`WidgetCenter.reloadAllTimelines`).
        completion(Timeline(entries: [SnapshotEntry(date: .now, snapshot: Self.load())], policy: .never))
    }

    static func load() -> WidgetSnapshot {
        guard let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.appGroupID)?
            .appendingPathComponent(WidgetSnapshot.fileName),
              let data = try? Data(contentsOf: url),
              let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            // Noch nie geöffnet: Widgets funktionieren trotzdem, nur ohne Liste.
            return WidgetSnapshot(isEnabled: true, list: nil, updatedAt: .now)
        }
        return snapshot
    }
}

/// Hinweis, wenn Widgets in Ordly ausgeschaltet sind.
private struct DisabledView: View {
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: "widget.small")
            Text("In Ordly unter Einstellungen → Widgets einschalten")
                .font(.caption2)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
    }
}

// MARK: Neue Notiz

struct QuickNoteWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "QuickNote", provider: SnapshotProvider()) { entry in
            QuickNoteView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(DeepLink.newNote.url)
        }
        .configurationDisplayName("Neue Notiz")
        .description("Öffnet das leere Blatt mit einem Tipp.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryInline])
    }
}

private struct QuickNoteView: View {
    let entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "square.and.pencil")
                    .font(.title2)
            }
            .accessibilityLabel("Neue Notiz")
        case .accessoryInline:
            Label("Neue Notiz", systemImage: "square.and.pencil")
        default:
            if entry.snapshot.isEnabled {
                VStack(alignment: .leading) {
                    Image(systemName: "square.and.pencil")
                        .font(.title)
                        .foregroundStyle(.tint)
                    Spacer()
                    Text("Neue Notiz")
                        .font(.headline)
                    Text("Schreib einfach los")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            } else {
                DisabledView()
            }
        }
    }
}

// MARK: Kategorie wählen

/// Eine Kategorie zur Auswahl in „Widget bearbeiten“. Die Auswahl kommt aus der
/// Datei, die die App schreibt, gesperrte Kategorien fehlen dort.
struct WidgetCategory: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Kategorie"
    static let defaultQuery = WidgetCategoryQuery()

    let id: String
    let name: String
    let symbol: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", image: .init(systemName: symbol))
    }
}

struct WidgetCategoryQuery: EntityQuery {
    private func all() -> [WidgetCategory] {
        SnapshotProvider.load().lists.map { WidgetCategory(id: $0.categoryID, name: $0.title, symbol: $0.symbol) }
    }

    func entities(for identifiers: [WidgetCategory.ID]) async throws -> [WidgetCategory] {
        all().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [WidgetCategory] {
        all()
    }
}

struct SelectCategoryIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Kategorie wählen"
    static let description = IntentDescription("Welche Kategorie das Widget zeigt.")

    /// Leer: die Einkaufsliste, sonst die erste Ankreuzliste.
    @Parameter(title: "Kategorie")
    var category: WidgetCategory?

    init() {}
}

struct CategoryEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    /// Gewählte, aber gerade nicht verfügbare Kategorie (gesperrt oder abgewählt).
    let isUnavailable: Bool
    let list: WidgetSnapshot.List?

    init(snapshot: WidgetSnapshot, categoryID: String?) {
        date = .now
        self.snapshot = snapshot
        list = snapshot.list(forCategoryID: categoryID)
        isUnavailable = categoryID != nil && list == nil
    }
}

struct CategoryProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CategoryEntry {
        CategoryEntry(snapshot: SnapshotProvider.preview, categoryID: nil)
    }

    func snapshot(for configuration: SelectCategoryIntent, in context: Context) async -> CategoryEntry {
        let snapshot = context.isPreview ? SnapshotProvider.preview : SnapshotProvider.load()
        return CategoryEntry(snapshot: snapshot, categoryID: context.isPreview ? nil : configuration.category?.id)
    }

    func timeline(for configuration: SelectCategoryIntent, in context: Context) async -> Timeline<CategoryEntry> {
        // Neu geladen wird, wenn die App etwas ändert (`WidgetCenter.reloadAllTimelines`).
        Timeline(entries: [CategoryEntry(snapshot: SnapshotProvider.load(), categoryID: configuration.category?.id)], policy: .never)
    }
}

// MARK: Kategorie

/// Kennung bleibt „Checklist“, damit vorhandene Widgets erhalten bleiben.
struct ChecklistWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Checklist", intent: SelectCategoryIntent.self, provider: CategoryProvider()) { entry in
            ChecklistWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(entry.list.map { DeepLink.category($0.categoryID).url } ?? DeepLink.newNote.url)
        }
        .configurationDisplayName("Kategorie")
        .description("Offene Einträge einer Ankreuzliste oder die neuesten Notizen einer Kategorie. Zum Wählen lange drücken und „Widget bearbeiten“.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

private struct ChecklistWidgetView: View {
    let entry: CategoryEntry
    @Environment(\.widgetFamily) private var family

    private var maximumRows: Int {
        switch family {
        case .accessoryRectangular: 2
        case .systemSmall: 4
        default: 4
        }
    }

    var body: some View {
        if !entry.snapshot.isEnabled {
            DisabledView()
        } else if let list = entry.list {
            content(for: list)
        } else {
            VStack(spacing: 4) {
                Image(systemName: entry.isUnavailable ? "lock" : "checklist")
                Text(entry.isUnavailable ? "Kategorie nicht verfügbar" : "Lange drücken, um eine Kategorie zu wählen")
                    .font(.caption)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func content(for list: WidgetSnapshot.List) -> some View {
        let items = list.items.prefix(family == .systemMedium ? maximumRows * 2 : maximumRows)
        let hidden = list.openCount - items.count

        VStack(alignment: .leading, spacing: family == .accessoryRectangular ? 1 : 4) {
            Label(list.title, systemImage: list.symbol)
                .font(family == .accessoryRectangular ? .headline : .subheadline.weight(.semibold))
                .foregroundStyle(family == .accessoryRectangular ? AnyShapeStyle(.primary) : AnyShapeStyle(.tint))
                .lineLimit(1)

            if items.isEmpty {
                Text(list.isChecklist ? "Alles erledigt" : "Noch keine Notizen")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if family == .systemMedium {
                let columns = [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)]
                LazyVGrid(columns: columns, alignment: .leading, spacing: 4) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        row(item, isChecklist: list.isChecklist)
                    }
                }
            } else if family == .accessoryRectangular {
                Text(items.joined(separator: ", "))
                    .font(.caption)
                    .lineLimit(2)
            } else {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    row(item, isChecklist: list.isChecklist)
                }
            }

            if hidden > 0, family != .accessoryRectangular {
                Text("+ \(hidden) weitere")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if family != .accessoryRectangular {
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func row(_ text: String, isChecklist: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: isChecklist ? "circle" : "doc.text")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.caption)
                .lineLimit(1)
        }
    }
}
