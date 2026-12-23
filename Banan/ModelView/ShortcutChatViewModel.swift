import Foundation
import SwiftData
import Combine

@MainActor
final class ShortcutChatViewModel: ObservableObject {
    private var modelContext: ModelContext?

    @Published private(set) var shortcuts: [StoredShortcut] = []
    @Published private(set) var messages: [ChatMessage] = [
        .init(text: "السلام عليكم ممكن المنيو؟", sender: .first),
        .init(text: "وعليكم السلام، أكيد تفضل", sender: .second)
    ]

    var enabledShortcuts: [StoredShortcut] {
        shortcuts.filter(\.isEnabled)
    }

    func configure(context: ModelContext) {
        modelContext = context
        ensureDefaultShortcuts()
        loadShortcuts()
    }

    private func loadShortcuts() {
        guard let modelContext else { return }

        let descriptor = FetchDescriptor<StoredShortcut>(
            sortBy: [SortDescriptor(\.createdAt)]
        )
        shortcuts = (try? modelContext.fetch(descriptor)) ?? []
    }

    private func ensureDefaultShortcuts() {
        guard let modelContext else { return }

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

    func sendShortcut(_ shortcut: StoredShortcut) {
        send(shortcut.text)
    }

    func send(_ text: String) {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }
        messages.append(.init(text: trimmedText, sender: .first))
    }

    func addShortcut(emoji: String, text: String) {
        guard let modelContext else { return }

        let trimmedEmoji = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmoji.isEmpty, !trimmedText.isEmpty else { return }

        if let existing = shortcuts.first(where: { $0.emoji == trimmedEmoji }) {
            existing.text = trimmedText
            existing.isEnabled = true
        } else {
            modelContext.insert(StoredShortcut(emoji: trimmedEmoji, text: trimmedText))
        }

        try? modelContext.save()
        loadShortcuts()
    }
}
