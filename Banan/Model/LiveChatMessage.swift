import Foundation

/// The two people in a chat.
enum ChatRole: Hashable {
    case deaf
    case hearing

    var title: String {
        switch self {
        case .deaf: "الأصم"
        case .hearing: "السامع"
        }
    }
}

struct LiveChatMessage: Identifiable, Hashable {
    let id = UUID()
    let text: String
    let sender: ChatRole
}
