import Foundation
import Testing
@testable import FocusTasks

@Test func selectionCanBeToggledAndCleared() {
    let state = AppState()
    let taskID = UUID()

    state.toggleSelection(for: taskID, isCompleted: false)
    #expect(state.selectedTaskCount == 1)

    state.toggleSelection(for: taskID, isCompleted: false)
    #expect(state.selectedTaskCount == 0)

    state.toggleSelection(for: taskID, isCompleted: false)
    state.leaveSelectionMode()
    #expect(state.selectedTaskCount == 0)
    #expect(!state.isSelectionMode)
}

@Test func focusQueuePreservesOrderAndRejectsDuplicatesAndCompletedTasks() {
    let state = AppState()
    let first = UUID()
    let second = UUID()
    let completed = UUID()

    state.addToFocusQueue(second)
    state.addToFocusQueue(first)
    state.addToFocusQueue(second)
    state.addToFocusQueue(completed, isCompleted: true)

    #expect(state.focusQueueTaskIDs == [second, first])
}

@Test func focusQueueCanMoveForwardBackwardAndToItsEdges() {
    let state = AppState()
    let tasks = (0..<4).map { _ in UUID() }
    tasks.forEach { state.addToFocusQueue($0) }

    state.moveFocusQueueTask(from: 0, to: 3)
    #expect(state.focusQueueTaskIDs == [tasks[1], tasks[2], tasks[3], tasks[0]])

    state.moveFocusQueueTask(from: 3, to: 0)
    #expect(state.focusQueueTaskIDs == tasks)

    state.moveFocusQueueTask(from: 1, to: 2)
    #expect(state.focusQueueTaskIDs == [tasks[0], tasks[2], tasks[1], tasks[3]])
}

@Test func focusQueueRemovesInvalidTasksAndCalculatesDuration() {
    let state = AppState()
    let first = UUID()
    let second = UUID()
    state.addToFocusQueue(first)
    state.addToFocusQueue(second)

    #expect(state.estimatedFocusDuration(taskDurations: [first: 15 * 60, second: 30 * 60]) == 45 * 60)

    state.reconcileFocusQueue(with: [first])
    #expect(state.focusQueueTaskIDs == [first])
    #expect(state.estimatedFocusDuration(taskDurations: [first: 15 * 60, second: 30 * 60]) == 15 * 60)
}

@Test func focusQueueRemovesOneTaskWithoutDisturbingOrder() {
    let state = AppState()
    let first = UUID()
    let second = UUID()
    let third = UUID()
    [first, second, third].forEach { state.addToFocusQueue($0) }

    state.removeSelection(for: second)

    #expect(state.focusQueueTaskIDs == [first, third])
}

@Test func focusQueueCanMoveAQueuedIDToAnotherCardsPosition() {
    let state = AppState()
    let first = UUID()
    let second = UUID()
    let third = UUID()
    [first, second, third].forEach { state.addToFocusQueue($0) }

    state.moveFocusQueueTask(first, to: third)

    #expect(state.focusQueueTaskIDs == [second, third, first])
}
