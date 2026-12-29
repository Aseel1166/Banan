import Foundation

/// The two people in a chat.
enum ChatRole: Hashable {
    case deaf
    case hearing

    var title: String {
        switch self {
        case .deaf: "لغة الإشارة"
        case .hearing: "اللغة العربية"
        }
    }

    /// The person themselves, as in "the deaf person is typing".
    var personTitle: String {
        switch self {
        case .deaf: "الأصم"
        case .hearing: "السامع"
        }
    }
}

struct LiveChatMessage: Identifiable, Hashable {
    let id: UUID
    let text: String
    let sender: ChatRole

    init(id: UUID = UUID(), text: String, sender: ChatRole) {
        self.id = id
        self.text = text
        self.sender = sender
    }
}
