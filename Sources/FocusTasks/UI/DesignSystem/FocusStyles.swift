import SwiftUI

struct FocusCardStyle: ViewModifier {
    let selected: Bool

    func body(content: Content) -> some View {
        content
            .background(
                selected ? FocusTheme.Surface.focusSelected : FocusTheme.Surface.focusCard,
                in: RoundedRectangle(cornerRadius: FocusTheme.Radius.card, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: FocusTheme.Radius.card, style: .continuous)
                    .stroke(
                        selected ? FocusTheme.focusAccent.opacity(0.55) : FocusTheme.border,
                        lineWidth: selected ? 1.25 : 1
                    )
            }
    }
}

extension View {
    func focusCard(selected: Bool = false) -> some View {
        modifier(FocusCardStyle(selected: selected))
    }
}

struct FocusActionButtonStyle: ButtonStyle {
    let prominent: Bool
    var accent: Color = FocusTheme.focusAccent
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(prominent ? Color.black.opacity(0.82) : FocusTheme.primaryText)
            .padding(.horizontal, 16)
            .frame(minHeight: FocusTheme.minimumInteractiveTarget)
            .background(
                prominent ? accent : FocusTheme.raisedBackground,
                in: RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
                    .stroke(
                        isFocused ? accent : (prominent ? .clear : FocusTheme.border),
                        lineWidth: isFocused ? 2 : 1
                    )
            }
            .opacity(configuration.isPressed ? 0.72 : (isEnabled ? 1 : 0.38))
    }
}
