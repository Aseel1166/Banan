import SwiftUI

/// Draws text as sign tiles, using a layout from `SignTextLayout`.
/// Used for the deaf person's draft and for every message they read.
struct SignTextView: View {
    let layout: SignTextLayout
    var showsLabels = true
    /// Shows a blinking cursor after the last tile, like the caret of a text field.
    var showsCursor = false
    /// Whether the text ends with a space, which would otherwise be invisible.
    var endsWithSpace = false

    var body: some View {
        VStack(alignment: .leading, spacing: SignTextLayout.spacing) {
            ForEach(Array(layout.lines.enumerated()), id: \.offset) { index, line in
                HStack(spacing: SignTextLayout.spacing) {
                    ForEach(Array(line.enumerated()), id: \.offset) { _, token in
                        if token == " " {
                            Color.clear.frame(width: SignTextLayout.gapWidth, height: 1)
                        } else {
                            SignTile(
                                token: token,
                                width: layout.tileWidth,
                                height: layout.tileHeight,
                                showsLabel: showsLabels
                            )
                        }
                    }
                    if showsCursor && index == layout.lines.count - 1 {
                        if endsWithSpace {
                            Color.clear.frame(width: SignTextLayout.gapWidth, height: 1)
                        }
                        BlinkingCursor(height: layout.tileHeight)
                    }
                }
            }
        }
        .animation(.easeOut(duration: 0.15), value: layout.tileWidth)
    }
}

/// A thin bar that fades in and out, like the caret of a text field.
struct BlinkingCursor: View {
    /// Width taken by the cursor, so layouts can leave room for it.
    static let width: CGFloat = 2

    let height: CGFloat
    @State private var isDimmed = false

    var body: some View {
        Capsule()
            .fill(BananTheme.primary)
            .frame(width: Self.width, height: height)
            .opacity(isDimmed ? 0 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                    isDimmed = true
                }
            }
            .accessibilityHidden(true)
    }
}

private struct SignTile: View {
    let token: String
    let width: CGFloat
    let height: CGFloat
    let showsLabel: Bool

    var body: some View {
        Group {
            if SignAlphabet.signs.contains(token) {
                VStack(spacing: 1) {
                    if showsLabel {
                        Text(token)
                            .font(.system(size: max(8, width * 0.32), weight: .bold))
                            .foregroundStyle(BananTheme.ink)
                    }
                    Image(token)
                        .resizable()
                        .scaledToFit()
                        .padding(.horizontal, 3)
                        .frame(maxHeight: .infinity)
                }
                .padding(.vertical, 2)
            } else {
                // Punctuation has no sign, so it is shown as it is.
                Text(token)
                    .font(.system(size: width * 0.5, weight: .semibold))
                    .foregroundStyle(BananTheme.ink)
            }
        }
        .frame(width: width, height: height)
        .background(BananTheme.background, in: RoundedRectangle(cornerRadius: 6))
        .accessibilityElement()
        .accessibilityLabel(token)
    }
}

#Preview {
    SignTextView(
        layout: SignTextLayout(
            tokens: SignAlphabet.tokens(from: "وعليكم السلام، أكيد تفضل"),
            maxWidth: 270,
            maxLines: 4,
            showsLabels: true
        )
    )
    .padding()
    .environment(\.layoutDirection, .rightToLeft)
}
