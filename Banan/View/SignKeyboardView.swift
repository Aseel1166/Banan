import SwiftUI

/// Keyboard where every key shows the sign for its Arabic letter or digit.
/// The keys under the letters switch to the numbers or the emojis; the globe below goes back to the normal keyboard.
struct SignKeyboardView: View {
    var showsLetterLabels = true
    var highContrast = false
    let onLetter: (String) -> Void
    let onSpace: () -> Void
    let onDelete: () -> Void
    var onSwitchToNormalKeyboard: () -> Void = {}

    private enum Page { case letters, numbers, symbols, emoji }

    @State private var page = Page.letters

    /// Symbols and punctuation, like the symbols page of the normal keyboard. They have no sign, so they are typed as text.
    private static let symbolRows: [[String]] = [
        ["-", "/", ":", "؛", "(", ")", "﷼", "&", "@", "\""],
        ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
        ["_", "\\", "|", "~", "<", ">", "$", "€", "¥", "•"],
        [".", "،", "؟", "!", "'"]
    ]

    private let spacing: CGFloat = 6
    private let keyHeight: CGFloat = 58

    /// Height of the four sign rows, matching the original keyboard size.
    private var keyBlockHeight: CGFloat { keyHeight * 4 + spacing * 3 }

    var body: some View {
        VStack(spacing: spacing) {
            switch page {
            case .letters: letterRows
            case .numbers: numberRows
            case .symbols: symbolRows
            case .emoji: emojiGrid
            }
            bottomRow
            switchRow
        }
        .padding(.horizontal, 6)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .background(BananTheme.keyboardBackground)
    }

