import SwiftUI

enum FocusTheme {
    static let appBackground = Color(red: 11 / 255, green: 12 / 255, blue: 13 / 255)
    static let sidebarBackground = Color(red: 18 / 255, green: 20 / 255, blue: 22 / 255)
    static let raisedBackground = Color(red: 28 / 255, green: 31 / 255, blue: 33 / 255)
    static let hoverBackground = Color(red: 35 / 255, green: 39 / 255, blue: 42 / 255)
    static let signalAccent = Color(red: 200 / 255, green: 228 / 255, blue: 91 / 255)
    static let accent = Color(red: 70 / 255, green: 132 / 255, blue: 238 / 255)
    static let focusAccent = Color(red: 91 / 255, green: 222 / 255, blue: 139 / 255)
    static let pausedAccent = Color(red: 245 / 255, green: 184 / 255, blue: 84 / 255)
    static let defaultBorder = Color.white.opacity(0.12)
    static let border = defaultBorder
    static let primaryText = Color.white.opacity(0.92)
    static let secondaryText = Color.white.opacity(0.62)
    static let tertiaryText = Color.white.opacity(0.5)
    static let minimumInteractiveTarget: CGFloat = 28

    enum Surface {
        static let focusCard = Color.white.opacity(0.035)
        static let focusSelected = FocusTheme.focusAccent.opacity(0.07)
    }

    enum Radius {
        static let control: CGFloat = 8
        static let card: CGFloat = 10
        static let region: CGFloat = 12
    }

    enum Motion {
        static let quick = Animation.easeOut(duration: 0.14)
        static let standard = Animation.easeOut(duration: 0.18)
    }
}
