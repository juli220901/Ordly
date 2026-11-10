# Feature-Schalter

Jede Zusatzfunktion lässt sich in der App unter **Einstellungen → Funktionen**
ausschalten. Die Schalter kommen alle aus `AppFeature`
(`Packages/SortedNotesCore/Sources/SortedNotesCore/AppFeature.swift`).
Im Code sind die Stellen mit `Feature <ID>` markiert, z. B. `Feature I17`:

```bash
grep -rn "Feature I17" App Packages
```

## Übersicht

| ID | Schalter (`AppFeature`) | Standard | Wo im Code |
| --- | --- | --- | --- |
| F6 | `automaticSorting` – Automatisch sortieren | an | `SortingCoordinator.pendingNotes()` |
| I1 | `splitNotes` – Notizen aufteilen | an | `NoteSplitting.swift`, `SortingCoordinator.classify` (nur Notizen bis `maxSplitLength` Zeichen, Teile müssen wörtlich im Original stehen) |
| I21 | `categorySuggestions` – Neue Kategorien vorschlagen | an | `CategorySuggestion.swift`, `SortingCoordinator` (Kategorie-Vorschläge), `CategoriesView` (`CategorySuggestionBanner`), `FoundationModelsCategorySuggester` |
| I33 | `resortOther` – Sonstiges neu sortieren | an | `SortingCoordinator.resortOther` (`quietNoteIDs`), `NotesListView` (Knopf in „Sonstiges“), `CategoriesView` (`ResortBanner`, `SettingsKey.resortCategorySnapshot`) |
| I35 | `otherSuggestions` – Vorschläge in Sonstiges | an | `NoteSorter.strictDecision` (`strict`, `Decision.suggestionIDs`), `Assignment.suggestionIDs`, `Note.suggestedCategoryIDs`, `SortingCoordinator.classify` (streng für importierte und neu sortierte Notizen), `NotesListView` und `NoteDetailView` (`SuggestedCategoryButtons`). Ausgeschaltet bleibt die strenge Prüfung, nur die Knöpfe fehlen |
| I36 | `resortAll` – Alle Notizen neu sortieren | an | `SortingCoordinator.resortAll` (`resortableNotes`: ohne von Hand verschobene, über den Ordner zugeordnete, abgehakte und gesperrte), `SettingsView` (Knopf unter Kategorien). Sortiert still und streng wie I33/I35 |
| F3 | `sortButton` – Einsortieren-Knopf | an | `MainView` (Toolbar) |
| – | `sortingFeedback` – Rückmeldung nach dem Sortieren | an | `MainView` (`SortingToast`) |
| I17 | `quickChange` – „Ändern“ in der Rückmeldung | an | `MainView` (`SortingToast`), `SortingCoordinator.changeCategory` |
| F5 | `askWhenUnsure` – Rückfrage bei Unsicherheit | aus | `NoteSorter.decision` (`withAlternative`), `Assignment.alternativeID`, `SortingCoordinator.classify` (`SortResult.alternative`), `MainView` (`SortingToast`, „Oder …?“) |
| I39 | `textLists` – Listen im Editor | an | `NoteTextFormat.swift` (`ListLine`, `ListMarker`, Fortsetzen, Kürzel, `normalizedImport`), `EditorView` (`LinedTextView`: `insertText`, Leiste über der Tastatur, Kreise als Symbole, `CheckboxTapRecognizer`), `SortingCoordinator.importNote` und `formatImportedNotes` (einmalig, `SettingsKey.importFormatVersion`), `NoteItemSplitter.clean`. Ausgeschaltet fehlen Leiste, Fortsetzen und Kürzel; vorhandene Listen werden weiter dargestellt und lassen sich abhaken |
| F6 | `favoritesBar` – Favoritenleiste | aus | `MainView` (`FavoritesBar`), `FavoritesSettingsView` |
| I19 | `mergeDuplicates` – Gleiche Einträge zusammenfassen | an | `ChecklistGrouping.swift`, `ChecklistView.entries(for:)` |
| I20 | `aisleGrouping` – Nach Abteilungen gruppieren | an | `Aisle.swift`, `NoteProcessor.aisles`, `ChecklistView`, `FoundationModelsAisleAssigner`, `ListItem.section`, Option `groupsByAisle` |
| I23 | `deadlines` – Fristen erkennen | an | `DeadlineParser.swift`, `Note.deadline(using:)`, `DeadlineBadge`, Option `detectsDeadlines` |
| I26 | `pinning` – Notizen anheften | an | `Note.isPinned`, `NotesListView` (Abschnitt „Angeheftet“), `NoteDetailView` |
| I24 | `similarNotes` – Ähnliche Notizen erkennen | an | `SimilarNotes.swift`, `NotesListView` (`SimilarNotesBanner`) |
| I4 | `search` – Suche | an | `CategoriesView` |
| I29 | `allNotes` – Alle Notizen | an | `AllNotesView`, `CategoriesView` (Eintrag oben), `Route.allNotes` |
| I30 | `newNoteButton` – Neue Notiz aus den Listen | an | `NoteListStyle.swift` (`NoteListToolbar`, `startNewNote`), `MainView` (`.environment(\.startNewNote)`) |
| I32 | `manageCategories` – Kategorien in der Übersicht verwalten | an | `CategoriesView` (letzter Abschnitt), `CategorySelectionView`, `CustomCategoryForm` |
| I37 | `arrangeCategories` – Kategorien anordnen | an | `CategoryConfiguration` (`categoryOrder`, `pinnedCategoryIDs`, `arranged`, `pinned(among:)`, `reorderCategories`, `reorderPinned`, `setPinned(_:forCategory:)`), `CategoriesView` (Abschnitt „Angeheftet“, `EditButton`, `onMove`, `pinButton`). Gilt nur für die Übersicht, das Sprachmodell sieht weiter `activeCategories` |
| I5 | `trash` – Papierkorb | an | `Note.deletedAt`, `TrashView`, `SortingCoordinator` (Papierkorb) |
| I22 | `reminders` – Wiedervorlage | an | `ReminderPreset.swift`, `Reminders.swift`, `ReminderMenu`, `ReminderNoteView`, `Note.remindAt` |
| F7 | `calendarEvents` – Termine in den Kalender | an | `AppointmentDetector.swift`, `Note.appointment()`, `CalendarEvents.swift` (`EventEditView`, `CalendarMenuButton`, `CalendarSuggestionBar`), `MainView` (`SortingToast`), `SortingCoordinator.calendarDraft(for:)`, `Note.calendarEventAddedAt`, Einstellung `CalendarEntryMode` (`CalendarModePicker`, `CalendarWriter`, `SortingCoordinator.addAppointmentAutomatically`), `NSCalendarsWriteOnlyAccessUsageDescription` in `project.yml` |
| I25 | `categoryLock` – Kategorien sperren | an | `SortingCoordinator` (gesperrte Kategorien), `LockedCategoryView`, Option `isLocked`, `NSFaceIDUsageDescription` in `project.yml` |
| I28 | `introduction` – Einführung beim ersten Start | an | `OnboardingView` (`IntroductionView`) |
| I38 | `featureTour` – Funktionen-Tour | an | `FeatureTour.swift` (Stationen, `hiddenFeatures`), `FeatureTourView`, `SettingsView` (Eintrag ganz oben), Demo-Szene `tour` (`-tourStep <Station>`). Jede neue Funktion braucht eine Station oder einen Eintrag in `hiddenFeatures`, sonst schlägt `everyFeatureIsInTheTour` fehl |
| F8 | `images` – Fotos in Notizen | an | `Note.images`, `NoteImage`, `ImageContext.swift`, `ImageAnalyzer`, `NoteImages.swift` (`ImageStrip`, `AddImageMenuItems`), `DraftImages`, `MainView` (Toolbar), `NoteDetailView`, `SortingCoordinator` (Fotos auswerten, `addImages`), `NSCameraUsageDescription` und `NSPhotoLibraryAddUsageDescription` in `project.yml` |
| I11 | `archive` – Archiv | an | `Note.archivedAt`, `ArchiveView`, `NotesListView` (Wischen, Kontextmenü), `CategoriesView` (Abschnitt Archiv, Suche), `SortingCoordinator.archive` |
| I10 | `linkPreviews` – Link-Vorschau | an | `LinkDetection.swift`, `LinkPreviews.swift`, `NoteRow`, `NoteDetailView` |
| I3 | `remindersApp` – An Erinnerungen übergeben | an | `ReminderDraft.swift`, `RemindersExport.swift`, `ChecklistView` (Toolbar, Kontextmenü), `NotesListView`, `NoteDetailView`, `Note.remindersAddedAt`, `NSRemindersFullAccessUsageDescription` in `project.yml` |
| I6 | `widgets` – Widgets | an | Ziel `OrdlyWidgets` (`Widgets/`, Kategorie wählbar über `SelectCategoryIntent`/`WidgetCategory`), `WidgetSnapshot.swift` (`lists`, `list(forCategoryID:)`), `DeepLink.swift`, `WidgetSync`, `MainView.onOpenURL`, App Group in `project.yml` |
| I31 | `importNotes` – Import aus Apple Notizen | an | `NoteImport.swift`, `ImportNoteIntent` (Kurzbefehl-Aktion), `SortingCoordinator.importNote`, `Note.importKey`, Wiederherstellen zerlegter Notizen (`NoteImport.isFragment`, `SortingCoordinator.repair`), kein Aufteilen importierter Notizen, `ImportGuideView`, `SettingsView` (Anleitung), `AppDependencyManager` in `SortedNotesApp` |
| I12 | `iCloudSync` – iCloud-Sync | aus | `CloudSync`, `CategoryStore` (iCloud-Schlüsselspeicher), `SettingsView` (Hinweis), iCloud-Entitlements und `UIBackgroundModes` in `project.yml` |
| I18 | `processingLog` – Verarbeitungsprotokoll | aus | `ProcessingLog.swift`, `ProcessingLogStore`, `ProcessingLogView`, `SortingCoordinator.record` |

