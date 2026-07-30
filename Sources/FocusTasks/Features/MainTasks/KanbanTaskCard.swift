import SwiftUI

struct KanbanTaskCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let task: TaskRecord
    let onRename: (String) -> Void
    let onDelete: () -> Void
    let onToggleCompletion: () -> Void
    let onMove: (TaskStage) -> Void
    let canMoveUp: Bool
    let canMoveDown: Bool
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    @Binding var keyboardFocusedCardID: UUID?
    @Binding var draggingTaskID: UUID?
    let dragPreview: AnyView?
    let onDragStarted: (() -> Void)?
    let onDragEnded: (() -> Void)?

    @State private var isHovered = false
    @State private var isPointerPressed = false
    @State private var showsKeyboardFocus = false
    @State private var isRenaming = false
    @State private var renameTitle = ""
    @FocusState private var isKeyboardFocused: Bool

    var body: some View {
        cardPresentation
            .opacity(task.id == draggingTaskID ? 0.25 : (task.isCompleted ? 0.68 : 1))
            .onHover { isHovered = $0 }
            .animation(reduceMotion ? nil : FocusTheme.Motion.quick, value: isHovered)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(accessibilityDescription)
            .accessibilityHint("Drag anywhere on the card to move this task, or use the context menu or arrow keys")
            .accessibilityAction(named: "Move Up") {
                if canMoveUp { onMoveUp() }
            }
            .accessibilityAction(named: "Move Down") {
                if canMoveDown { onMoveDown() }
            }
            .accessibilityAction(named: task.isCompleted ? "Restore to Previous Stage" : "Mark Done", onToggleCompletion)
            .alert("Rename Task", isPresented: $isRenaming) {
                TextField("Task name", text: $renameTitle)
                Button("Cancel", role: .cancel) {}
                Button("Save") {
                    onRename(renameTitle)
                }
                .disabled(renameTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
    }

    private var cardPresentation: some View {
        cardLayout
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground, in: cardShape)
            .overlay {
                cardShape.stroke(cardBorder, lineWidth: 1)
            }
            .overlay {
                if isPointerPressed {
                    cardShape.stroke(FocusTheme.focusAccent.opacity(0.55), lineWidth: 1)
                } else if showsKeyboardFocus && (isKeyboardFocused || keyboardFocusedCardID == task.id) {
                    cardShape.stroke(FocusTheme.focusAccent.opacity(0.9), lineWidth: 2)
                }
            }
            .contentShape(cardShape)
            .overlay {
                if let dragPreview, let onDragStarted, let onDragEnded {
                    KanbanDragSource(
                        taskID: task.id,
                        preview: dragPreview,
                        onPressed: {
                            isPointerPressed = true
                            showsKeyboardFocus = false
                            isKeyboardFocused = true
                            keyboardFocusedCardID = task.id
                        },
                        onReleased: {
                            withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick) {
                                isPointerPressed = false
                            }
                        },
                        onStarted: onDragStarted,
                        onEnded: onDragEnded
                    )
                }
            }
            .contextMenu { cardActions }
            .focusable(interactions: .activate)
            .focused($isKeyboardFocused)
            .focusEffectDisabled()
            .onChange(of: isKeyboardFocused) { _, isFocused in
                guard isFocused else {
                    showsKeyboardFocus = false
                    if keyboardFocusedCardID == task.id {
                        keyboardFocusedCardID = nil
                    }
                    return
                }

                if !isPointerPressed {
                    showsKeyboardFocus = true
                }
                keyboardFocusedCardID = task.id
            }
            .onKeyPress(.leftArrow) {
                showsKeyboardFocus = true
                return moveBackward()
            }
            .onKeyPress(.rightArrow) {
                showsKeyboardFocus = true
                return moveForward()
            }
            .onKeyPress(.upArrow) {
                showsKeyboardFocus = true
                guard canMoveUp else { return .ignored }
                onMoveUp()
                return .handled
            }
            .onKeyPress(.downArrow) {
                showsKeyboardFocus = true
                guard canMoveDown else { return .ignored }
                onMoveDown()
                return .handled
            }
    }

    @ViewBuilder
    private var cardLayout: some View {
        HStack(alignment: .top, spacing: 9) {
            VStack(alignment: .leading, spacing: 9) {
                Text(task.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(titleColor)
                    .strikethrough(task.isCompleted, color: FocusTheme.tertiaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 5) {
                    Image(systemName: "clock")
                        .font(.system(size: 9))
                    Text(formattedDuration)
                        .monospacedDigit()
                    Spacer(minLength: 0)
                }
                .font(.system(size: 10))
                .foregroundStyle(task.isCompleted ? FocusTheme.tertiaryText.opacity(0.75) : FocusTheme.tertiaryText)
            }
        }
    }

    @ViewBuilder
    private var cardActions: some View {
        Button("Edit", systemImage: "pencil", action: beginRenaming)
        Button(
            task.isCompleted ? "Restore" : "Mark Done",
            systemImage: task.isCompleted ? "arrow.uturn.backward" : "checkmark.circle",
            action: onToggleCompletion
        )
        Menu("Move to", systemImage: "arrow.right") {
            ForEach(moveDestinations, id: \.self) { stage in
                Button(stageTitle(stage)) { onMove(stage) }
            }
        }
        Divider()
        Button("Move Up", systemImage: "arrow.up", action: onMoveUp)
            .disabled(!canMoveUp)
        Button("Move Down", systemImage: "arrow.down", action: onMoveDown)
            .disabled(!canMoveDown)
        Divider()
        Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
    }

    private var cardBackground: Color {
        if isHovered && !task.isCompleted { return FocusTheme.hoverBackground }
        return FocusTheme.raisedBackground
    }

    private var cardBorder: Color {
        return isHovered && !task.isCompleted ? FocusTheme.border.opacity(1.7) : FocusTheme.border
    }

    private var titleColor: Color {
        task.isCompleted ? FocusTheme.secondaryText : FocusTheme.primaryText
    }

    private var formattedDuration: String {
        FocusDurationFormatter.string(forMinutes: task.estimatedDurationMinutes)
    }

    private var accessibilityDescription: String {
        let status = task.isCompleted ? "completed" : "active"
        return "\(task.title), estimated \(formattedDuration), \(status)"
    }

    private var moveDestinations: [TaskStage] {
        task.isCompleted ? TaskStage.allCases : TaskStage.allCases.filter { $0 != task.stage }
    }

    private func stageTitle(_ stage: TaskStage) -> String {
        switch stage {
        case .backlog: "Backlog"
        case .thisWeek: "This Week"
        case .today: "Today"
        }
    }

    private func beginRenaming() {
        renameTitle = task.title
        isRenaming = true
    }

    private func moveBackward() -> KeyPress.Result {
        if task.isCompleted {
            onToggleCompletion()
            return .handled
        }
        switch task.stage {
        case .backlog:
            return .ignored
        case .thisWeek:
            onMove(.backlog)
        case .today:
            onMove(.thisWeek)
        }
        return .handled
    }

    private func moveForward() -> KeyPress.Result {
        guard !task.isCompleted else { return .ignored }
        switch task.stage {
        case .backlog:
            onMove(.thisWeek)
        case .thisWeek:
            onMove(.today)
        case .today:
            onToggleCompletion()
        }
        return .handled
    }
}
