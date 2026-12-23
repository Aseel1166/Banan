import SwiftUI
import SwiftData

@main struct Banan: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.light)
        }
        .modelContainer(for: [
            HomeSession.self,
            InstructionState.self,
            StoredShortcut.self,
            UserSettings.self
        ])
    }
}
