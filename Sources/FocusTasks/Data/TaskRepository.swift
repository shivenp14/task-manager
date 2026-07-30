import Foundation
import SwiftData

enum TaskValidationError: Error, Equatable {
    case emptyTitle
    case invalidDuration
}

struct TaskColumnSummary: Equatable {
    let count: Int
    let estimatedDurationMinutes: Int
}

@MainActor
struct TaskRepository {
    nonisolated static let maximumEstimatedDurationMinutes = 24 * 60

    let modelContext: ModelContext

    // Retained until the existing quick-add UI is replaced by the two-field form.
    func create(title: String, after tasks: [TaskRecord]) {
        _ = try? create(
            title: title,
            estimatedDurationMinutes: 25,
            stage: .backlog,
            after: tasks
        )
    }

    @discardableResult
    func create(
        title: String,
        estimatedDurationMinutes: Int,
        stage: TaskStage,
        after tasks: [TaskRecord]
    ) throws -> TaskRecord {
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedTitle.isEmpty else { throw TaskValidationError.emptyTitle }
        guard (1...Self.maximumEstimatedDurationMinutes).contains(estimatedDurationMinutes) else {
            throw TaskValidationError.invalidDuration
        }

        let nextSortOrder = (tasks.map(\.sortOrder).max() ?? -1) + 1
        let nextBoardOrder = (activeTasks(in: stage, from: tasks).map(\.boardOrder).max() ?? -1) + 1
        let task = TaskRecord(
            title: cleanedTitle,
            sortOrder: nextSortOrder,
            focusDuration: TimeInterval(estimatedDurationMinutes * 60),
            stage: stage,
            estimatedDurationMinutes: estimatedDurationMinutes,
            boardOrder: nextBoardOrder
        )
        modelContext.insert(task)
        save()
        return task
    }

    func rename(_ task: TaskRecord, title: String) {
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedTitle.isEmpty, task.title != cleanedTitle else { return }
        task.title = cleanedTitle
        markChanged(task)
    }

    func move(_ task: TaskRecord, to stage: TaskStage, among tasks: [TaskRecord]) {
        guard !task.isCompleted, task.stage != stage else { return }
        let sourceStage = task.stage
        task.stage = stage
        task.boardOrder = activeTasks(in: stage, from: tasks).count
        markChanged(task, saving: false)
        normalizeActiveOrder(in: sourceStage, tasks: tasks)
        normalizeActiveOrder(in: stage, tasks: tasks)
        save()
    }

    func reorder(
        _ task: TaskRecord,
        to destinationIndex: Int,
        in stage: TaskStage,
        among tasks: [TaskRecord]
    ) {
        guard !task.isCompleted, task.stage == stage else { return }
        var orderedTasks = activeTasks(in: stage, from: tasks)
        guard let sourceIndex = orderedTasks.firstIndex(where: { $0.id == task.id }) else { return }

        orderedTasks.remove(at: sourceIndex)
        orderedTasks.insert(task, at: min(max(0, destinationIndex), orderedTasks.count))
        assignBoardOrder(to: orderedTasks)
        save()
    }

    func reorderCompleted(_ task: TaskRecord, to destinationIndex: Int, among tasks: [TaskRecord]) {
        guard task.isCompleted else { return }
        var orderedTasks = completedTasks(from: tasks)
        guard let sourceIndex = orderedTasks.firstIndex(where: { $0.id == task.id }) else { return }

        orderedTasks.remove(at: sourceIndex)
        orderedTasks.insert(task, at: min(max(0, destinationIndex), orderedTasks.count))
        assignBoardOrder(to: orderedTasks)
        save()
    }

    func complete(_ task: TaskRecord, among tasks: [TaskRecord]) {
        guard !task.isCompleted else { return }
        let sourceStage = task.stage
        let sourceTasks = activeTasks(in: sourceStage, from: tasks)
        let currentCompletedTasks = completedTasks(from: tasks)
        task.previousStage = sourceStage
        task.previousBoardOrder = sourceTasks.firstIndex(where: { $0.id == task.id })
        task.isCompleted = true
        task.completedAt = .now
        task.boardOrder = (currentCompletedTasks.map(\.boardOrder).max() ?? -1) + 1
        markChanged(task, saving: false)
        normalizeActiveOrder(in: sourceStage, tasks: tasks)
        normalizeCompletedOrder(tasks: tasks)
        save()
    }

