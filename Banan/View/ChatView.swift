import SwiftUI
import SwiftData

/// Chat screen used for both QR chat and one-phone chat.
struct ChatView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \StoredShortcut.createdAt) private var shortcuts: [StoredShortcut]
    @Query private var userSettings: [UserSettings]
    @Bindable var viewModel: ChatViewModel
    var onEnd: () -> Void = {}
    /// Called when the shortcuts button is tapped. The shortcuts screen is built elsewhere.
    var onShortcutsTap: () -> Void = {}

    @FocusState private var isFieldFocused: Bool
    @State private var isConfirmingEnd = false
    @State private var listWidth: CGFloat = 390
    @State private var showShortcuts = false
    @State private var showPeerLeft = false
    @State private var deafKeyboardMode: DeafKeyboardMode = .sign

    private enum DeafKeyboardMode {
        case sign
        case arabic
    }

    /// Size of the round buttons around the input box (send, speak, shortcuts).
    private let actionButtonSize: CGFloat = 44

    private var showsLetterLabels: Bool {
        userSettings.first?.showLettersUnderSigns ?? false
    }

    private var highContrastKeyboard: Bool {
        userSettings.first?.highContrastKeyboard ?? false
    }

    private var speechRate: Double {
        userSettings.first?.speechRate ?? SpeechService.defaultRate
    }

    private var activeDraftText: String {
        if viewModel.activeRole == .deaf, deafKeyboardMode == .arabic {
            return viewModel.deafKeyboardDraft
        }
        return viewModel.draftText
    }

    private var canSendActiveDraft: Bool {
        !activeDraftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            ChatHeader(
                title: viewModel.title,
                subtitle: viewModel.subtitle,
                onExit: { isConfirmingEnd = true }
            )

            if viewModel.mode == .onePhone {
                RoleSwitcher(selection: viewModel.activeRole, onSelect: viewModel.selectRole)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
            }

            messageList

            // The input bar and keyboard keep their size; the message list gives up space first.
            inputBar
                .layoutPriority(1)

            if viewModel.activeRole == .deaf {
                if showShortcuts {
                    ChatShortcutPanel(shortcuts: shortcuts) { shortcut in
                        viewModel.send(shortcut.text)
                    }
                    .layoutPriority(1)
                } else if deafKeyboardMode == .sign {
                    SignKeyboardView(
                        showsLetterLabels: showsLetterLabels,
                        highContrast: highContrastKeyboard,
                        onLetter: viewModel.append,
                        onSpace: viewModel.appendSpace,
                        onDelete: viewModel.deleteLast,
                        onSwitchToNormalKeyboard: {
                            deafKeyboardMode = .arabic
                            isFieldFocused = true
                        }
                    )
                    .layoutPriority(1)
                }
            }
        }
        .background(BananTheme.background)
        .environment(\.layoutDirection, .rightToLeft)
        // Custom alerts: the system ones would start the Arabic text from the left.
        .bananAlert(
            "إنهاء المحادثة",
            message: "هل أنت متأكد أنك تريد إنهاء المحادثة؟",
            isPresented: $isConfirmingEnd,
            buttons: [
                BananAlertButton(title: "إلغاء", role: .cancel),
                BananAlertButton(title: "تأكيد", role: .destructive) {
                    viewModel.end()
                    onEnd()
                }
            ]
        )
        .bananAlert(
            "انتهت المحادثة",
            message: "الطرف الآخر خرج من المحادثة.",
            isPresented: $showPeerLeft,
            buttons: [BananAlertButton(title: "حسنًا", action: onEnd)]
        )
        .onChange(of: viewModel.peerLeft) {
            showPeerLeft = viewModel.peerLeft
        }
        .onChange(of: deafKeyboardMode) {
            isFieldFocused = deafKeyboardMode == .arabic && viewModel.activeRole == .deaf
        }
        .onDisappear { SpeechService.shared.stop() }
    }

    // The person looking at the screen decides how every message is shown:
    // as sign language for the deaf person, as plain text for the hearing person.
    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(viewModel.messages) { message in
                        MessageBubble(
                            message: message,
                            viewerRole: viewModel.activeRole,
                            showsLetterLabels: showsLetterLabels,
                            maxBubbleWidth: listWidth - 32 - MessageBubble.minSideGap,
                            onSpeak: { SpeechService.shared.speak(message.text, rate: speechRate) }
                        )
                    }
                }
                .padding()
            }
            .defaultScrollAnchor(.bottom)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { listWidth = $0 }
            .onChange(of: viewModel.messages.count) {
                guard let last = viewModel.messages.last else { return }
                withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
            }
        }
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            HStack(alignment: .bottom, spacing: 8) {
                sendButton
                // Only the deaf person's typed signs can be read aloud before sending.
                if viewModel.activeRole == .deaf {
                    speakButton
                }
                draftField
                    .frame(minHeight: actionButtonSize)
            }
            .padding(6)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 22))

            // Only the deaf person has shortcuts.
            if viewModel.activeRole == .deaf {
                shortcutsButton
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var draftField: some View {
        switch viewModel.activeRole {
        case .deaf:
            if deafKeyboardMode == .sign {
                // The sign keyboard types into the draft, so the field only displays it.
                SignDraftView(tokens: viewModel.signDraft, showsLetterLabels: showsLetterLabels)
            } else {
                deafArabicDraftField
            }
        case .hearing:
            // The vertical axis lets the field grow like the deaf person's field,
            // and keeps the text aligned to the right in Arabic.
            TextField("اكتب رسالتك", text: $viewModel.hearingDraft, axis: .vertical)
                .lineLimit(1...5)
                .multilineTextAlignment(.leading)
                .foregroundStyle(BananTheme.ink)
                .focused($isFieldFocused)
                .submitLabel(.send)
                .onSubmit { viewModel.send() }
                .onAppear { isFieldFocused = true }
        }
    }

    private var deafArabicDraftField: some View {
        TextField("اكتب رسالتك", text: $viewModel.deafKeyboardDraft, axis: .vertical)
            .lineLimit(1...5)
            .multilineTextAlignment(.leading)
            .foregroundStyle(BananTheme.ink)
            .focused($isFieldFocused)
            .submitLabel(.send)
            .onSubmit { viewModel.sendDeafKeyboardDraft() }
            .onAppear { isFieldFocused = true }
    }

    private var sendButton: some View {
        Button {
            if viewModel.activeRole == .deaf, deafKeyboardMode == .arabic {
                viewModel.sendDeafKeyboardDraft()
            } else {
                viewModel.send()
            }
        } label: {
            Image(systemName: "arrow.up")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: actionButtonSize, height: actionButtonSize)
                .background(BananTheme.primary, in: Circle())
        }
        .disabled(!canSendActiveDraft)
        .opacity(canSendActiveDraft ? 1 : 0.4)
        .accessibilityLabel("إرسال")
    }

    /// Reads the draft aloud before it is sent.
    private var speakButton: some View {
        Button {
            SpeechService.shared.speak(activeDraftText, rate: speechRate)
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.body.weight(.semibold))
                .foregroundStyle(BananTheme.primary)
                .frame(width: actionButtonSize, height: actionButtonSize)
                .background(BananTheme.primary.opacity(0.12), in: Circle())
        }
        .disabled(!canSendActiveDraft)
        .opacity(canSendActiveDraft ? 1 : 0.4)
        .accessibilityLabel("نطق الرسالة")
    }

    private var shortcutsButton: some View {
        Button {
            withAnimation(.snappy) {
                showShortcuts.toggle()
            }
        } label: {
            Image(systemName: "chevron.up")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: actionButtonSize, height: actionButtonSize)
                .background(BananTheme.primary, in: Circle())
        }
        .accessibilityLabel("الاختصارات")
        .accessibilityValue(showShortcuts ? "مفتوحة" : "مغلقة")
    }
}


