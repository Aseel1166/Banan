import Foundation
import Combine

// شكل الاختصار الواحد
struct Shortcut: Identifiable, Codable, Equatable {
    var id = UUID()
    var emoji: String
    var text: String
    var isEnabled: Bool = true
}

// البيانات المحفوظة (الاسم + الاختصارات + التفضيلات)
final class SettingsModel: ObservableObject {
    static let shared = SettingsModel()

    @Published var userName: String {
        didSet { UserDefaults.standard.set(userName, forKey: "user_name") }
    }
    @Published var shortcuts: [Shortcut] = [] {
        didSet { saveShortcuts() }
    }
    @Published var highContrastKeyboard: Bool {
        didSet { UserDefaults.standard.set(highContrastKeyboard, forKey: "pref_high_contrast") }
    }
    @Published var showLettersUnderSigns: Bool {
        didSet { UserDefaults.standard.set(showLettersUnderSigns, forKey: "pref_show_letters") }
    }

    /// الاختصارات المفعّلة فقط، هذي اللي تقرأها زميلتك في المحادثة
    var enabledShortcuts: [Shortcut] {
        shortcuts.filter { $0.isEnabled }
    }

    private let shortcutsKey = "user_shortcuts"

    private init() {
        let defaults = UserDefaults.standard
        self.userName = defaults.string(forKey: "user_name") ?? ""
        self.highContrastKeyboard = defaults.bool(forKey: "pref_high_contrast")
        self.showLettersUnderSigns = defaults.bool(forKey: "pref_show_letters")

        if let data = defaults.data(forKey: "user_shortcuts"),
           let items = try? JSONDecoder().decode([Shortcut].self, from: data) {
            self.shortcuts = items
        }
    }

    private func saveShortcuts() {
        if let data = try? JSONEncoder().encode(shortcuts) {
            UserDefaults.standard.set(data, forKey: shortcutsKey)
        }
    }
}
