import SwiftUI
import SwiftData

@main struct Banan: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [
            HomeSession.self,
            InstructionState.self,
            StoredShortcut.self,
            UserSettings.self
        ])
    }
}
