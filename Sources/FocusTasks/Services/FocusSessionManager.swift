import Foundation
import Observation

/// Session-only state shared by the future main-window handoff and focus overlay.
/// It deliberately stores timestamps rather than relying on a frequent timer tick.
@Observable
final class FocusSessionManager {
    private(set) var isActive = false
    private(set) var orderedTaskIDs: [UUID] = []
    private(set) var activeTaskID: UUID?
    private(set) var timerStates: [UUID: TaskTimerState] = [:]
    /// Completed tasks stay in the session so their timer state can be restored by Undo.
    private(set) var completedTaskIDs = Set<UUID>()

    var activeTimerIsRunning: Bool {
        guard let activeTaskID else { return false }
        return isRunning(taskID: activeTaskID)
    }

    func begin(
        with taskIDs: [UUID],
        defaultDuration: TimeInterval,
        at date: Date = .now
    ) {
        let uniqueTaskIDs = taskIDs.reduce(into: [UUID]()) { result, taskID in
            if !result.contains(taskID) { result.append(taskID) }
        }
        guard !uniqueTaskIDs.isEmpty, defaultDuration > 0 else { return }
        isActive = true
        orderedTaskIDs = uniqueTaskIDs
        activeTaskID = uniqueTaskIDs.first
        timerStates = Dictionary(
            uniqueKeysWithValues: uniqueTaskIDs.map { ($0, TaskTimerState(totalDuration: defaultDuration)) }
        )
        timerStates[uniqueTaskIDs[0]]?.runStartedAt = date
        completedTaskIDs = []
    }

    func end() {
        isActive = false
        orderedTaskIDs = []
        activeTaskID = nil
        timerStates = [:]
        completedTaskIDs = []
    }

    func isRunning(taskID: UUID, at date: Date = .now) -> Bool {
        guard let state = timerStates[taskID] else { return false }
        return state.runStartedAt != nil && state.remainingTime(at: date) > 0
    }

    func remainingTime(for taskID: UUID, at date: Date = .now) -> TimeInterval {
        timerStates[taskID]?.remainingTime(at: date) ?? 0
    }

    /// The configured estimate for a task in the current session.
    func totalDuration(for taskID: UUID) -> TimeInterval {
        timerStates[taskID]?.totalDuration ?? 0
    }

    /// Time already spent on a task in this session, including a live run.
    func elapsedTime(for taskID: UUID, at date: Date = .now) -> TimeInterval {
        guard let state = timerStates[taskID] else { return 0 }
        return max(0, state.totalDuration - state.remainingTime(at: date))
    }

    func isExpired(taskID: UUID, at date: Date = .now) -> Bool {
        guard let state = timerStates[taskID] else { return false }
        return state.hasHandledCompletionFeedback && state.remainingTime(at: date) == 0
    }

    func toggleTimer(at date: Date = .now) {
        processExpirations(at: date)
        guard let taskID = activeTaskID, var state = timerStates[taskID] else { return }
        if let startedAt = state.runStartedAt {
            state.accumulatedElapsed += max(0, date.timeIntervalSince(startedAt))
            state.runStartedAt = nil
        } else if state.remainingTime(at: date) > 0 {
            state.runStartedAt = date
        }
        timerStates[taskID] = state
    }

    func activate(_ taskID: UUID, startTimer: Bool = false, at date: Date = .now) {
        processExpirations(at: date)
        guard orderedTaskIDs.contains(taskID),
              !completedTaskIDs.contains(taskID),
              activeTaskID != taskID else { return }
        pauseActiveTimer(at: date)
        activeTaskID = taskID
        if startTimer { toggleTimer(at: date) }
    }

    func setDuration(_ duration: TimeInterval, for taskID: UUID, at date: Date = .now) {
        guard duration > 0, var state = timerStates[taskID] else { return }
        let wasRunning = state.runStartedAt != nil
        state.totalDuration = duration
        state.accumulatedElapsed = 0
        state.runStartedAt = wasRunning ? date : nil
        state.hasHandledCompletionFeedback = false
        timerStates[taskID] = state
    }

    /// Stops expired countdowns and returns task IDs that have newly reached zero.
    /// Calling this from a low-frequency UI refresh is sufficient because elapsed time
    /// is always derived from timestamps.
    @discardableResult
    func processExpirations(at date: Date = .now) -> [UUID] {
        var newlyExpired: [UUID] = []

        for taskID in orderedTaskIDs {
            guard var state = timerStates[taskID], state.runStartedAt != nil,
                  state.remainingTime(at: date) == 0 else { continue }

            state.accumulatedElapsed = state.totalDuration
            state.runStartedAt = nil
            if !state.hasHandledCompletionFeedback {
                state.hasHandledCompletionFeedback = true
                newlyExpired.append(taskID)
            }
            timerStates[taskID] = state
        }

        return newlyExpired
    }

    func hasCompletedInSession(_ taskID: UUID) -> Bool {
        completedTaskIDs.contains(taskID)
    }

    /// Marks a task completed for the current session while retaining its timer for Undo.
    func complete(_ taskID: UUID, at date: Date = .now) {
        guard orderedTaskIDs.contains(taskID), !completedTaskIDs.contains(taskID) else { return }
        if activeTaskID == taskID { pauseActiveTimer(at: date) }
        completedTaskIDs.insert(taskID)

        if activeTaskID == taskID {
            activeTaskID = orderedTaskIDs.first { !completedTaskIDs.contains($0) }
        }
    }

    /// Restores a task that was completed during this session, preserving its timer state.
    func restore(_ taskID: UUID) {
        guard completedTaskIDs.remove(taskID) != nil else { return }
        if activeTaskID == nil { activeTaskID = taskID }
    }

    func remove(_ taskID: UUID, at date: Date = .now) {
        if activeTaskID == taskID { pauseActiveTimer(at: date) }
        orderedTaskIDs.removeAll { $0 == taskID }
        timerStates[taskID] = nil
        completedTaskIDs.remove(taskID)
        if activeTaskID == taskID {
            activeTaskID = orderedTaskIDs.first { !completedTaskIDs.contains($0) }
        }
        if orderedTaskIDs.isEmpty { end() }
    }

    private func pauseActiveTimer(at date: Date) {
        guard let taskID = activeTaskID,
              var state = timerStates[taskID],
              let startedAt = state.runStartedAt else { return }
        state.accumulatedElapsed += max(0, date.timeIntervalSince(startedAt))
        state.accumulatedElapsed = min(state.totalDuration, state.accumulatedElapsed)
        state.runStartedAt = nil
        timerStates[taskID] = state
    }
}

/// The authoritative per-task countdown representation for the next increment.
/// Remaining time is derived from these values, so sleep or a delayed UI refresh
/// cannot make the timer inaccurate.
struct TaskTimerState: Sendable, Equatable {
    var totalDuration: TimeInterval
    var accumulatedElapsed: TimeInterval = 0
    var runStartedAt: Date?
    var hasHandledCompletionFeedback = false

    init(totalDuration: TimeInterval) {
        self.totalDuration = totalDuration
    }

    func remainingTime(at date: Date = .now) -> TimeInterval {
        let liveElapsed = runStartedAt.map { max(0, date.timeIntervalSince($0)) } ?? 0
        return max(0, totalDuration - accumulatedElapsed - liveElapsed)
    }
}
