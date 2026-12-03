import Foundation
import SwiftData
import TaskCore
import Testing

@testable import TaskPersistence

/// Every released schema version has a store file in `Fixtures/`
/// (`TaskStoreV<n>.store`) with `FixtureTasks.all`. Opening it with the
/// current schema and migration plan must keep every task.
///
/// When adding a schema version, generate its fixture once with
/// `GENERATE_TASK_STORE_FIXTURE=1 swift test --filter generateFixture` and
/// commit it. Never regenerate or edit an older fixture.
@Suite struct MigrationTests {
    @Test(arguments: [1])
    func opensTheReleasedStore(version: Int) async throws {
        let directory = try TemporaryDirectory()
        let url = directory.url.appending(path: "Tasks.store")
        let fixture = try #require(
            Bundle.module.url(forResource: "TaskStoreV\(version)", withExtension: "store", subdirectory: "Fixtures"))
        try FileManager.default.copyItem(at: fixture, to: url)

        let repository = try SwiftDataTaskRepository.make(location: .file(url))
        #expect(try await repository.listTasks() == FixtureTasks.visible)
        await #expect(throws: TaskError.notFound) { try await repository.getTask(id: FixtureTasks.deleted.id) }
        // The migrated store accepts writes.
        _ = try await repository.createTask(CreateTaskRequest(title: "After migration"))
        #expect(try await repository.listTasks().count == FixtureTasks.visible.count + 1)
    }

    #if os(macOS)
        // Generated with `swift test` on the Mac (it shells out to sqlite3).
        @Test(.enabled(if: ProcessInfo.processInfo.environment["GENERATE_TASK_STORE_FIXTURE"] == "1"))
        func generateFixture() throws {
            let version = TaskSchemaV1.versionIdentifier.major
            let destination = URL(filePath: #filePath).deletingLastPathComponent()
                .appending(path: "Fixtures/TaskStoreV\(version).store")
            guard !FileManager.default.fileExists(atPath: destination.path()) else {
                Issue.record("\(destination.lastPathComponent) exists; never regenerate a released fixture")
                return
            }

            let directory = try TemporaryDirectory()
            let source = directory.url.appending(path: "Tasks.store")
            do {
                let container = try TaskStoreContainer.make(location: .file(source))
                let context = ModelContext(container)
                for task in FixtureTasks.all {
                    context.insert(TaskRecord(task))
                }
                try context.save()
            }
            // One self-contained file (folds in the write-ahead log).
            let process = Process()
            process.executableURL = URL(filePath: "/usr/bin/sqlite3")
            process.arguments = [source.path(), "VACUUM INTO '\(destination.path())'"]
            try process.run()
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
        }
    #endif
}

/// The tasks in every fixture store. Keep this list as it is: older fixtures
/// were written from it.
enum FixtureTasks {
    static func date(_ text: String) -> Date { TaskJSON.parseDate(text)! }

    static let all: [TaskItem] = [
        TaskItem(
            id: UUID(uuidString: "019ae45a-e1fb-7000-8000-000000000001")!,
            title: "Prepare project proposal",
            description: "Outline, budget, and timeline.",
            status: .inProgress,
            dueDate: LocalDate("2026-12-10"),
            createdAt: date("2026-12-01T09:00:00.000Z"),
            updatedAt: date("2026-12-02T10:30:00.250Z")),
        TaskItem(
            id: UUID(uuidString: "019ae45a-e1fb-7000-8000-000000000002")!,
            title: "Review pull request",
            status: .todo,
            createdAt: date("2026-12-01T10:00:00.000Z"),
            updatedAt: date("2026-12-01T10:00:00.000Z")),
        TaskItem(
            id: UUID(uuidString: "019ae45a-e1fb-7000-8000-000000000003")!,
            title: "Book flights",
            description: "",
            status: .done,
            priority: "HIGH",
            createdAt: date("2026-12-01T11:00:00.000Z"),
            updatedAt: date("2026-12-03T08:15:00.123Z")),
        TaskItem(
            id: UUID(uuidString: "019ae45a-e1fb-7000-8000-000000000004")!,
            title: "Deleted task",
            createdAt: date("2026-12-01T12:00:00.000Z"),
            updatedAt: date("2026-12-02T12:00:00.000Z"),
            deletedAt: date("2026-12-02T12:00:00.000Z")),
    ]

    static var deleted: TaskItem { all[3] }

    /// What `listTasks` returns: not deleted, newest first.
    static var visible: [TaskItem] { [all[2], all[1], all[0]] }
}
