import Foundation
import Observation

enum TaskFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case active = "Active"
    case completed = "Completed"

    var id: Self { self }
}

@Observable
final class AppState {
    var filter: TaskFilter = .all
    var isSelectionMode = false
    private(set) var focusQueueTaskIDs: [UUID] = []

    var selectedTaskCount: Int { focusQueueTaskIDs.count }

    func isQueued(_ taskID: UUID) -> Bool {
        focusQueueTaskIDs.contains(taskID)
    }

    func toggleSelection(for taskID: UUID, isCompleted: Bool) {
        guard !isCompleted || isQueued(taskID) else { return }
        isQueued(taskID) ? removeSelection(for: taskID) : addToFocusQueue(taskID, isCompleted: isCompleted)
    }

    func addToFocusQueue(_ taskID: UUID, isCompleted: Bool = false) {
        guard !isCompleted, !isQueued(taskID) else { return }
        focusQueueTaskIDs.append(taskID)
    }

    func clearSelection() {
        focusQueueTaskIDs.removeAll()
    }

    func removeSelection(for taskID: UUID) {
        focusQueueTaskIDs.removeAll { $0 == taskID }
    }

    func moveFocusQueueTask(from source: Int, to destination: Int) {
        guard focusQueueTaskIDs.indices.contains(source),
              destination >= 0, destination < focusQueueTaskIDs.count,
              source != destination else { return }
        let taskID = focusQueueTaskIDs.remove(at: source)
        focusQueueTaskIDs.insert(taskID, at: destination)
    }

    func moveFocusQueueTask(_ taskID: UUID, to destinationID: UUID) {
        guard let source = focusQueueTaskIDs.firstIndex(of: taskID),
              let destination = focusQueueTaskIDs.firstIndex(of: destinationID),
              source != destination else { return }
        let movedID = focusQueueTaskIDs.remove(at: source)
        focusQueueTaskIDs.insert(movedID, at: min(destination, focusQueueTaskIDs.count))
    }

    func reconcileFocusQueue(with activeTaskIDs: Set<UUID>) {
        focusQueueTaskIDs.removeAll { !activeTaskIDs.contains($0) }
    }

    func estimatedFocusDuration(
        taskDurations: [UUID: TimeInterval],
        defaultDuration: TimeInterval = 0
    ) -> TimeInterval {
        focusQueueTaskIDs.reduce(0) {
            let duration = taskDurations[$1] ?? 0
            return $0 + max(0, duration > 0 ? duration : defaultDuration)
        }
    }

    func leaveSelectionMode() {
        isSelectionMode = false
        clearSelection()
    }
}
