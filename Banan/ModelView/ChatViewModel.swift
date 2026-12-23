import Foundation
import Observation

enum ChatMode {
    /// Two phones connected through a QR code.
    case qr
    /// Both people share the deaf person's phone.
    case onePhone
}

@MainActor @Observable
final class ChatViewModel {
    let mode: ChatMode
    private(set) var messages: [LiveChatMessage]

    /// Who is typing right now. Fixed in QR mode, switchable in one-phone mode.
    private(set) var activeRole: ChatRole

    /// Whether the sign keys and the draft show the Arabic letter above each sign.
    var showsLetterLabels = true

    // Each person keeps their own unfinished message when the tab switches.
    /// The deaf person's draft, one entry per key pressed ("لا" is a single key) and " " for a space.
    private(set) var signDraft: [String] = []
    var hearingDraft = ""

    init(mode: ChatMode, localRole: ChatRole = .deaf, messages: [LiveChatMessage] = []) {
        self.mode = mode
        self.activeRole = localRole
        self.messages = messages
    }

    /// The active person's draft as plain text.
    private var draftText: String {
        switch activeRole {
        case .deaf: signDraft.joined()
        case .hearing: hearingDraft
        }
    }

    var canSend: Bool {
        !draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var title: String {
        switch mode {
        case .qr: "محادثة مباشرة"
        case .onePhone: "محادثة على جوال واحد"
        }
    }

    var subtitle: String {
        switch mode {
        case .qr: "متصل الآن عبر الرمز"
        case .onePhone: "دور \(activeRole.title) يكتب"
        }
    }

    func selectRole(_ role: ChatRole) {
        guard mode == .onePhone else { return }
        activeRole = role
    }

    // MARK: Sign keyboard input

    func append(_ letter: String) {
        signDraft.append(letter)
    }

    func appendSpace() {
        guard let last = signDraft.last, last != " " else { return }
        signDraft.append(" ")
    }

    func deleteLast() {
        guard !signDraft.isEmpty else { return }
        signDraft.removeLast()
    }

    // MARK: Sending

    func send(_ text: String) {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }
        messages.append(LiveChatMessage(text: trimmedText, sender: activeRole))
    }

    func send() {
        guard canSend else { return }
        let text = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        send(text)
        switch activeRole {
        case .deaf: signDraft = []
        case .hearing: hearingDraft = ""
        }
    }
}