    private var letterRows: some View {
        VStack(spacing: spacing) {
            ForEach(SignAlphabet.rows, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(row, id: \.self) { letter in
                        signKey(letter)
                    }
                }
                .frame(height: keyHeight)
            }
        }
    }

    private var symbolRows: some View {
        VStack(spacing: spacing) {
            ForEach(Self.symbolRows, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(row, id: \.self) { symbol in
                        symbolKey(symbol)
                    }
                }
                .frame(height: keyHeight)
            }
        }
    }

    private var numberRows: some View {
        VStack(spacing: spacing) {
            ForEach(SignAlphabet.digitRows, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(row, id: \.self) { digit in
                        signKey(digit)
                    }
                }
                .frame(height: (keyBlockHeight - spacing) / 2)
            }
        }
    }

    /// Every emoji grouped like the system keyboard, with a bar of categories to jump between them.
    private var emojiGrid: some View {
        let barHeight: CGFloat = 34
        return VStack(spacing: 4) {
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 4, pinnedViews: []) {
                        ForEach(EmojiCatalog.categories) { category in
                            Text(category.title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)
                                .id(category.id)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 8), spacing: 0) {
                                ForEach(category.emojis, id: \.self) { emoji in
                                    Button {
                                        onLetter(emoji)
                                    } label: {
                                        Text(emoji)
                                            .font(.title)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 44)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(KeyPressStyle())
                                    .accessibilityLabel(emoji)
                                }
                            }
                        }
                    }
                }
                .frame(height: keyBlockHeight - barHeight - 4)

                HStack(spacing: 0) {
                    ForEach(EmojiCatalog.categories) { category in
                        Button {
                            withAnimation { proxy.scrollTo(category.id, anchor: .top) }
                        } label: {
                            Image(systemName: category.symbol)
                                .font(.body)
                                .foregroundStyle(highContrast ? Color.white : BananTheme.ink.opacity(0.6))
                                .frame(maxWidth: .infinity)
                                .frame(height: barHeight)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(KeyPressStyle())
                        .accessibilityLabel(category.title)
                    }
                }
            }
        }
        .padding(.horizontal, 2)
        .background(highContrast ? Color.black : Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
        .frame(height: keyBlockHeight)
    }

    // Right to left: delete, the extra letters (or the symbols/numbers switch), space, the emojis key, then the numbers key.
    // The side keys are a bit wider than a letter key and the space bar takes what is left.
    private var bottomRow: some View {
        GeometryReader { geometry in
            let column = (geometry.size.width - spacing * 6) / 7
            HStack(spacing: spacing) {
                actionKey("حذف", action: onDelete) {
                    Image(systemName: "delete.backward")
                }
                .frame(width: column * 0.85)
                // The letters page has the extra letters; the numbers and symbols pages swap between each other here.
                switch page {
                case .letters:
                    ForEach(SignAlphabet.extras, id: \.self) { letter in
                        signKey(letter)
                            .frame(width: column * 0.85)
                    }
                case .numbers:
                    actionKey("الرموز", action: { page = .symbols }) {
                        Text("#+=").font(.callout.weight(.semibold))
                    }
                    .frame(width: column * 0.85)
                case .symbols:
                    actionKey("الأرقام", action: { page = .numbers }) {
                        Text("١٢٣").fontWeight(.semibold)
                    }
                    .frame(width: column * 0.85)
                case .emoji:
                    EmptyView()
                }
                spaceKey
                // On the emoji page this slot goes to the numbers, and the key after it goes back to the letters.
                actionKey(page == .emoji ? "الأرقام" : "الإيموجي", action: { page = page == .emoji ? .numbers : .emoji }) {
                    if page == .emoji {
                        Text("١٢٣").fontWeight(.semibold)
                    } else {
                        Image(systemName: "face.smiling")
                    }
                }
                .frame(width: column * 0.85)
                actionKey(page == .letters ? "الأرقام" : "الحروف", action: { page = page == .letters ? .numbers : .letters }) {
                    Text(page == .letters ? "١٢٣" : "أبج")
                        .fontWeight(.semibold)
                }
                .frame(width: column * 0.85)
            }
        }
        .frame(height: keyHeight)
    }

    /// Like the system keyboard, the globe sits on its own row at the bottom left.
    private var switchRow: some View {
        HStack {
            Spacer()
            Button(action: onSwitchToNormalKeyboard) {
                Image(systemName: "globe")
                    .font(.title3)
                    .foregroundStyle(highContrast ? Color.white : BananTheme.ink)
                    .frame(width: 56, height: 36)
                    .background(highContrast ? Color.black : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                    .contentShape(Rectangle())
            }
            .buttonStyle(KeyPressStyle())
            .accessibilityLabel("الكيبورد العادي")
        }
    }

    private func signKey(_ token: String) -> some View {
        Button {
            onLetter(token)
        } label: {
            VStack(spacing: 2) {
                if showsLetterLabels {
                    Text(token)
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(highContrast ? Color.white : BananTheme.ink)
                }
                Image(SignAlphabet.imageToken(for: token))
                    .resizable()
                    .scaledToFit()
                    // Wide signs like ع would touch the key edges, so keep a margin.
                    .padding(.horizontal, 9)
                    .padding(.bottom, 4)
                    // Fill the space under the label so short images don't pull the label down.
                    .frame(maxHeight: .infinity)
            }
            .padding(.top, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(highContrast ? Color.black : Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(SignAlphabet.isLetter(token) ? "حرف \(token)" : "رقم \(token)")
    }

    private func symbolKey(_ symbol: String) -> some View {
        Button {
            onLetter(symbol)
        } label: {
            Text(symbol)
                .font(.title3.weight(.medium))
                .foregroundStyle(highContrast ? Color.white : BananTheme.ink)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(highContrast ? Color.black : Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(symbol)
    }

    private var spaceKey: some View {
        Button(action: onSpace) {
            VStack(spacing: 6) {
                Text("مسافة")
                    .font(.footnote)
                Image(systemName: "space")
                    .font(.title3)
            }
            .foregroundStyle(highContrast ? Color.white : BananTheme.ink.opacity(0.7))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(highContrast ? Color.black : Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel("مسافة")
    }

    private func actionKey<Content: View>(
        _ accessibilityLabel: String,
        action: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) -> some View {
        Button(action: action) {
            content()
                .font(.title3)
                .foregroundStyle(highContrast ? Color.white : BananTheme.ink)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(highContrast ? Color.black : Color.black.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(accessibilityLabel)
    }
}

private struct KeyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.55 : 1)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    SignKeyboardView(onLetter: { _ in }, onSpace: {}, onDelete: {})
        .environment(\.layoutDirection, .rightToLeft)
}
