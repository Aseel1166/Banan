import Foundation
import SwiftData

enum ShortcutDefaults {
    static let values: [(emoji: String, text: String, isEnabled: Bool)] = [
        ("👋", "السلام عليكم ممكن المنيو؟", true),
        ("☕", "ابي قهوة اليوم", true),
        ("🙏", "شكراً لك!", true),
        ("❓", "ممكن تعيد كلامك؟", true),
        ("🚻", "وين دورة المياه؟", false)
    ]
}

@Model
final class StoredShortcut {
    @Attribute(.unique) var id: UUID
    var emoji: String
    var text: String
    var isEnabled: Bool
    var createdAt: Date

    init(id: UUID = UUID(), emoji: String, text: String,
         isEnabled: Bool = true, createdAt: Date = .now) {
        self.id = id
        self.emoji = emoji
        self.text = text
        self.isEnabled = isEnabled
        self.createdAt = createdAt
    }
}

@Model
final class UserSettings {
    var userName: String
    var highContrastKeyboard: Bool
    var showLettersUnderSigns: Bool
    // The default lets SwiftData add this to settings saved by older versions.
    var speechRate: Double = 0.5

    init(userName: String = "",
         highContrastKeyboard: Bool = false,
         showLettersUnderSigns: Bool = false,
         speechRate: Double = 0.5) {
        self.userName = userName
        self.highContrastKeyboard = highContrastKeyboard
        self.showLettersUnderSigns = showLettersUnderSigns
        self.speechRate = speechRate
    }
}
