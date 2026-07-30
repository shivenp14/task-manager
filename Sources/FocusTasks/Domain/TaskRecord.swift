import Foundation
import SwiftData

enum TaskStage: String, Codable, CaseIterable {
    case backlog
    case thisWeek
    case today
}

enum FocusTasksSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [TaskRecord.self] }

    @Model
    final class TaskRecord {
        @Attribute(.unique) var id: UUID
        var title: String
        var createdAt: Date
        var updatedAt: Date
        var isCompleted: Bool
        var completedAt: Date?
        var sortOrder: Double
        var focusDuration: TimeInterval
        var remoteIdentifier: String?
        var remoteModifiedAt: Date?
        var hasPendingSync: Bool

        init(
            title: String,
            sortOrder: Double,
            focusDuration: TimeInterval = 25 * 60,
            now: Date = .now
        ) {
            self.id = UUID()
            self.title = title
            self.createdAt = now
            self.updatedAt = now
            self.isCompleted = false
            self.completedAt = nil
            self.sortOrder = sortOrder
            self.focusDuration = focusDuration
            self.remoteIdentifier = nil
            self.remoteModifiedAt = nil
            self.hasPendingSync = true
        }
    }
}

enum FocusTasksSchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)
    static var models: [any PersistentModel.Type] { [TaskRecord.self] }

    @Model
    final class TaskRecord {
        @Attribute(.unique) var id: UUID
        var title: String
        var createdAt: Date
        var updatedAt: Date
        var isCompleted: Bool
        var completedAt: Date?
        var sortOrder: Double
        var focusDuration: TimeInterval
        var stage: TaskStage = TaskStage.backlog
        var previousStage: TaskStage?
        var estimatedDurationMinutes: Int = 25
        var boardOrder: Int = 0

        // Sync metadata is intentionally part of the durable model, even though
        // TickTick connectivity is implemented in a later increment.
        var remoteIdentifier: String?
        var remoteModifiedAt: Date?
        var hasPendingSync: Bool

        init(
            title: String,
            sortOrder: Double,
            focusDuration: TimeInterval = 25 * 60,
            stage: TaskStage = .backlog,
            previousStage: TaskStage? = nil,
            estimatedDurationMinutes: Int? = nil,
            boardOrder: Int? = nil,
            now: Date = .now
        ) {
            self.id = UUID()
            self.title = title
            self.createdAt = now
            self.updatedAt = now
            self.isCompleted = false
            self.completedAt = nil
            self.sortOrder = sortOrder
            self.focusDuration = focusDuration
            self.stage = stage
            self.previousStage = previousStage
            self.estimatedDurationMinutes = estimatedDurationMinutes ?? max(1, Int(focusDuration / 60))
            self.boardOrder = boardOrder ?? max(0, Int(sortOrder))
            self.remoteIdentifier = nil
            self.remoteModifiedAt = nil
            self.hasPendingSync = true
        }

        var formattedFocusDuration: String {
            let minutes = max(1, Int(focusDuration / 60))
            return FocusDurationFormatter.string(forMinutes: minutes)
        }
    }
}

enum FocusTasksSchemaV3: VersionedSchema {
    static let versionIdentifier = Schema.Version(3, 0, 0)
    static var models: [any PersistentModel.Type] { [TaskRecord.self] }

    @Model
    final class TaskRecord {
        @Attribute(.unique) var id: UUID
        var title: String
        var createdAt: Date
        var updatedAt: Date
        var isCompleted: Bool
        var completedAt: Date?
        var sortOrder: Double
        var focusDuration: TimeInterval
        var stage: TaskStage = TaskStage.backlog
        var previousStage: TaskStage?
        var previousBoardOrder: Int?
        var estimatedDurationMinutes: Int = 25
        var boardOrder: Int = 0

        var remoteIdentifier: String?
        var remoteModifiedAt: Date?
        var hasPendingSync: Bool

        init(
            title: String,
            sortOrder: Double,
            focusDuration: TimeInterval = 25 * 60,
            stage: TaskStage = .backlog,
            previousStage: TaskStage? = nil,
            previousBoardOrder: Int? = nil,
            estimatedDurationMinutes: Int? = nil,
            boardOrder: Int? = nil,
            now: Date = .now
        ) {
            self.id = UUID()
            self.title = title
            self.createdAt = now
            self.updatedAt = now
            self.isCompleted = false
            self.completedAt = nil
            self.sortOrder = sortOrder
            self.focusDuration = focusDuration
            self.stage = stage
            self.previousStage = previousStage
            self.previousBoardOrder = previousBoardOrder
            self.estimatedDurationMinutes = estimatedDurationMinutes ?? max(1, Int(focusDuration / 60))
            self.boardOrder = boardOrder ?? max(0, Int(sortOrder))
            self.remoteIdentifier = nil
            self.remoteModifiedAt = nil
            self.hasPendingSync = true
        }

        var formattedFocusDuration: String {
            let minutes = max(1, Int(focusDuration / 60))
            return FocusDurationFormatter.string(forMinutes: minutes)
        }
    }
}

typealias TaskRecord = FocusTasksSchemaV3.TaskRecord

enum FocusTasksMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [FocusTasksSchemaV1.self, FocusTasksSchemaV2.self, FocusTasksSchemaV3.self]
    }

    static var stages: [MigrationStage] { [migrateV1ToV2, migrateV2ToV3] }

    static let migrateV1ToV2 = MigrationStage.custom(
        fromVersion: FocusTasksSchemaV1.self,
        toVersion: FocusTasksSchemaV2.self,
        willMigrate: nil,
        didMigrate: { context in
            let descriptor = FetchDescriptor<FocusTasksSchemaV2.TaskRecord>(
                sortBy: [SortDescriptor(\.sortOrder)]
            )
            let tasks = try context.fetch(descriptor)
            let storedDefault = UserDefaults.standard.integer(forKey: "defaultFocusDurationMinutes")
            let defaultDurationMinutes = storedDefault > 0 ? storedDefault : 25

            for (index, task) in tasks.enumerated() {
                task.stage = .backlog
                task.previousStage = nil
                task.estimatedDurationMinutes = task.focusDuration > 0
                    ? max(1, Int(task.focusDuration / 60))
                    : defaultDurationMinutes
                task.boardOrder = index
            }

            try context.save()
        }
    )

    static let migrateV2ToV3 = MigrationStage.custom(
        fromVersion: FocusTasksSchemaV2.self,
        toVersion: FocusTasksSchemaV3.self,
        willMigrate: nil,
        didMigrate: { context in
            let descriptor = FetchDescriptor<FocusTasksSchemaV3.TaskRecord>()
            let tasks = try context.fetch(descriptor)
            for task in tasks {
                task.previousBoardOrder = nil
            }
            try context.save()
        }
    )
}
