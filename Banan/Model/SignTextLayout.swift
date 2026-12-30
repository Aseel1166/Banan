import CoreGraphics

/// How a run of sign tiles is split into lines and how big the tiles are.
///
/// Words never break across lines. The tiles shrink step by step so the whole text fits in
/// `maxLines`, and a word longer than a line shrinks the tiles further (down to `minimumTileWidth`)
/// so that it stays in one piece. If the text still doesn't fit, it simply has more lines.
struct SignTextLayout {
    static let tileWidths: [CGFloat] = [34, 30, 26, 22, 19]
    /// The smallest tile used to keep one long word on a single line.
    static let minimumTileWidth: CGFloat = 12
    static let spacing: CGFloat = 4
    static let gapWidth: CGFloat = 10

    let tileWidth: CGFloat
    let tileHeight: CGFloat
    let lines: [[String]]

    init(tokens: [String], maxWidth: CGFloat, maxLines: Int, showsLabels: Bool) {
        let candidates = Self.candidateWidths(tokens: tokens, maxWidth: maxWidth)
        var width = candidates[candidates.count - 1]
        var lines = Self.makeLines(tokens: tokens, tileWidth: width, maxWidth: maxWidth)

        for candidate in candidates {
            let candidateLines = Self.makeLines(tokens: tokens, tileWidth: candidate, maxWidth: maxWidth)
            if candidateLines.count <= maxLines {
                width = candidate
                lines = candidateLines
                break
            }
        }

        self.tileWidth = width
        self.tileHeight = Self.tileHeight(forWidth: width, showsLabels: showsLabels)
        self.lines = lines
    }

    /// The tile sizes to try, largest first, leaving out the ones too wide for the longest word.
    private static func candidateWidths(tokens: [String], maxWidth: CGFloat) -> [CGFloat] {
        let longestWord = tokens.split(separator: " ").map(\.count).max() ?? 1
        let count = CGFloat(longestWord)
        let fitting = max(minimumTileWidth, floor((maxWidth - spacing * (count - 1)) / count))

        var widths = tileWidths.filter { $0 <= fitting }
        // A long word needs a size between the steps (or below the last one).
        if widths.isEmpty || widths[widths.count - 1] > fitting, fitting < tileWidths[0] {
            widths.append(fitting)
        }
        return widths
    }

    static func tileHeight(forWidth width: CGFloat, showsLabels: Bool) -> CGFloat {
        width * (showsLabels ? 1.35 : 1.1)
    }

    /// Splits the tokens into lines. Each token is a letter, or " " for a space.
    private static func makeLines(tokens: [String], tileWidth: CGFloat, maxWidth: CGFloat) -> [[String]] {
        let words = tokens
            .split(separator: " ", omittingEmptySubsequences: true)
            .map(Array.init)

        func width(ofTiles count: Int) -> CGFloat {
            CGFloat(count) * tileWidth + CGFloat(max(count - 1, 0)) * spacing
        }

        var lines: [[String]] = []
        var current: [String] = []
        var currentWidth: CGFloat = 0
        // Space between two words: the gap plus the spacing on each side.
        let wordAdvance = gapWidth + spacing * 2

        for word in words {
            let wordWidth = width(ofTiles: word.count)

            if wordWidth > maxWidth {
                // A word wider than the whole line has to break.
                if !current.isEmpty { lines.append(current) }
                let perLine = max(1, Int((maxWidth + spacing) / (tileWidth + spacing)))
                var rest = word[...]
                while rest.count > perLine {
                    lines.append(Array(rest.prefix(perLine)))
                    rest = rest.dropFirst(perLine)
                }
                current = Array(rest)
                currentWidth = width(ofTiles: current.count)
            } else if current.isEmpty {
                current = word
                currentWidth = wordWidth
            } else if currentWidth + wordAdvance + wordWidth <= maxWidth {
                current += [" "] + word
                currentWidth += wordAdvance + wordWidth
            } else {
                lines.append(current)
                current = word
                currentWidth = wordWidth
            }
        }
        if !current.isEmpty { lines.append(current) }
        return lines.map(visualOrder)
    }

    /// Tiles are placed from the right, so letters read right to left. Numbers are the exception:
    /// in Arabic they still read left to right, so each run of digits is flipped.
    private static func visualOrder(_ line: [String]) -> [String] {
        var result: [String] = []
        var digits: [String] = []
        for token in line {
            if SignAlphabet.isDigit(token) {
                digits.append(token)
            } else {
                result += digits.reversed()
                digits = []
                result.append(token)
            }
        }
        return result + digits.reversed()
    }
}
