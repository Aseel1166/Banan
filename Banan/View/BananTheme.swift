import SwiftUI

enum BananTheme {
    static let primary = Color(red: 0.29, green: 0.37, blue: 0.66)
    static let background = Color(.systemBackground)
    static let keyboardBackground = Color(.secondarySystemBackground)
    /// The original light gray in light mode (the system color is white there and the bubble disappears).
    static let deafBubble = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? .tertiarySystemBackground
            : UIColor(red: 0.91, green: 0.91, blue: 0.93, alpha: 1)
    })
    static let exitTint = Color(red: 0.80, green: 0.22, blue: 0.22)

    /// Text color that adapts to the active appearance.
    static let ink = Color.primary
}
