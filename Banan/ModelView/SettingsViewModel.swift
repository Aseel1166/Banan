import SwiftUI
import Combine

final class SettingsViewModel: ObservableObject {
    private let model: SettingsModel
    private var cancellables = Set<AnyCancellable>()

    // الاسم
    @Published var userName: String
    @Published var editedName = ""
    @Published var showEditName = false

    var displayName: String { userName.isEmpty ? "أضيفي اسمك" : userName }
    var initial: String { userName.isEmpty ? "" : String(userName.prefix(1)) }

    // الاختصارات
    @Published var shortcuts: [Shortcut] = []
    @Published var newEmoji = ""
    @Published var newText = ""

    // التفضيلات
    @Published var highContrastKeyboard: Bool
    @Published var showLettersUnderSigns: Bool

    init(model: SettingsModel = .shared) {
        self.model = model
        self.userName = model.userName
        self.shortcuts = model.shortcuts
        self.highContrastKeyboard = model.highContrastKeyboard
        self.showLettersUnderSigns = model.showLettersUnderSigns

        // أي تغيير في الـ View ينحفظ في الـ Model
        $userName
            .sink { model.userName = $0 }
            .store(in: &cancellables)
        $highContrastKeyboard
            .sink { model.highContrastKeyboard = $0 }
            .store(in: &cancellables)
        $showLettersUnderSigns
            .sink { model.showLettersUnderSigns = $0 }
            .store(in: &cancellables)
        model.$shortcuts
            .sink { [weak self] in self?.shortcuts = $0 }
            .store(in: &cancellables)
    }

    // MARK: - الاسم
    func startEditingName() {
        editedName = userName
        showEditName = true
    }

    func saveName() {
        let trimmed = editedName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        userName = trimmed
    }

    // MARK: - الاختصارات
    var canSave: Bool {
        !newEmoji.isEmpty &&
        !newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func saveNewShortcut() {
        guard canSave else { return }
        model.shortcuts.append(
            Shortcut(emoji: newEmoji,
                     text: newText.trimmingCharacters(in: .whitespacesAndNewlines))
        )
        newText = ""
        newEmoji = ""
    }

    func deleteShortcuts(at offsets: IndexSet) {
        model.shortcuts.remove(atOffsets: offsets)
    }

    func setEnabled(_ enabled: Bool, for shortcut: Shortcut) {
        guard let i = model.shortcuts.firstIndex(where: { $0.id == shortcut.id }) else { return }
        model.shortcuts[i].isEnabled = enabled
    }

    func logout() {
        // اكتبي هنا كود تسجيل الخروج
    }
}