    func restore(
        _ task: TaskRecord,
        to destinationStage: TaskStage? = nil,
        among tasks: [TaskRecord]
    ) {
        guard task.isCompleted else { return }
        let restoredStage = destinationStage ?? task.previousStage ?? .backlog
        let restoredTasks = activeTasks(in: restoredStage, from: tasks)
        let shouldRestorePreviousPosition = destinationStage == nil || destinationStage == task.previousStage
        let requestedIndex = shouldRestorePreviousPosition
            ? (task.previousBoardOrder ?? restoredTasks.count)
            : restoredTasks.count
        let insertionIndex = min(max(0, requestedIndex), restoredTasks.count)
        task.isCompleted = false
        task.completedAt = nil
        task.stage = restoredStage
        task.previousStage = nil
        task.previousBoardOrder = nil
        var orderedTasks = restoredTasks
        orderedTasks.insert(task, at: insertionIndex)
        markChanged(task, saving: false)
        normalizeCompletedOrder(tasks: tasks)
        assignBoardOrder(to: orderedTasks)
        save()
    }

    func toggleCompletion(for task: TaskRecord, among tasks: [TaskRecord]) {
        if task.isCompleted {
            restore(task, among: tasks)
        } else {
            complete(task, among: tasks)
        }
    }

    func delete(_ task: TaskRecord) {
        modelContext.delete(task)
        save()
    }

    func activeTasks(in stage: TaskStage, from tasks: [TaskRecord]) -> [TaskRecord] {
        tasks
            .filter { !$0.isCompleted && $0.stage == stage }
            .sorted(by: boardOrderComparator)
    }

    func completedTasks(from tasks: [TaskRecord]) -> [TaskRecord] {
        tasks.filter(\.isCompleted).sorted(by: boardOrderComparator)
    }

    func summary(for stage: TaskStage, from tasks: [TaskRecord]) -> TaskColumnSummary {
        let columnTasks = activeTasks(in: stage, from: tasks)
        return TaskColumnSummary(
            count: columnTasks.count,
            estimatedDurationMinutes: columnTasks.reduce(0) { $0 + max(0, $1.estimatedDurationMinutes) }
        )
    }

    func pendingSummary(from tasks: [TaskRecord]) -> TaskColumnSummary {
        let pendingTasks = tasks.filter { !$0.isCompleted }
        return TaskColumnSummary(
            count: pendingTasks.count,
            estimatedDurationMinutes: pendingTasks.reduce(0) { $0 + max(0, $1.estimatedDurationMinutes) }
        )
    }

    func orderedFocusTasks(selectedIDs: [UUID], from tasks: [TaskRecord]) -> [TaskRecord] {
        let activeTasksByID = Dictionary(
            uniqueKeysWithValues: tasks.lazy.filter { !$0.isCompleted }.map { ($0.id, $0) }
        )
        return selectedIDs.compactMap { activeTasksByID[$0] }
    }

    private func normalizeActiveOrder(in stage: TaskStage, tasks: [TaskRecord]) {
        assignBoardOrder(to: activeTasks(in: stage, from: tasks))
    }

    private func normalizeCompletedOrder(tasks: [TaskRecord]) {
        assignBoardOrder(to: completedTasks(from: tasks))
    }

    private func assignBoardOrder(to tasks: [TaskRecord]) {
        for (index, task) in tasks.enumerated() {
            guard task.boardOrder != index else { continue }
            task.boardOrder = index
            markChanged(task, saving: false)
        }
    }

    private func boardOrderComparator(_ lhs: TaskRecord, _ rhs: TaskRecord) -> Bool {
        lhs.boardOrder == rhs.boardOrder ? lhs.sortOrder < rhs.sortOrder : lhs.boardOrder < rhs.boardOrder
    }

    private func markChanged(_ task: TaskRecord, saving: Bool = true) {
        task.updatedAt = .now
        task.hasPendingSync = true
        if saving { save() }
    }

    private func save() {
        do {
            try modelContext.save()
        } catch {
            assertionFailure("Unable to save task changes: \(error.localizedDescription)")
        }
    }
}
