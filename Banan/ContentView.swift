import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \InstructionState.id) private var states: [InstructionState]

    @State private var selectedSession: HomeSession?
    @State private var localRole: ChatRole = .deaf
    @AppStorage("isDarkModeEnabled") private var isDarkModeEnabled = false

    private var hasCompletedInstructions: Bool {
        states.first?.hasCompletedInstructions ?? false
    }

    var body: some View {
        Group {
            if hasCompletedInstructions {
                HomeView { session in
                    localRole = .deaf
                    selectedSession = session
                }
                .fullScreenCover(item: $selectedSession) { session in
                    ChatView(
                        viewModel: ChatViewModel(
                            mode: chatMode(for: session),
                            localRole: localRole,
                            roomID: session.method == .qrCode ? session.id.uuidString : nil
                        ),
                        onEnd: {
                            selectedSession = nil
                        }
                    )
                }
            } else {
                InstructionsView()
            }
        }
        .preferredColorScheme(isDarkModeEnabled ? .dark : .light)
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            ensureDefaultShortcuts()
        }
        .onOpenURL { url in
            openInvitation(url)
        }
    }

    private func openInvitation(_ url: URL) {
        guard (url.scheme == "banan" ||
               url.host == "aseel1166.github.io"),
              url.path == "/chat" || url.host == "chat",
              let roomID = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?
                .first(where: { $0.name == "room" })?
                .value,
              let id = UUID(uuidString: roomID)
        else { return }

        let descriptor = FetchDescriptor<HomeSession>(
            predicate: #Predicate { $0.id == id }
        )
        let session = (try? modelContext.fetch(descriptor).first)
            ?? HomeSession(id: id, method: .qrCode)

        if session.modelContext == nil {
            modelContext.insert(session)
            try? modelContext.save()
        }

        localRole = .hearing
        selectedSession = session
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
