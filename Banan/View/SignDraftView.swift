import SwiftUI

/// Shows what the deaf person has typed so far as sign images.
///
/// The field grows downwards like a messaging app, and the tiles shrink so the whole message stays
/// visible, up to `maxLines`. Only past that limit, at the smallest size, does the field scroll.
struct SignDraftView: View {
    let tokens: [String]
    var showsLetterLabels = true
    /// Shows the typed text in small gray Arabic under the signs, like the captions under messages.
    var showsCaption = false

    private let maxLines = 5

    @State private var availableWidth: CGFloat = 240

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            content
                .frame(maxWidth: .infinity, alignment: .leading)

            if let caption {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 4)
                    // The signs already read out these letters.
                    .accessibilityHidden(true)
            }
        }
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { availableWidth = $0 }
    }

    private var caption: String? {
        guard showsCaption else { return nil }
        let text = tokens.joined().trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    @ViewBuilder
    private var content: some View {
        if tokens.isEmpty {
            let height = SignTextLayout.tileHeight(forWidth: SignTextLayout.tileWidths[0], showsLabels: showsLetterLabels)
            HStack(spacing: 2) {
                BlinkingCursor(height: 28)
                Text("اكتب رسالتك")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
        } else {
            let layout = SignTextLayout(
                tokens: tokens,
                // Leave room for the cursor after the last tile.
                maxWidth: availableWidth - BlinkingCursor.width - SignTextLayout.spacing,
                maxLines: maxLines,
                showsLabels: showsLetterLabels
            )
            let text = SignTextView(
                layout: layout,
                showsLabels: showsLetterLabels,
                showsCursor: true,
                endsWithSpace: tokens.last == " "
            )

            if layout.lines.count > maxLines {
                // Past the limit at the smallest size: keep the box at its maximum and scroll.
                ScrollView(.vertical, showsIndicators: false) {
                    text.frame(maxWidth: .infinity, alignment: .leading)
                }
                .defaultScrollAnchor(.bottom)
                .frame(height: CGFloat(maxLines) * layout.tileHeight + CGFloat(maxLines - 1) * SignTextLayout.spacing)
            } else {
                text
            }
        }
    }
}

#Preview("قصيرة") {
    SignDraftView(tokens: ["م", "ر", "ح", "ب", "ا"])
        .padding()
        .background(.white)
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("متوسطة") {
    SignDraftView(tokens: ["ا", "ب", "ي", " ", "ق", "ه", "و", "ة", " ", "س", "ع", "و", "د", "ة", " ", "ب", "ا", "ل", "ه", "ي", "ل"])
        .padding()
        .background(.white)
        .environment(\.layoutDirection, .rightToLeft)
}
