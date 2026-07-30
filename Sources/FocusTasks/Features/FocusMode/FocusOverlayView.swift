import SwiftData
import SwiftUI

/// The compact focus-session dashboard shown in the floating panel.
struct FocusOverlayView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(FocusSessionManager.self) private var focusSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \TaskRecord.sortOrder) private var tasks: [TaskRecord]
    @AppStorage("automaticallyStartAfterSwitching") private var automaticallyStartAfterSwitching = false
    @State private var filter: SessionFilter = .all
    @State private var hoveredControl: String?

    private var sessionTasks: [TaskRecord] {
        focusSession.orderedTaskIDs.compactMap { id in tasks.first { $0.id == id } }
    }

    private var activeTask: TaskRecord? {
        guard let id = focusSession.activeTaskID else { return nil }
        return tasks.first { $0.id == id }
    }

    private var upcomingTasks: [TaskRecord] {
        sessionTasks.filter {
            !focusSession.hasCompletedInSession($0.id) && $0.id != activeTask?.id
        }
    }

    private var completedTasks: [TaskRecord] {
        sessionTasks.filter { focusSession.hasCompletedInSession($0.id) }
    }

    private var totalEstimate: TimeInterval {
        sessionTasks.reduce(0) { $0 + focusSession.totalDuration(for: $1.id) }
    }

    private var completionProgress: Double {
        guard !sessionTasks.isEmpty else { return 0 }
        return Double(completedTasks.count) / Double(sessionTasks.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 20)
                .padding(.top, 22)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if filter != .done {
                        currentTaskSection

                        if !upcomingTasks.isEmpty {
                            taskStack(upcomingTasks)
                                .padding(.top, 14)
                        }
                    }

                    if filter != .remaining, !completedTasks.isEmpty {
                        sectionDivider
                            .padding(.top, 15)
                        completedSection
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)

            footer
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.50))
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                Text("Today")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(FocusTheme.primaryText)

                Spacer()

                Menu {
                    ForEach(SessionFilter.allCases) { option in
                        Button {
                            filter = option
                        } label: {
                            if filter == option {
                                Label(option.rawValue, systemImage: "checkmark")
                            } else {
                                Text(option.rawValue)
                            }
                        }
                    }
                } label: {
                    Text(filter.rawValue)
                    .font(.system(size: 13))
                    .foregroundStyle(FocusTheme.secondaryText)
                    .padding(.horizontal, 12)
                    .frame(minHeight: FocusTheme.minimumInteractiveTarget)
                    .background(hoveredControl == "filter" ? FocusTheme.hoverBackground : Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(hoveredControl == "filter" ? FocusTheme.focusAccent.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
                    }
                }
                .menuStyle(.borderlessButton)
                .onHover { isHovering in hoveredControl = isHovering ? "filter" : nil }
                .fixedSize()
            }

            Text("Est: \(durationLabel(totalEstimate))")
                .font(.system(size: 13))
                .foregroundStyle(FocusTheme.secondaryText)
                .padding(.top, 21)

            HStack(spacing: 12) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.09))
                        Capsule()
                            .fill(FocusTheme.focusAccent)
                            .frame(width: proxy.size.width * completionProgress)
                    }
                }
                .frame(height: 8)

                Text("\(completedTasks.count)/\(sessionTasks.count) done")
                    .font(.system(size: 12))
                    .foregroundStyle(FocusTheme.secondaryText)
                    .monospacedDigit()
            }
            .padding(.top, 9)
            .padding(.bottom, 17)
        }
    }

    @ViewBuilder
    private var currentTaskSection: some View {
        if let task = activeTask {
            let isRunning = focusSession.isRunning(taskID: task.id)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(isRunning ? FocusTheme.focusAccent : FocusTheme.pausedAccent)
                        .frame(width: 6, height: 6)

                    Text(isRunning ? "RUNNING" : "PAUSED")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(isRunning ? FocusTheme.focusAccent : FocusTheme.pausedAccent)
                        .frame(width: 58, alignment: .leading)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(isRunning ? "Current task, timer running" : "Current task, timer paused")
                .animation(reduceMotion ? nil : FocusTheme.Motion.quick, value: isRunning)

                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(task.title)
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(FocusTheme.primaryText)
                        .lineLimit(2)

                    Spacer(minLength: 8)

                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let remainingTime = focusSession.remainingTime(for: task.id, at: context.date)

                        Text(clockLabel(remainingTime))
                            .font(.system(size: 22, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(isRunning ? FocusTheme.primaryText : FocusTheme.secondaryText)
                            .contentTransition(reduceMotion ? .identity : .numericText())
                            .accessibilityLabel("Remaining time")
                            .accessibilityValue(clockLabel(remainingTime))
                            .onChange(of: context.date) { _, date in
                                _ = focusSession.processExpirations(at: date)
                            }
                    }
                    .animation(reduceMotion ? nil : FocusTheme.Motion.quick, value: isRunning)
                }
                .padding(.top, 8)

                HStack(spacing: 8) {
                    Text(durationLabel(focusSession.totalDuration(for: task.id)))
                        .font(.system(size: 12))
                        .foregroundStyle(FocusTheme.secondaryText)

                    Spacer()

                    durationMenu(for: task)

                    Button {
                        focusSession.toggleTimer()
                    } label: {
                        Label(isRunning ? "Pause" : "Resume", systemImage: isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .labelStyle(.titleAndIcon)
                             .frame(width: 74, height: FocusTheme.minimumInteractiveTarget)
                             .background(isRunning ? FocusTheme.focusAccent : (hoveredControl == "pause" ? FocusTheme.hoverBackground : FocusTheme.raisedBackground), in: Capsule())
                             .overlay {
                                 Capsule()
                                     .stroke(isRunning ? .clear : (hoveredControl == "pause" ? FocusTheme.focusAccent.opacity(0.65) : FocusTheme.border), lineWidth: 1)
                            }
                            .foregroundStyle(isRunning ? Color.black.opacity(0.82) : FocusTheme.primaryText)
                     }
                     .buttonStyle(.plain)
                     .contentShape(Capsule())
                     .onHover { isHovering in hoveredControl = isHovering ? "pause" : nil }
                    .disabled(focusSession.isExpired(taskID: task.id))
                    .opacity(focusSession.isExpired(taskID: task.id) ? 0.4 : 1)
                    .accessibilityLabel(isRunning ? "Pause timer" : "Resume timer")
                    .accessibilityHint(isRunning ? "Focus session is running" : "Focus session is paused")
                    .help(isRunning ? "Pause timer" : "Resume timer")
                    .animation(reduceMotion ? nil : FocusTheme.Motion.quick, value: isRunning)

                     Button { complete(task) } label: {
                          Image(systemName: "checkmark")
                              .font(.system(size: 11, weight: .semibold))
                              .frame(width: FocusTheme.minimumInteractiveTarget, height: FocusTheme.minimumInteractiveTarget)
                              .background(hoveredControl == "complete" ? FocusTheme.focusAccent.opacity(0.28) : FocusTheme.focusAccent.opacity(0.14), in: Circle())
                    }
                     .buttonStyle(.plain)
                     .contentShape(Circle())
                     .accessibilityLabel("Complete task")
                     .foregroundStyle(FocusTheme.focusAccent)
                     .help("Complete task")
                     .onHover { isHovering in hoveredControl = isHovering ? "complete" : nil }
                }
                .padding(.top, 10)
            }
            .padding(16)
            .focusCard(selected: true)
        } else if completedTasks.count == sessionTasks.count {
            HStack(spacing: 9) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(FocusTheme.focusAccent)
                Text("All session tasks are complete")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(FocusTheme.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .focusCard()
        }
    }

    private func taskStack(_ rows: [TaskRecord]) -> some View {
        VStack(spacing: 9) {
            ForEach(rows) { task in
                Button {
                    focusSession.activate(task.id, startTimer: automaticallyStartAfterSwitching)
                } label: {
                    taskCard(task)
                }
                .buttonStyle(.plain)
                .help("Make current task")
            }
        }
    }

    private func taskCard(_ task: TaskRecord) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(task.title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(FocusTheme.primaryText)
                .lineLimit(1)

            HStack {
                Text(durationLabel(focusSession.totalDuration(for: task.id)))
                Spacer()
                TimelineView(.periodic(from: .now, by: 1)) { context in
                     Text(clockLabel(focusSession.remainingTime(for: task.id, at: context.date)))
                        .monospacedDigit()
                }
            }
            .font(.system(size: 12))
            .foregroundStyle(FocusTheme.secondaryText)
        }
        .padding(.horizontal, 15)
        .frame(minHeight: 68)
        .contentShape(RoundedRectangle(cornerRadius: FocusTheme.Radius.card, style: .continuous))
        .focusCard()
    }

    private var completedSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Done")
                Spacer()
                Text("\(completedTasks.count)")
                    .monospacedDigit()
            }
            .font(.system(size: 14))
            .foregroundStyle(FocusTheme.secondaryText)
            .padding(.top, 14)

            ForEach(completedTasks) { task in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(task.title)
                            .strikethrough()
                            .lineLimit(1)
                        Text(durationLabel(focusSession.totalDuration(for: task.id)))
                    }
                    Spacer()
                     Text(durationLabel(focusSession.remainingTime(for: task.id)))
                        .monospacedDigit()
                     Button { restore(task) } label: {
                         Image(systemName: "arrow.uturn.backward")
                             .font(.system(size: 10, weight: .medium))
                             .frame(width: FocusTheme.minimumInteractiveTarget, height: FocusTheme.minimumInteractiveTarget)
                             .background(hoveredControl == "restore" ? FocusTheme.hoverBackground : .clear, in: Circle())
                     }
                     .buttonStyle(.plain)
                     .contentShape(Circle())
                     .accessibilityLabel("Restore task")
                     .help("Undo completion")
                     .onHover { isHovering in hoveredControl = isHovering ? "restore" : nil }
                }
                .font(.system(size: 12))
                .foregroundStyle(FocusTheme.tertiaryText)
                .padding(.horizontal, 15)
                .frame(minHeight: 60)
                .focusCard()
            }
        }
    }

    private var sectionDivider: some View {
        Rectangle().fill(Color.white.opacity(0.10)).frame(height: 1)
    }

    private var footer: some View {
        HStack {
            Button("Hide") { FocusOverlayController.shared.hide() }
                .buttonStyle(FocusOverlayFooterButtonStyle(isHovered: hoveredControl == "hide"))
                .onHover { isHovering in hoveredControl = isHovering ? "hide" : nil }
            Spacer()
            Button("Stop Focus") { focusSession.end() }
                .buttonStyle(FocusOverlayFooterButtonStyle(isHovered: hoveredControl == "stop"))
                .onHover { isHovering in hoveredControl = isHovering ? "stop" : nil }
        }
        .font(.system(size: 11, weight: .medium))
        .padding(.top, 16)
    }

    private func durationMenu(for task: TaskRecord) -> some View {
        Menu {
            ForEach([15, 25, 45, 60], id: \.self) { minutes in
                Button(FocusDurationFormatter.string(forMinutes: minutes)) {
                    focusSession.setDuration(TimeInterval(minutes * 60), for: task.id)
                }
            }
        } label: {
             Image(systemName: "timer")
                 .frame(width: FocusTheme.minimumInteractiveTarget, height: FocusTheme.minimumInteractiveTarget)
                 .background(hoveredControl == "duration" ? FocusTheme.hoverBackground : Color.white.opacity(0.07), in: Circle())
                 .foregroundStyle(hoveredControl == "duration" ? FocusTheme.primaryText : FocusTheme.secondaryText)
         }
         .menuStyle(.borderlessButton)
         .onHover { isHovering in hoveredControl = isHovering ? "duration" : nil }
        .fixedSize()
        .accessibilityLabel("Change estimated duration")
        .help("Change estimated duration")
    }

    private func complete(_ task: TaskRecord) {
        if !task.isCompleted {
            TaskRepository(modelContext: modelContext).toggleCompletion(for: task, among: tasks)
        }
        focusSession.complete(task.id)
    }

    private func restore(_ task: TaskRecord) {
        if task.isCompleted {
            TaskRepository(modelContext: modelContext).toggleCompletion(for: task, among: tasks)
        }
        focusSession.restore(task.id)
    }

    private func durationLabel(_ interval: TimeInterval) -> String {
        FocusDurationFormatter.string(forMinutes: Int(interval) / 60)
    }

    private func clockLabel(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval))
        return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds / 60) % 60, seconds % 60)
    }

}

private struct FocusOverlayFooterButtonStyle: ButtonStyle {
    let isHovered: Bool
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isHovered || configuration.isPressed || isFocused ? FocusTheme.secondaryText : FocusTheme.tertiaryText)
            .padding(.horizontal, 8)
            .frame(minHeight: FocusTheme.minimumInteractiveTarget)
            .background((isHovered || configuration.isPressed) ? FocusTheme.hoverBackground : .clear, in: RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
                    .stroke(isFocused ? FocusTheme.focusAccent : .clear, lineWidth: 1)
            }
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

private enum SessionFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case remaining = "Remaining"
    case done = "Done"

    var id: Self { self }
}
