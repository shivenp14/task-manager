import Foundation
import SwiftData
import Testing
@testable import FocusTasks

@Test func legacyTasksReceiveKanbanMigrationDefaults() throws {
    let storeDirectory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: storeDirectory, withIntermediateDirectories: true)
    let storeURL = storeDirectory.appending(path: "tasks.store")
    let durationDefaultsKey = "defaultFocusDurationMinutes"
    let priorDefault = UserDefaults.standard.object(forKey: durationDefaultsKey)
    UserDefaults.standard.set(25, forKey: durationDefaultsKey)
    defer {
        try? FileManager.default.removeItem(at: storeDirectory)
        if let priorDefault {
            UserDefaults.standard.set(priorDefault, forKey: durationDefaultsKey)
        } else {
            UserDefaults.standard.removeObject(forKey: durationDefaultsKey)
        }
    }

    do {
        let configuration = ModelConfiguration(url: storeURL)
        let container = try ModelContainer(
            for: Schema(versionedSchema: FocusTasksSchemaV1.self),
            configurations: configuration
        )
        let context = ModelContext(container)
        let laterTask = FocusTasksSchemaV1.TaskRecord(
            title: "Later",
            sortOrder: 8,
            focusDuration: 45 * 60
        )
        let earlierTask = FocusTasksSchemaV1.TaskRecord(
            title: "Earlier",
            sortOrder: 2,
            focusDuration: 0
        )
        laterTask.isCompleted = true
        laterTask.completedAt = .now
        context.insert(laterTask)
        context.insert(earlierTask)
        try context.save()
    }

    let configuration = ModelConfiguration(url: storeURL)
    let migratedContainer = try ModelContainer(
        for: Schema(versionedSchema: FocusTasksSchemaV3.self),
        migrationPlan: FocusTasksMigrationPlan.self,
        configurations: configuration
    )
    let context = ModelContext(migratedContainer)
    let tasks = try context.fetch(
        FetchDescriptor<TaskRecord>(sortBy: [SortDescriptor(\.boardOrder)])
    )

    #expect(tasks.map(\.title) == ["Earlier", "Later"])
    #expect(tasks.map(\.stage) == [.backlog, .backlog])
    #expect(tasks.map(\.previousStage) == [nil, nil])
    #expect(tasks.map(\.previousBoardOrder) == [nil, nil])
    #expect(tasks.map(\.estimatedDurationMinutes) == [25, 45])
    #expect(tasks.map(\.boardOrder) == [0, 1])
    #expect(!tasks[0].isCompleted)
    #expect(tasks[1].isCompleted)
}