private struct ChatShortcutPanel: View {
    let shortcuts: [StoredShortcut]
    let onSend: (StoredShortcut) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(shortcuts.filter(\.isEnabled)) { shortcut in
                    Button {
                        onSend(shortcut)
                    } label: {
                        VStack(spacing: 4) {
                            Text(shortcut.emoji)
                                .font(.system(size: 34))
                            Text(shortcut.text)
                                .font(.caption)
                                .lineLimit(1)
                        }
                        .frame(width: 110, height: 72)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(shortcut.text)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .background(BananTheme.deafBubble)
    }
}

// MARK: - Header

private struct ChatHeader: View {
    let title: String
    let subtitle: String
    let onExit: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "person.fill")
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(BananTheme.primary, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(BananTheme.ink)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(BananTheme.primary)
            }

            Spacer()

            Button(action: onExit) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .foregroundStyle(BananTheme.exitTint)
                    .frame(width: 38, height: 38)
                    .background(BananTheme.exitTint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityLabel("إنهاء المحادثة")
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }
}

// MARK: - Deaf / hearing switch

private struct RoleSwitcher: View {
    let selection: ChatRole
    let onSelect: (ChatRole) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach([ChatRole.deaf, .hearing], id: \.self) { role in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { onSelect(role) }
                } label: {
                    Text(role.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(selection == role ? .white : BananTheme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background {
                            if selection == role {
                                Capsule().fill(BananTheme.primary)
                            }
                        }
                }
                .accessibilityAddTraits(selection == role ? .isSelected : [])
            }
        }
        .padding(3)
        .background(BananTheme.deafBubble, in: Capsule())
    }
}

