import Foundation

struct ChatRoom: Identifiable {
    let id: String

    init(id: String = UUID().uuidString) {
        self.id = id
    }

    // غيّري الدومين لرابط الـ App Clip حقكم
    var clipURL: String {
        "https://example.com/chat?room=\(id)"
    }
}
