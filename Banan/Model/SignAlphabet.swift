import Foundation

/// Layout of the sign keyboard. Each string is also the name of its image in `SignHands`
/// or `SignNumbers`.
enum SignAlphabet {
    /// The letters in the order of the normal Arabic keyboard, read from the right and kept in four rows
    /// of seven so the sign keys remain large and readable. ى has no sign of its own, and ة and ء are `extras`.
    static let rows: [[String]] = [
        ["ج", "ح", "خ", "ه", "ع", "غ", "ف"],
        ["ق", "ث", "ص", "ض", "ك", "م", "ن"],
        ["ت", "ا", "ل", "ب", "ي", "س", "ش"],
        ["و", "ر", "ز", "د", "ذ", "ط", "ظ"]
    ]

    /// The two keys next to the space bar, listed right to left.
    static let extras = ["ة", "ء"]

    /// The digits by value, so `digitsByValue[3]` is "٣".
    private static let digitsByValue = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]

    /// Digit rows of the numbers keyboard, listed in reading order (right to left).
    static let digitRows: [[String]] = [
        [1, 2, 3, 4, 5].map { digitsByValue[$0] },
        [6, 7, 8, 9, 0].map { digitsByValue[$0] }
    ]

    static func isDigit(_ token: String) -> Bool {
        digitsByValue.contains(token)
    }

    /// Whether the token is a letter, as opposed to a digit.
    static func isLetter(_ token: String) -> Bool {
        !isDigit(token)
    }

    /// Every letter and digit that has a sign image.
    static let signs = Set(rows.joined()).union(extras).union(digitsByValue)

    /// The standard Arabic keyboard includes letters whose sign artwork is represented
    /// by the closest available sign image.
    static func imageToken(for token: String) -> String {
        switch token {
        case "ئ", "ى": "ي"
        case "ؤ": "و"
        default: token
        }
    }

    // Letters the sign alphabet has no separate sign for, shown with the closest one.
    // Western (0-9) and Persian (۰-۹) digits are shown as the Arabic-Indic digit with the same value.
    private static let similarCharacters: [String: String] = {
        var map = [
            "أ": "ا", "إ": "ا", "آ": "ا", "ٱ": "ا", "ى": "ي", "ؤ": "و", "ئ": "ي"
        ]
        for (value, digit) in digitsByValue.enumerated() {
            map[String(value)] = digit
            map[String(UnicodeScalar(0x06F0 + value)!)] = digit
        }
        return map
    }()

    /// Splits written text into tokens for showing it in sign language.
    /// A token is a letter or digit, " " for a space, or any other character (punctuation)
    /// which has no sign and is shown as plain text.
    static func tokens(from text: String) -> [String] {
        // Drop the vowel marks and tatweel, which have no sign.
        let marks = (0x064B...0x065F).compactMap(Unicode.Scalar.init) + [Unicode.Scalar(0x0670), Unicode.Scalar(0x0640)].compactMap { $0 }
        let stripped = String(String.UnicodeScalarView(text.unicodeScalars.filter { !marks.contains($0) }))

        return stripped.map { character in
            if character.isWhitespace { return " " }
            let letter = String(character)
            return similarCharacters[letter] ?? letter
        }
    }
}
