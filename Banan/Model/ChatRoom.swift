import Foundation

struct ChatRoom: Identifiable {
    let id: String

    init(id: String = UUID().uuidString) {
        self.id = id
    }

    /// HTTPS invocation URL for the App Clip experience.
    var clipURL: String {
        "https://aseel1166.github.io/chat?room=\(id)"
    }
}
