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
    private let roomID: String?
    private var chatService: SupabaseChatService?
    var peerLeft = false

    /// Who is typing right now. Fixed in QR mode, switchable in one-phone mode.
    private(set) var activeRole: ChatRole

    /// Whether the sign keys and the draft show the Arabic letter above each sign.
    var showsLetterLabels = true

    // Each person keeps their own unfinished message when the tab switches.
    /// The deaf person's draft, one entry per key pressed ("لا" is a single key) and " " for a space.
    private(set) var signDraft: [String] = []
    var deafKeyboardDraft = ""
    var hearingDraft = ""

    init(
        mode: ChatMode,
        localRole: ChatRole = .deaf,
        messages: [LiveChatMessage] = [],
        roomID: String? = nil
    ) {
        self.mode = mode
        self.activeRole = localRole
        self.messages = messages
        self.roomID = roomID

        if mode == .qr,
           let roomID,
           let roomUUID = UUID(uuidString: roomID) {
            let service = SupabaseChatService(
                roomID: roomUUID,
                localRole: localRole
            )
            self.chatService = service
            service.onMessage = { [weak self] message in
                self?.receive(message)
            }
            service.onPeerLeft = { [weak self] in
                self?.peerLeft = true
            }
            service.onRoomUnavailable = { [weak self] in
                self?.peerLeft = true
            }
            service.start()
        }
    }

    /// The active person's draft as plain text.
    var draftText: String {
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
        case .onePhone: "دور \(activeRole.personTitle) يكتب"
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

    func sendDeafKeyboardDraft() {
        let text = deafKeyboardDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        send(text)
        deafKeyboardDraft = ""
    }

    func send(_ text: String) {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }

        let message = LiveChatMessage(text: trimmedText, sender: activeRole)
        messages.append(message)

        guard mode == .qr else { return }
        chatService?.send(text: message.text, id: message.id)
    }

    private func receive(_ message: LiveChatMessage) {
        guard !messages.contains(where: { $0.id == message.id }) else { return }
        messages.append(message)
    }

    func end() {
        chatService?.end()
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
