import SwiftUI
import SwiftData
import Observation

@MainActor
@Observable
final class SettingsViewModel {
    private var modelContext: ModelContext?
    private var settings: UserSettings?
    private(set) var shortcuts: [StoredShortcut] = []

    var editedName = ""
    var showEditName = false
    var newEmoji = ""
    var newText = ""

    func configure(context: ModelContext) {
        modelContext = context

        if let existing = try? context.fetch(FetchDescriptor<UserSettings>()).first {
            settings = existing
        } else {
            let created = UserSettings()
            context.insert(created)
            settings = created
        }

        loadShortcuts()
        save()
    }

    private func loadShortcuts() {
        guard let modelContext else { return }

        let descriptor = FetchDescriptor<StoredShortcut>(
            sortBy: [SortDescriptor(\.createdAt)]
        )
        shortcuts = (try? modelContext.fetch(descriptor)) ?? []

        if shortcuts.isEmpty {
            for value in ShortcutDefaults.values {
                modelContext.insert(
                    StoredShortcut(
                        emoji: value.emoji,
                        text: value.text,
                        isEnabled: value.isEnabled
                    )
                )
            }
            save()
            shortcuts = (try? modelContext.fetch(descriptor)) ?? []
        }
    }

    private func save() {
        try? modelContext?.save()
    }

    var userName: String { settings?.userName ?? "" }
    var displayName: String { userName.isEmpty ? "أضيفي اسمك" : userName }
    var initial: String { userName.isEmpty ? "" : String(userName.prefix(1)) }

    func startEditingName() {
        editedName = userName
        showEditName = true
    }

    func saveName() {
        let trimmed = editedName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        settings?.userName = trimmed
        save()
    }

    var highContrastKeyboard: Bool {
        get { settings?.highContrastKeyboard ?? false }
        set {
            settings?.highContrastKeyboard = newValue
            save()
        }
    }

    var showLettersUnderSigns: Bool {
        get { settings?.showLettersUnderSigns ?? false }
        set {
            settings?.showLettersUnderSigns = newValue
            save()
        }
    }

    var speechRate: Double {
        get { settings?.speechRate ?? SpeechService.defaultRate }
        set {
            settings?.speechRate = newValue
            save()
        }
    }

    var showsCaptions: Bool {
        get { settings?.showsCaptions ?? false }
        set {
            settings?.showsCaptions = newValue
            save()
        }
    }

    var showsDraftCaption: Bool {
        get { settings?.showsDraftCaption ?? false }
        set {
            settings?.showsDraftCaption = newValue
            save()
        }
    }

    var canSave: Bool {
        !newEmoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func saveNewShortcut() {
        guard canSave, let modelContext else { return }

        let emoji = newEmoji.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = newText.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existing = shortcuts.first(where: { $0.emoji == emoji }) {
            existing.text = text
            existing.isEnabled = true
        } else {
            modelContext.insert(StoredShortcut(emoji: emoji, text: text))
        }

        save()
        newEmoji = ""
        newText = ""
        loadShortcuts()
    }

    func deleteShortcuts(at offsets: IndexSet) {
        guard let modelContext else { return }

        for index in offsets {
            modelContext.delete(shortcuts[index])
        }

        save()
        loadShortcuts()
    }

    func setEnabled(_ enabled: Bool, for shortcut: StoredShortcut) {
        shortcut.isEnabled = enabled
        save()
    }

    func logout() {
        guard let modelContext else { return }

        if let instructionState = try? modelContext.fetch(FetchDescriptor<InstructionState>()).first {
            instructionState.hasCompletedInstructions = false
            instructionState.completedAt = nil
        }

        let settingsRecords = (try? modelContext.fetch(FetchDescriptor<UserSettings>())) ?? []
        settingsRecords.forEach(modelContext.delete)

        let shortcutRecords = (try? modelContext.fetch(FetchDescriptor<StoredShortcut>())) ?? []
        shortcutRecords.forEach(modelContext.delete)

        let sessions = (try? modelContext.fetch(FetchDescriptor<HomeSession>())) ?? []
        sessions.forEach(modelContext.delete)

        try? modelContext.save()

        settings = nil
        shortcuts = []
        editedName = ""
        newEmoji = ""
        newText = ""
    }
}