// MARK: - Messages

struct MessageBubble: View {
    /// Space always kept free on the side opposite the sender.
    static let minSideGap: CGFloat = 60

    let message: LiveChatMessage
    /// Who is looking at the screen, which decides whether the message is signs or text.
    let viewerRole: ChatRole
    var showsLetterLabels = true
    /// The most width the bubble may take, padding included.
    let maxBubbleWidth: CGFloat
    /// Reads the message aloud from the small button beside the bubble. `nil` hides the button.
    var onSpeak: (() -> Void)? = nil

    private var isDeaf: Bool { message.sender == .deaf }

    /// The speak button and its margins sit inside the gap kept free beside the bubble.
    private static let speakButtonSize: CGFloat = 32
    private static let speakSlot: CGFloat = speakButtonSize + 12

    /// What is left of the free gap once the speak button has taken its room.
    private var sideGap: CGFloat {
        onSpeak == nil ? Self.minSideGap : Self.minSideGap - Self.speakSlot
    }

    var body: some View {
        HStack(spacing: 0) {
            if !isDeaf {
                Spacer(minLength: sideGap)
                speakButton
            }

            content
                .background(
                    isDeaf ? BananTheme.deafBubble : BananTheme.primary,
                    in: RoundedRectangle(cornerRadius: 18)
                )

            if isDeaf {
                speakButton
                Spacer(minLength: sideGap)
            }
        }
    }

    /// A small version of the speak button next to the input box, on the side facing the empty space.
    @ViewBuilder
    private var speakButton: some View {
        if let onSpeak {
            Button(action: onSpeak) {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(BananTheme.primary)
                    .frame(width: Self.speakButtonSize, height: Self.speakButtonSize)
                    .background(BananTheme.primary.opacity(0.12), in: Circle())
            }
            .padding(.horizontal, 6)
            .accessibilityLabel("نطق الرسالة")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewerRole {
        case .hearing:
            Text(message.text)
                .foregroundStyle(isDeaf ? BananTheme.ink : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
        case .deaf:
            let padding: CGFloat = 8
            SignTextView(
                layout: SignTextLayout(
                    tokens: SignAlphabet.tokens(from: message.text),
                    maxWidth: maxBubbleWidth - padding * 2,
                    maxLines: 4,
                    showsLabels: showsLetterLabels
                ),
                showsLabels: showsLetterLabels
            )
            .padding(padding)
        }
    }
}

// MARK: - Previews

private let previewMessages = [
    LiveChatMessage(text: "السلام عليكم ممكن المنيو؟", sender: .deaf),
    LiveChatMessage(text: "وعليكم السلام، أكيد تفضل", sender: .hearing),
    LiveChatMessage(text: "ابي قهوة اليوم", sender: .deaf)
]

#Preview("QR - الأصم") {
    ChatView(viewModel: ChatViewModel(mode: .qr, localRole: .deaf, messages: previewMessages))
}

#Preview("QR - الأصم يكتب") {
    let viewModel = ChatViewModel(mode: .qr, localRole: .deaf, messages: previewMessages)
    ["م", "ر", "ح", "ب", "ا"].forEach(viewModel.append)
    return ChatView(viewModel: viewModel)
}

#Preview("QR - الأصم يكتب جملة طويلة") {
    let viewModel = ChatViewModel(mode: .qr, localRole: .deaf, messages: previewMessages)
    "ممكن ابي قهوة سعودة بالهيل مع شوية سكر لو سمحت"
        .map(String.init)
        .forEach { $0 == " " ? viewModel.appendSpace() : viewModel.append($0) }
    return ChatView(viewModel: viewModel)
}

#Preview("QR - السامع") {
    ChatView(viewModel: ChatViewModel(mode: .qr, localRole: .hearing, messages: previewMessages))
}

#Preview("جوال واحد") {
    ChatView(viewModel: ChatViewModel(mode: .onePhone, messages: previewMessages))
}
