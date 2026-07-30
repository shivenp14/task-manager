import Foundation
import SwiftData
import Testing
@testable import FocusTasks

@MainActor
@Suite(.serialized)
struct TaskRepositoryTests {
    @Test func createsValidatedTaskInRequestedStage() throws {
        let (repository, _) = try makeRepository()

        let task = try repository.create(
            title: "  Plan launch  ",
            estimatedDurationMinutes: 45,
            stage: .thisWeek,
            after: []
        )

        #expect(task.title == "Plan launch")
        #expect(task.stage == .thisWeek)
        #expect(task.estimatedDurationMinutes == 45)
        #expect(task.focusDuration == 45 * 60)
        #expect(task.boardOrder == 0)
    }

    @Test func rejectsInvalidCreationValues() throws {
        let (repository, _) = try makeRepository()

        #expect(throws: TaskValidationError.emptyTitle) {
            try repository.create(title: "  ", estimatedDurationMinutes: 25, stage: .backlog, after: [])
        }
        #expect(throws: TaskValidationError.invalidDuration) {
            try repository.create(title: "Task", estimatedDurationMinutes: 0, stage: .backlog, after: [])
        }
        #expect(throws: TaskValidationError.invalidDuration) {
            try repository.create(
                title: "Task",
                estimatedDurationMinutes: TaskRepository.maximumEstimatedDurationMinutes + 1,
                stage: .backlog,
                after: []
            )
        }
    }

    @Test func movesAndReordersTasksWithStableColumnOrder() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 10, stage: .backlog, after: [])
        let second = try repository.create(title: "Second", estimatedDurationMinutes: 20, stage: .backlog, after: [first])
        let third = try repository.create(title: "Third", estimatedDurationMinutes: 30, stage: .today, after: [first, second])
        let tasks = [first, second, third]

        repository.move(second, to: .today, among: tasks)
        #expect(repository.activeTasks(in: .backlog, from: tasks).map(\.title) == ["First"])
        #expect(repository.activeTasks(in: .today, from: tasks).map(\.title) == ["Third", "Second"])

        repository.reorder(second, to: 0, in: .today, among: tasks)
        #expect(repository.activeTasks(in: .today, from: tasks).map(\.title) == ["Second", "Third"])
        #expect(repository.activeTasks(in: .today, from: tasks).map(\.boardOrder) == [0, 1])
    }

    @Test func completionAndRestorationPreservePriorStageAndMiddlePosition() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 25, stage: .today, after: [])
        let task = try repository.create(title: "Task", estimatedDurationMinutes: 25, stage: .today, after: [first])
        let last = try repository.create(title: "Last", estimatedDurationMinutes: 25, stage: .today, after: [first, task])
        let tasks = [first, task, last]

        repository.complete(task, among: tasks)
        #expect(task.isCompleted)
        #expect(task.previousStage == .today)
        #expect(task.previousBoardOrder == 1)
        #expect(repository.activeTasks(in: .today, from: tasks).map(\.title) == ["First", "Last"])

        repository.restore(task, among: tasks)
        #expect(!task.isCompleted)
        #expect(task.stage == .today)
        #expect(task.previousStage == nil)
        #expect(task.previousBoardOrder == nil)
        #expect(repository.activeTasks(in: .today, from: tasks).map(\.title) == ["First", "Task", "Last"])
        #expect(repository.activeTasks(in: .today, from: tasks).map(\.boardOrder) == [0, 1, 2])
    }

    @Test func restorationClampsSavedPositionAfterDeletion() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 25, stage: .backlog, after: [])
        let task = try repository.create(title: "Task", estimatedDurationMinutes: 25, stage: .backlog, after: [first])
        let last = try repository.create(title: "Last", estimatedDurationMinutes: 25, stage: .backlog, after: [first, task])
        let tasks = [first, task, last]

        repository.complete(task, among: tasks)
        repository.delete(last)
        repository.restore(task, among: [first, task])

        #expect(repository.activeTasks(in: .backlog, from: [first, task]).map(\.title) == ["First", "Task"])
        #expect(repository.activeTasks(in: .backlog, from: [first, task]).map(\.boardOrder) == [0, 1])
    }

    @Test func creationAppendsAfterHighestExistingBoardOrder() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 25, stage: .backlog, after: [])
        let second = try repository.create(title: "Second", estimatedDurationMinutes: 25, stage: .backlog, after: [first])
        let third = try repository.create(title: "Third", estimatedDurationMinutes: 25, stage: .backlog, after: [first, second])
        repository.delete(second)
        let fourth = try repository.create(title: "Fourth", estimatedDurationMinutes: 25, stage: .backlog, after: [first, third])

        #expect(fourth.boardOrder == 3)
    }

    @Test func restoringToDifferentStageAppendsInsteadOfUsingSavedPosition() throws {
        let (repository, _) = try makeRepository()
        let todayFirst = try repository.create(title: "Today first", estimatedDurationMinutes: 25, stage: .today, after: [])
        let task = try repository.create(title: "Task", estimatedDurationMinutes: 25, stage: .today, after: [todayFirst])
        let backlogFirst = try repository.create(title: "Backlog first", estimatedDurationMinutes: 25, stage: .backlog, after: [todayFirst, task])
        let tasks = [todayFirst, task, backlogFirst]

        repository.complete(task, among: tasks)
        repository.restore(task, to: .backlog, among: tasks)

        #expect(repository.activeTasks(in: .backlog, from: tasks).map(\.title) == ["Backlog first", "Task"])
    }

    @Test func assigningExistingBoardOrderDoesNotMarkTasksChanged() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 25, stage: .today, after: [])
        let second = try repository.create(title: "Second", estimatedDurationMinutes: 25, stage: .today, after: [first])
        let timestamp = Date(timeIntervalSince1970: 123)
        first.updatedAt = timestamp
        second.updatedAt = timestamp
        first.hasPendingSync = false
        second.hasPendingSync = false

        repository.reorder(first, to: 0, in: .today, among: [first, second])

        #expect(first.updatedAt == timestamp)
        #expect(second.updatedAt == timestamp)
        #expect(!first.hasPendingSync)
        #expect(!second.hasPendingSync)
    }

    @Test func multipleCompletedTasksRestoreToTheirIndividualPositions() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 25, stage: .today, after: [])
        let second = try repository.create(title: "Second", estimatedDurationMinutes: 25, stage: .today, after: [first])
        let third = try repository.create(title: "Third", estimatedDurationMinutes: 25, stage: .today, after: [first, second])
        let fourth = try repository.create(title: "Fourth", estimatedDurationMinutes: 25, stage: .today, after: [first, second, third])
        let tasks = [first, second, third, fourth]

        repository.complete(second, among: tasks)
        repository.complete(fourth, among: tasks)
        repository.restore(fourth, among: tasks)
        repository.restore(second, among: tasks)

        #expect(repository.activeTasks(in: .today, from: tasks).map(\.title) == ["First", "Second", "Third", "Fourth"])
    }

    @Test func completedTasksCanBeReordered() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 10, stage: .backlog, after: [])
        let second = try repository.create(title: "Second", estimatedDurationMinutes: 20, stage: .today, after: [first])
        let tasks = [first, second]
        repository.complete(first, among: tasks)
        repository.complete(second, among: tasks)

        repository.reorderCompleted(second, to: 0, among: tasks)

        #expect(repository.completedTasks(from: tasks).map(\.title) == ["Second", "First"])
        #expect(repository.completedTasks(from: tasks).map(\.boardOrder) == [0, 1])
    }

    @Test func summariesExcludeDoneAndFocusOrderingRejectsDone() throws {
        let (repository, _) = try makeRepository()
        let backlog = try repository.create(title: "Backlog", estimatedDurationMinutes: 15, stage: .backlog, after: [])
        let today = try repository.create(title: "Today", estimatedDurationMinutes: 30, stage: .today, after: [backlog])
        let done = try repository.create(title: "Done", estimatedDurationMinutes: 60, stage: .today, after: [backlog, today])
        let tasks = [backlog, today, done]
        repository.complete(done, among: tasks)

        #expect(repository.summary(for: .today, from: tasks) == TaskColumnSummary(count: 1, estimatedDurationMinutes: 30))
        #expect(repository.pendingSummary(from: tasks) == TaskColumnSummary(count: 2, estimatedDurationMinutes: 45))
        #expect(repository.orderedFocusTasks(selectedIDs: [today.id, done.id, backlog.id], from: tasks).map(\.id) == [today.id, backlog.id])
    }

    @Test func todayFocusQueueUsesEveryActiveTaskInVisibleBoardOrder() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 25, stage: .today, after: [])
        let second = try repository.create(title: "Second", estimatedDurationMinutes: 15, stage: .today, after: [first])
        let third = try repository.create(title: "Third", estimatedDurationMinutes: 45, stage: .today, after: [first, second])
        let backlog = try repository.create(title: "Backlog", estimatedDurationMinutes: 30, stage: .backlog, after: [first, second, third])
        let tasks = [backlog, third, first, second]

        repository.reorder(third, to: 0, in: .today, among: tasks)

        #expect(repository.activeTasks(in: .today, from: tasks).map(\.id) == [third.id, first.id, second.id])
    }

    @Test func mutationSnapshotRestoresCompletionStageAndBoardPosition() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 25, stage: .today, after: [])
        let task = try repository.create(title: "Task", estimatedDurationMinutes: 25, stage: .today, after: [first])
        let last = try repository.create(title: "Last", estimatedDurationMinutes: 25, stage: .today, after: [first, task])
        let tasks = [first, task, last]
        let snapshot = repository.snapshot(of: tasks)

        repository.complete(task, among: tasks)
        _ = repository.restore(snapshot, among: tasks)

        #expect(!task.isCompleted)
        #expect(task.stage == .today)
        #expect(repository.activeTasks(in: .today, from: tasks).map(\.title) == ["First", "Task", "Last"])
        #expect(repository.activeTasks(in: .today, from: tasks).map(\.boardOrder) == [0, 1, 2])
    }

    @Test func mutationSnapshotRecreatesADeletedTaskWithItsIdentityAndPosition() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 25, stage: .backlog, after: [])
        let task = try repository.create(title: "Deleted", estimatedDurationMinutes: 35, stage: .backlog, after: [first])
        let last = try repository.create(title: "Last", estimatedDurationMinutes: 25, stage: .backlog, after: [first, task])
        let tasks = [first, task, last]
        let taskID = task.id
        let snapshot = repository.snapshot(of: tasks)

        repository.delete(task)
        let restored = repository.restore(snapshot, among: [first, last])

        #expect(restored.first(where: { $0.id == taskID })?.title == "Deleted")
        #expect(repository.activeTasks(in: .backlog, from: restored).map(\.title) == ["First", "Deleted", "Last"])
    }

    @Test func mutationUndoKeepsTasksCreatedAfterTheSnapshotInStableOrder() throws {
        let (repository, _) = try makeRepository()
        let first = try repository.create(title: "First", estimatedDurationMinutes: 25, stage: .today, after: [])
        let task = try repository.create(title: "Task", estimatedDurationMinutes: 25, stage: .today, after: [first])
        let snapshot = repository.snapshot(of: [first, task])

        repository.complete(task, among: [first, task])
        let later = try repository.create(title: "Later", estimatedDurationMinutes: 25, stage: .today, after: [first, task])
        let restored = repository.restore(snapshot, among: repository.allTasks())

        #expect(repository.activeTasks(in: .today, from: restored).map(\.title) == ["First", "Task", "Later"])
        #expect(repository.activeTasks(in: .today, from: restored).map(\.boardOrder) == [0, 1, 2])
        #expect(later.id == restored.first(where: { $0.title == "Later" })?.id)
    }

    private func makeRepository() throws -> (TaskRepository, ModelContainer) {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Schema(versionedSchema: FocusTasksSchemaV3.self),
            configurations: configuration
        )
        return (TaskRepository(modelContext: ModelContext(container)), container)
    }
}
