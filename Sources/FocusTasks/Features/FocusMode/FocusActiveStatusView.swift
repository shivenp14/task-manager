import SwiftData
import SwiftUI

/// The main window becomes a quiet, centered session controller while focus is active.
struct FocusActiveStatusView: View {
    @Environment(FocusSessionManager.self) private var focusSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \TaskRecord.sortOrder) private var tasks: [TaskRecord]
    @State private var hoveredControl: String?

    private var activeTask: TaskRecord? {
        guard let activeTaskID = focusSession.activeTaskID else { return nil }
        return tasks.first { $0.id == activeTaskID }
    }

    var body: some View {
        ZStack {
            FocusTheme.appBackground

            if let task = activeTask {
                focusedSession(for: task)
            } else {
                completedSession
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)
    }

    private func focusedSession(for task: TaskRecord) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Circle()
                    .fill(focusSession.activeTimerIsRunning ? FocusTheme.focusAccent : FocusTheme.pausedAccent)
                    .frame(width: 7, height: 7)

                Text(focusSession.activeTimerIsRunning ? "Focus session running" : "Focus session paused")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(FocusTheme.secondaryText)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(focusSession.activeTimerIsRunning ? "Focus session running" : "Focus session paused")
            .animation(reduceMotion ? nil : FocusTheme.Motion.quick, value: focusSession.activeTimerIsRunning)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remainingTime = focusSession.remainingTime(for: task.id, at: context.date)

                Text(clockLabel(remainingTime))
                    .font(.system(size: 72, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(focusSession.activeTimerIsRunning ? FocusTheme.primaryText : FocusTheme.secondaryText)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .accessibilityLabel("Remaining time")
                    .accessibilityValue(clockLabel(remainingTime))
                    .onChange(of: context.date) { _, date in
                        _ = focusSession.processExpirations(at: date)
                    }
            }
            .animation(reduceMotion ? nil : FocusTheme.Motion.quick, value: focusSession.activeTimerIsRunning)
            .padding(.top, 24)

            Text(task.title)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(FocusTheme.primaryText)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .padding(.top, 12)

            Text("Current task")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(FocusTheme.tertiaryText)
                .padding(.top, 7)

            HStack(spacing: 12) {
                Button {
                    focusSession.toggleTimer()
                } label: {
                    Label(
                        focusSession.activeTimerIsRunning ? "Pause" : "Resume",
                        systemImage: focusSession.activeTimerIsRunning ? "pause.fill" : "play.fill"
                    )
                    .frame(minWidth: 92)
                }
                .buttonStyle(FocusStatusButtonStyle(prominent: focusSession.activeTimerIsRunning, isHovered: hoveredControl == "pause"))
                .disabled(focusSession.isExpired(taskID: task.id))
                .contentShape(RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous))
                .onHover { isHovering in hoveredControl = isHovering ? "pause" : nil }
                .accessibilityLabel(focusSession.activeTimerIsRunning ? "Pause timer" : "Resume timer")
                .accessibilityHint(focusSession.activeTimerIsRunning ? "Focus session is running" : "Focus session is paused")
                .animation(reduceMotion ? nil : FocusTheme.Motion.quick, value: focusSession.activeTimerIsRunning)

                durationMenu(for: task)

                Button(role: .destructive) {
                    focusSession.end()
                } label: {
                    Label("End Session", systemImage: "stop.fill")
                        .frame(minWidth: 108)
                }
                .buttonStyle(FocusStatusButtonStyle(prominent: false, isHovered: hoveredControl == "end"))
                .contentShape(RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous))
                .onHover { isHovering in hoveredControl = isHovering ? "end" : nil }
            }
            .padding(.top, 34)
        }
        .padding(48)
        .frame(maxWidth: 620)
    }

    private var completedSession: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(FocusTheme.focusAccent)

            Text("Focus session complete")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(FocusTheme.primaryText)

            Button("End Session") {
                focusSession.end()
            }
            .buttonStyle(FocusStatusButtonStyle(prominent: true, isHovered: hoveredControl == "end"))
            .onHover { isHovering in hoveredControl = isHovering ? "end" : nil }
        }
    }

    private func durationMenu(for task: TaskRecord) -> some View {
        Menu {
            ForEach([15, 25, 45, 60], id: \.self) { minutes in
                Button(FocusDurationFormatter.string(forMinutes: minutes)) {
                    focusSession.setDuration(TimeInterval(minutes * 60), for: task.id)
                }
            }
        } label: {
            Label("Edit Timer", systemImage: "timer")
                .frame(minWidth: 92, minHeight: FocusTheme.minimumInteractiveTarget)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .buttonStyle(FocusStatusButtonStyle(prominent: false, isHovered: hoveredControl == "duration"))
        .onHover { isHovering in hoveredControl = isHovering ? "duration" : nil }
        .help("Change focus duration")
    }

    private func clockLabel(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval.rounded(.up)))
        let hours = seconds / 3_600
        let minutes = (seconds % 3_600) / 60
        let remainder = seconds % 60
        return hours > 0
            ? String(format: "%02d:%02d:%02d", hours, minutes, remainder)
            : String(format: "%02d:%02d", minutes, remainder)
    }
}

private struct FocusStatusButtonStyle: ButtonStyle {
    let prominent: Bool
    let isHovered: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(prominent ? Color.black.opacity(0.82) : FocusTheme.primaryText)
            .padding(.horizontal, 16)
            .frame(minHeight: FocusTheme.minimumInteractiveTarget)
            .background(
                prominent ? FocusTheme.focusAccent : (isHovered ? FocusTheme.hoverBackground : FocusTheme.raisedBackground),
                in: RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
                    .stroke(isFocused ? FocusTheme.focusAccent : (prominent ? .clear : FocusTheme.border), lineWidth: isFocused ? 2 : 1)
            }
            .opacity(configuration.isPressed ? 0.72 : (isEnabled ? 1 : 0.38))
    }
}