Ohne Schalter, immer da: Alle Daten löschen (I34, `DataReset`,
`SortingCoordinator.deleteEverything`, `CategoryStore.reset`, letzter Abschnitt
in `SettingsView`, mit Sicherheitsabfrage).

Ohne eigenen Schalter, weil pro Kategorie einstellbar: Ankreuzliste (F1),
Textbearbeitung (F2), Kürzen (F9). Lernen aus Korrekturen (I2) läuft immer
im Hintergrund.

Nicht umgesetzt: I27 (gemeinsame Liste). Baut auf iCloud-Sync (I12) auf.

Hinweise:
- **I12** wirkt erst beim nächsten Start, weil die Datenbank nur beim Start
  geöffnet wird. Damit CloudKit funktioniert, haben alle Felder der Modelle
  Standardwerte und alle Beziehungen sind optional. Das muss bei neuen
  Feldern so bleiben.
- **I6** und **I12** brauchen den bezahlten Apple-Developer-Account (App
  Group, iCloud). Ausgeschaltet bleiben die Widgets installiert und zeigen
  einen Hinweis.

## Eine Funktion ganz entfernen

1. Den Fall aus `AppFeature` löschen (Titel, Text, Symbol, Gruppe, Standardwert).
2. Bauen: Der Compiler zeigt jede Stelle, die den Fall noch benutzt.
3. Die Stellen aus der Tabelle oben entfernen (`grep -rn "Feature <ID>"`).
4. Reine Logik-Dateien im Swift Package (z. B. `DeadlineParser.swift`) samt
   Tests löschen.
5. Gespeicherte Felder (z. B. `Note.isPinned`) können im Modell bleiben; sie
   schaden nicht. Wer sie entfernt, sollte vorher prüfen, dass SwiftData die
   Datenbank migriert.
6. Die Zeile hier und den Status in `docs/FEATURES.md` anpassen.

Eine Funktion nur testweise abschalten: einfach den Standardwert in
`isEnabledByDefault` auf `false` setzen.
