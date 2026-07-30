import SwiftUI

struct FocusSessionQueue: View {
    let tasks: [TaskRecord]
    let estimatedDuration: TimeInterval
    let onRemove: (UUID) -> Void
    let onMove: (Int, Int) -> Void
    let onDrop: (UUID, UUID) -> Void
    let onStart: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hoveredControl: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("SESSION QUEUE")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(FocusTheme.focusAccent)
                Spacer()
                Text(summary)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(FocusTheme.focusAccent)
            }
            .padding(.horizontal, 16)
            .frame(height: 42)

            if tasks.isEmpty {
                VStack(spacing: 9) {
                    Image(systemName: "text.badge.plus")
                        .font(.system(size: 24, weight: .light))
                        .foregroundStyle(FocusTheme.tertiaryText)
                    Text("No tasks in this session")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(FocusTheme.secondaryText)
                    Text("Select tasks from the list to build your focus queue.")
                        .font(.system(size: 11))
                        .foregroundStyle(FocusTheme.tertiaryText)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(20)
            } else {
                ScrollView {
                    LazyVStack(spacing: 9) {
                        ForEach(Array(tasks.enumerated()), id: \.element.id) { index, task in
                            queueCard(task, at: index)
                                .draggable(task.id.uuidString)
                                .dropDestination(for: String.self) { items, _ in
                                    guard let value = items.first,
                                          let draggedID = UUID(uuidString: value),
                                          tasks.contains(where: { $0.id == draggedID }),
                                          draggedID != task.id else { return false }
                                    withAnimation(reduceMotion ? nil : FocusTheme.Motion.standard) {
                                        onDrop(draggedID, task.id)
                                    }
                                    announce("Moved \(taskTitle(draggedID)) to position \(index + 1)")
                                    return true
                                }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                }
                .scrollIndicators(.hidden)
            }

            VStack(spacing: 10) {
                Text(tasks.isEmpty ? "Add at least one active task" : "Tasks run in this order")
                    .font(.system(size: 11))
                    .foregroundStyle(FocusTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button(action: onStart) {
                    Label("Start Focus", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(FocusActionButtonStyle(prominent: true))
                .disabled(tasks.isEmpty)
                .keyboardShortcut(.return, modifiers: [.command])
            }
            .padding(12)
            .background(FocusTheme.raisedBackground.opacity(0.7))
            .overlay(alignment: .top) { Rectangle().fill(FocusTheme.border).frame(height: 1) }
        }
        .background(Color.white.opacity(0.025))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(FocusTheme.border)
        }
        .animation(reduceMotion ? nil : FocusTheme.Motion.standard, value: tasks.map(\.id))
    }

    private func queueCard(_ task: TaskRecord, at index: Int) -> some View {
        HStack(spacing: 10) {
            Text(String(format: "%02d", index + 1))
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(FocusTheme.focusAccent)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(task.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(FocusTheme.primaryText)
                        .lineLimit(2)
                    if index == 0 {
                        Text("STARTS FIRST")
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(FocusTheme.focusAccent)
                    }
                }
                Text(FocusDurationFormatter.string(forMinutes: task.estimatedDurationMinutes))
                    .font(.system(size: 10))
                    .foregroundStyle(FocusTheme.secondaryText)
            }

            Spacer(minLength: 4)
            Menu {
                Button("Move Earlier") { move(task, from: index, to: index - 1) }
                    .disabled(index == 0)
                Button("Move Later") { move(task, from: index, to: index + 1) }
                    .disabled(index == tasks.count - 1)
                Divider()
                Button("Move to Beginning") { move(task, from: index, to: 0) }
                    .disabled(index == 0)
                Button("Move to End") { move(task, from: index, to: tasks.count - 1) }
                    .disabled(index == tasks.count - 1)
             } label: {
                 Image(systemName: "line.3.horizontal")
                     .foregroundStyle(hoveredControl == task.id.uuidString ? FocusTheme.focusAccent : FocusTheme.focusAccent.opacity(0.7))
                     .frame(width: FocusTheme.minimumInteractiveTarget, height: FocusTheme.minimumInteractiveTarget)
                     .background(hoveredControl == task.id.uuidString ? FocusTheme.hoverBackground : .clear, in: RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous))
             }
             .menuStyle(.borderlessButton)
             .buttonStyle(FocusQueueIconButtonStyle(isHovered: hoveredControl == task.id.uuidString))
             .onHover { isHovering in hoveredControl = isHovering ? task.id.uuidString : nil }
            .fixedSize()
            .help("Drag or choose an action to reorder")
            .accessibilityLabel("Reorder \(task.title)")
            Button { onRemove(task.id) } label: {
                 Image(systemName: "xmark")
                     .font(.system(size: 10, weight: .semibold))
                     .frame(width: FocusTheme.minimumInteractiveTarget, height: FocusTheme.minimumInteractiveTarget)
                     .background(hoveredControl == "remove-\(task.id.uuidString)" ? FocusTheme.hoverBackground : .clear, in: Circle())
             }
             .buttonStyle(FocusQueueIconButtonStyle(isHovered: hoveredControl == "remove-\(task.id.uuidString)"))
             .foregroundStyle(hoveredControl == "remove-\(task.id.uuidString)" ? FocusTheme.primaryText : FocusTheme.secondaryText)
             .contentShape(Circle())
             .onHover { isHovering in hoveredControl = isHovering ? "remove-\(task.id.uuidString)" : nil }
            .accessibilityLabel("Remove \(task.title) from focus session")
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 10)
        .focusCard(selected: index == 0)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(task.title), position \(index + 1) of \(tasks.count)\(index == 0 ? ", starts first" : "")")
        .accessibilityAction(named: "Move earlier") { move(task, from: index, to: index - 1) }
        .accessibilityAction(named: "Move later") { move(task, from: index, to: index + 1) }
        .accessibilityAction(named: "Move to beginning") { move(task, from: index, to: 0) }
        .accessibilityAction(named: "Move to end") { move(task, from: index, to: tasks.count - 1) }
        .accessibilityAction(named: "Remove from session") { onRemove(task.id) }
    }

    private func move(_ task: TaskRecord, from source: Int, to destination: Int) {
        guard tasks.indices.contains(destination), source != destination else { return }
        withAnimation(reduceMotion ? nil : FocusTheme.Motion.standard) { onMove(source, destination) }
        announce("Moved \(task.title) to position \(destination + 1) of \(tasks.count)")
    }

    private func taskTitle(_ id: UUID) -> String {
        tasks.first { $0.id == id }?.title ?? "task"
    }

    private func announce(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }

    private var summary: String {
        "\(tasks.count) \(tasks.count == 1 ? "task" : "tasks") - ~\(durationLabel(estimatedDuration))"
    }

    private func durationLabel(_ duration: TimeInterval) -> String {
        FocusDurationFormatter.string(forMinutes: Int(duration / 60))
    }
}

private struct FocusQueueIconButtonStyle: ButtonStyle {
    let isHovered: Bool
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: FocusTheme.minimumInteractiveTarget, height: FocusTheme.minimumInteractiveTarget)
            .background((isHovered || configuration.isPressed) ? FocusTheme.hoverBackground : .clear, in: RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
                    .stroke(isFocused ? FocusTheme.focusAccent : .clear, lineWidth: 1)
            }
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}
