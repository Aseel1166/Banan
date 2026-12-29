import SwiftUI

/// Keyboard where every key shows the sign for its Arabic letter or digit.
/// The bottom-left key switches between the letters and the numbers.
struct SignKeyboardView: View {
    var showsLetterLabels = true
    var highContrast = false
    let onLetter: (String) -> Void
    let onSpace: () -> Void
    let onDelete: () -> Void
    var onSwitchToNormalKeyboard: () -> Void = {}

    @State private var showsNumbers = false

    private let spacing: CGFloat = 6
    private let keyHeight: CGFloat = 58

    /// Height of the four sign rows, matching the original keyboard size.
    private var keyBlockHeight: CGFloat { keyHeight * 4 + spacing * 3 }

    var body: some View {
        VStack(spacing: spacing) {
            if showsNumbers {
                numberRows
            } else {
                letterRows
            }
            bottomRow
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

    // Right to left: delete, the extra letters, space, the normal keyboard switch, then the numbers key.
    // The side keys are a bit wider than a letter key and the space bar takes what is left.
    private var bottomRow: some View {
        GeometryReader { geometry in
            let column = (geometry.size.width - spacing * 6) / 7
            HStack(spacing: spacing) {
                actionKey("حذف", action: onDelete) {
                    Image(systemName: "delete.backward")
                }
                .frame(width: column * 1.15)
                // The numbers keyboard has no extra letters, so the space bar takes their room.
                if !showsNumbers {
                    ForEach(SignAlphabet.extras, id: \.self) { letter in
                        signKey(letter)
                            .frame(width: column)
                    }
                }
                spaceKey
                actionKey("الكيبورد العادي", action: onSwitchToNormalKeyboard) {
                    Image(systemName: "globe")
                }
                .frame(width: column * 1.15)
                actionKey(showsNumbers ? "الحروف" : "الأرقام", action: { showsNumbers.toggle() }) {
                    Text(showsNumbers ? "أبج" : "١٢٣")
                        .fontWeight(.semibold)
                }
                .frame(width: column * 1.15)
            }
        }
        .frame(height: keyHeight)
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
