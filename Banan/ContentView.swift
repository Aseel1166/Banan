import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \InstructionState.id) private var states: [InstructionState]

    @State private var selectedSession: HomeSession?

    private var hasCompletedInstructions: Bool {
        states.first?.hasCompletedInstructions ?? false
    }

    var body: some View {
        Group {
            if hasCompletedInstructions {
                HomeView { session in
                    selectedSession = session
                }
                .fullScreenCover(item: $selectedSession) { session in
                    ChatView(
                        viewModel: ChatViewModel(mode: chatMode(for: session)),
                        onEnd: {
                            selectedSession = nil
                        }
                    )
                }
            } else {
                InstructionsView()
            }
        }
        .preferredColorScheme(.light)
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            ensureDefaultShortcuts()
        }
    }

    private func chatMode(for session: HomeSession) -> ChatMode {
        session.method == .sameDevice ? .onePhone : .qr
    }

    private func ensureDefaultShortcuts() {
        let existing = (try? modelContext.fetch(FetchDescriptor<StoredShortcut>())) ?? []
        guard existing.isEmpty else { return }

        for value in ShortcutDefaults.values {
            modelContext.insert(
                StoredShortcut(
                    emoji: value.emoji,
                    text: value.text,
                    isEnabled: value.isEnabled
                )
            )
        }
        try? modelContext.save()
    }
}

#Preview("ContentView - Light / RTL") {
    ContentView()
        .modelContainer(for: [
            HomeSession.self,
            InstructionState.self,
            StoredShortcut.self,
            UserSettings.self
        ], inMemory: true)
}
