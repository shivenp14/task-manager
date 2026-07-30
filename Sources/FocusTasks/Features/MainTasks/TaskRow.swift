import SwiftUI

struct TaskRow: View {
    let task: TaskRecord
    let isSelectionMode: Bool
    let isSelected: Bool
    let onToggleSelection: () -> Void
    let onToggleCompletion: () -> Void
    let onRename: (String) -> Void
    let onDelete: () -> Void

    @State private var isEditing = false
    @State private var draftTitle = ""
    @State private var isHovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            Button(action: leadingAction) {
                Image(systemName: leadingSymbol)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(leadingColor)
                    .frame(width: 20, height: 20)
            }
            .buttonStyle(.plain)
            .disabled(isSelectionMode && task.isCompleted)
            .accessibilityLabel(selectionAccessibilityLabel)
            .accessibilityAddTraits(isSelectionMode && task.isCompleted ? .isStaticText : [])

            if isEditing {
                TextField("Task title", text: $draftTitle, onCommit: commitRename)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
            } else {
                Text(task.title)
                    .font(.system(size: 14, weight: .regular))
                    .strikethrough(task.isCompleted, color: FocusTheme.tertiaryText)
                    .foregroundStyle(task.isCompleted ? FocusTheme.tertiaryText : FocusTheme.primaryText)
                    .lineLimit(1)
            }

            Spacer(minLength: 12)
            Text(task.formattedFocusDuration)
                .font(.system(size: 11))
                .foregroundStyle(FocusTheme.tertiaryText)
            Menu {
                Button(isEditing ? "Finish Editing" : "Rename") {
                    if isEditing { commitRename() } else { beginRename() }
                }
                Button("Delete", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(isHovering ? FocusTheme.secondaryText : FocusTheme.tertiaryText)
                    .frame(width: 24, height: 24)
            }
            .menuStyle(.borderlessButton)
            .frame(width: 24)
        }
        .padding(.leading, 18)
        .padding(.trailing, 14)
        .frame(minHeight: 43)
        .background(rowBackground)
        .overlay(alignment: .leading) {
            if isSelectionMode && isSelected {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(FocusTheme.focusAccent)
                    .frame(width: 3)
                    .padding(.vertical, 6)
            }
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(FocusTheme.border)
                .frame(height: 1)
                .padding(.leading, 48)
        }
        .contentShape(Rectangle())
        .onHover { isHovering = $0 }
        .animation(reduceMotion ? nil : FocusTheme.Motion.standard, value: isSelected)
    }

    private var leadingSymbol: String {
        if isSelectionMode {
            if task.isCompleted { return "checkmark" }
            return isSelected ? "checkmark.circle.fill" : "plus.circle"
        }
        return task.isCompleted ? "checkmark.circle.fill" : "circle"
    }

    private var leadingColor: Color {
        if isSelectionMode {
            return isSelected ? FocusTheme.focusAccent : FocusTheme.tertiaryText
        }
        return task.isCompleted ? FocusTheme.accent : FocusTheme.tertiaryText
    }

    private var rowBackground: Color {
        if isSelectionMode && isSelected { return FocusTheme.Surface.focusSelected }
        return isHovering ? FocusTheme.hoverBackground : .clear
    }

    private func leadingAction() {
        isSelectionMode ? onToggleSelection() : onToggleCompletion()
    }

    private var selectionAccessibilityLabel: String {
        if !isSelectionMode { return "Toggle completion for \(task.title)" }
        if task.isCompleted { return "\(task.title) is completed and cannot be added to the focus session" }
        return isSelected
            ? "Remove \(task.title) from focus session"
            : "Add \(task.title) to focus session"
    }

    private func beginRename() {
        draftTitle = task.title
        isEditing = true
    }

    private func commitRename() {
        onRename(draftTitle)
        isEditing = false
    }
}
