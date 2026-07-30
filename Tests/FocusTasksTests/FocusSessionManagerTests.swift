import Foundation
import Testing
@testable import FocusTasks

@Test func focusSessionDeduplicatesTasksAndCreatesIndependentTimers() {
    let manager = FocusSessionManager()
    let first = UUID()
    let second = UUID()

    manager.begin(with: [first, first, second], defaultDuration: 60)

    #expect(manager.orderedTaskIDs == [first, second])
    #expect(manager.timerStates.count == 2)
    #expect(manager.activeTaskID == first)
}

@Test func beginningSessionAutomaticallyStartsFirstTasksCountdown() {
    let manager = FocusSessionManager()
    let first = UUID()
    let second = UUID()
    let startedAt = Date(timeIntervalSinceReferenceDate: 500)

    manager.begin(with: [first, second], defaultDuration: 60, at: startedAt)

    #expect(manager.isRunning(taskID: first, at: startedAt))
    #expect(!manager.isRunning(taskID: second, at: startedAt))
    #expect(manager.remainingTime(for: first, at: startedAt.addingTimeInterval(12)) == 48)
}

@Test func applyingPredefinedDurationKeepsAutomaticallyStartedTimerRunning() {
    let manager = FocusSessionManager()
    let taskID = UUID()
    let startedAt = Date(timeIntervalSinceReferenceDate: 750)

    manager.begin(with: [taskID], defaultDuration: 25 * 60, at: startedAt)
    manager.setDuration(45 * 60, for: taskID, at: startedAt)

    #expect(manager.isRunning(taskID: taskID, at: startedAt))
    #expect(manager.remainingTime(for: taskID, at: startedAt.addingTimeInterval(10)) == 2_690)
}

@Test func switchingTasksPausesCurrentTimerAndCanStartTheNextOne() {
    let manager = FocusSessionManager()
    let first = UUID()
    let second = UUID()
    let startedAt = Date(timeIntervalSinceReferenceDate: 1_000)
    let switchedAt = startedAt.addingTimeInterval(20)

    manager.begin(with: [first, second], defaultDuration: 100, at: startedAt)
    manager.activate(second, startTimer: true, at: switchedAt)

    #expect(manager.activeTaskID == second)
    #expect(!manager.isRunning(taskID: first, at: switchedAt))
    #expect(manager.remainingTime(for: first, at: switchedAt) == 80)
    #expect(manager.totalDuration(for: first) == 100)
    #expect(manager.elapsedTime(for: first, at: switchedAt) == 20)
    #expect(manager.isRunning(taskID: second, at: switchedAt))
}

@Test func expirationStopsTimerAndOnlyReportsFeedbackOnce() {
    let manager = FocusSessionManager()
    let taskID = UUID()
    let startedAt = Date(timeIntervalSinceReferenceDate: 2_000)

    manager.begin(with: [taskID], defaultDuration: 30, at: startedAt)

    #expect(manager.processExpirations(at: startedAt.addingTimeInterval(29)) == [])
    #expect(manager.processExpirations(at: startedAt.addingTimeInterval(30)) == [taskID])
    #expect(!manager.isRunning(taskID: taskID, at: startedAt.addingTimeInterval(30)))
    #expect(manager.remainingTime(for: taskID, at: startedAt.addingTimeInterval(30)) == 0)
    #expect(manager.processExpirations(at: startedAt.addingTimeInterval(31)) == [])
}

@Test func completionCanBeUndoneWithoutDiscardingTimerProgress() {
    let manager = FocusSessionManager()
    let first = UUID()
    let second = UUID()
    let startedAt = Date(timeIntervalSinceReferenceDate: 3_000)
    let completedAt = startedAt.addingTimeInterval(25)

    manager.begin(with: [first, second], defaultDuration: 90, at: startedAt)
    manager.complete(first, at: completedAt)

    #expect(manager.hasCompletedInSession(first))
    #expect(manager.activeTaskID == second)
    #expect(manager.remainingTime(for: first, at: completedAt) == 65)
    #expect(!manager.isRunning(taskID: first, at: completedAt))

    manager.restore(first)

    #expect(!manager.hasCompletedInSession(first))
    #expect(manager.orderedTaskIDs == [first, second])
    #expect(manager.remainingTime(for: first, at: completedAt) == 65)
}

@Test func resettingAnExpiredTimerClearsItsFinishedState() {
    let manager = FocusSessionManager()
    let taskID = UUID()
    let start = Date(timeIntervalSinceReferenceDate: 4_000)

    manager.begin(with: [taskID], defaultDuration: 10, at: start)
    _ = manager.processExpirations(at: start.addingTimeInterval(10))

    #expect(manager.isExpired(taskID: taskID, at: start.addingTimeInterval(10)))

    manager.setDuration(60, for: taskID)

    #expect(!manager.isExpired(taskID: taskID, at: start.addingTimeInterval(10)))
    #expect(manager.remainingTime(for: taskID, at: start.addingTimeInterval(10)) == 60)
}

@Test func focusSessionPreservesBuilderQueueOrder() {
    let manager = FocusSessionManager()
    let first = UUID()
    let second = UUID()
    let third = UUID()

    manager.begin(with: [third, first, second], defaultDuration: 60)

    #expect(manager.orderedTaskIDs == [third, first, second])
    #expect(manager.activeTaskID == third)
    manager.complete(third)
    #expect(manager.activeTaskID == first)
}
