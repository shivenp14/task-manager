import SwiftUI

enum FocusTheme {
    static let appBackground = Color(red: 20 / 255, green: 22 / 255, blue: 24 / 255)
    static let sidebarBackground = Color(red: 26 / 255, green: 29 / 255, blue: 32 / 255)
    static let raisedBackground = Color(red: 29 / 255, green: 32 / 255, blue: 35 / 255)
    static let hoverBackground = Color.white.opacity(0.045)
    static let accent = Color(red: 70 / 255, green: 132 / 255, blue: 238 / 255)
    static let focusAccent = Color(red: 91 / 255, green: 222 / 255, blue: 139 / 255)
    static let pausedAccent = Color(red: 245 / 255, green: 184 / 255, blue: 84 / 255)
    static let defaultBorder = Color.white.opacity(0.12)
    static let border = defaultBorder
    static let primaryText = Color.white.opacity(0.92)
    static let secondaryText = Color.white.opacity(0.62)
    static let tertiaryText = Color.white.opacity(0.5)
    static let todayTint = focusAccent.opacity(0.08)
    static let minimumInteractiveTarget: CGFloat = 28

    enum Surface {
        static let focusCard = Color.white.opacity(0.035)
        static let focusSelected = FocusTheme.focusAccent.opacity(0.07)
    }

    enum Radius {
        static let control: CGFloat = 9
        static let card: CGFloat = 12
    }

    enum Motion {
        static let quick = Animation.easeOut(duration: 0.14)
        static let standard = Animation.easeOut(duration: 0.18)
    }
}
