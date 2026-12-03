import SwiftUI
import SwiftData

@main
struct ShelfApp: App {
    let container: ModelContainer

    init() {
        do {
            let schema = Schema([Item.self, LibraryShelf.self, Tag.self, Attachment.self, Board.self, BoardElement.self, SmartShelf.self])
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
        // No sample data: keep library clean on first launch.
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(container)
        }
        .defaultSize(width: 1180, height: 760)

        Settings {
            SettingsView()
                .modelContainer(container)
        }
    }
}
