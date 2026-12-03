import Foundation
import TaskCore
import Testing

@testable import TaskPersistence

/// The same behavior checks against both repositories, so the SwiftData store
/// and the in-memory one (used by view model tests) cannot drift apart.
@Suite struct RepositoryContractTests {
    enum Kind: String, CaseIterable, CustomTestStringConvertible {
        case inMemory, swiftData

        var testDescription: String { rawValue }

        func make() throws -> any TaskRepository {
            let clock: @Sendable () -> Date = { Date(timeIntervalSince1970: 1_796_311_800.123_456) }
            switch self {
            case .inMemory:
                return InMemoryTaskRepository(now: clock)
            case .swiftData:
                return SwiftDataTaskRepository(
                    modelContainer: try TaskStoreContainer.make(location: .inMemory), now: clock)
            }
        }
    }

    @Test(arguments: Kind.allCases)
    func createsGetsAndListsNewestFirst(_ kind: Kind) async throws {
        let repository = try kind.make()
        let first = try await repository.createTask(CreateTaskRequest(title: " First ", description: "d"))
        let second = try await repository.createTask(CreateTaskRequest(title: "Second"))

        #expect(first.title == "First")
        #expect(first.status == .todo)
        #expect(second.createdAt > first.createdAt)
        #expect(try await repository.listTasks() == [second, first])
        #expect(try await repository.getTask(id: first.id) == first)
    }

    @Test(arguments: Kind.allCases)
    func updatesOnlyTheGivenFields(_ kind: Kind) async throws {
        let repository = try kind.make()
        let task = try await repository.createTask(CreateTaskRequest(title: "A", description: "d"))

        let updated = try await repository.updateTask(id: task.id, UpdateTaskRequest(status: .set(.inProgress)))
        #expect((updated.title, updated.description, updated.status) == ("A", "d", .inProgress))
        #expect(updated.updatedAt > task.updatedAt)

        let cleared = try await repository.updateTask(id: task.id, UpdateTaskRequest(description: .set(nil)))
        #expect(cleared.description == nil)
        #expect(try await repository.getTask(id: task.id) == cleared)
    }

    @Test(arguments: Kind.allCases)
    func validatesBeforeLookingUp(_ kind: Kind) async throws {
        let repository = try kind.make()
        await #expect(throws: TaskError.validation([.init(path: "title", message: "Title is required")])) {
            try await repository.createTask(CreateTaskRequest(title: "  "))
        }
        await #expect(throws: TaskError.validation([.init(path: "title", message: "Title is required")])) {
            try await repository.updateTask(id: UUID(), UpdateTaskRequest(title: .set("")))
        }
        await #expect(throws: TaskError.notFound) {
            try await repository.updateTask(id: UUID(), UpdateTaskRequest(status: .set(.done)))
        }
        #expect(try await repository.listTasks().isEmpty)
    }

    @Test(arguments: Kind.allCases)
    func hidesSoftDeletedTasks(_ kind: Kind) async throws {
        let repository = try kind.make()
        let kept = try await repository.createTask(CreateTaskRequest(title: "Kept"))
        let deleted = try await repository.createTask(CreateTaskRequest(title: "Deleted"))
        try await repository.deleteTask(id: deleted.id)

        #expect(try await repository.listTasks() == [kept])
        #expect(try await repository.exportTasks().tasks == [kept])
        await #expect(throws: TaskError.notFound) { try await repository.getTask(id: deleted.id) }
        await #expect(throws: TaskError.notFound) { try await repository.deleteTask(id: deleted.id) }
        await #expect(throws: TaskError.notFound) {
            try await repository.updateTask(id: deleted.id, UpdateTaskRequest(status: .set(.done)))
        }
    }

    @Test(arguments: Kind.allCases)
    func importsWithTheSharedRules(_ kind: Kind) async throws {
        let repository = try kind.make()
        let existing = try await repository.createTask(CreateTaskRequest(title: "Existing"))
        let deleted = try await repository.createTask(CreateTaskRequest(title: "Deleted"))
        try await repository.deleteTask(id: deleted.id)

        var newer = existing
        newer.title = "Existing, edited elsewhere"
        newer.updatedAt = existing.updatedAt.addingTimeInterval(60)
        var restored = deleted
        restored.updatedAt = deleted.updatedAt.addingTimeInterval(60)
        let added = TaskItem(
            title: "  Added  ", dueDate: LocalDate("2026-12-10"),
            createdAt: existing.createdAt.addingTimeInterval(-60).roundedToMilliseconds,
            updatedAt: existing.createdAt.addingTimeInterval(-60).roundedToMilliseconds)
        let invalid = TaskItem(title: "")

        let summary = try await repository.importTasks(
            TaskExport(exportedAt: .now, tasks: [newer, restored, added, invalid]))

        #expect(summary == TaskImportSummary(added: 1, updated: 2, invalid: 1))
        var expectedAdded = added
        expectedAdded.title = "Added"
        #expect(try await repository.listTasks() == [restored, newer, expectedAdded])
    }

    @Test(arguments: Kind.allCases)
    func exportsAFileAnotherStoreCanImport(_ kind: Kind) async throws {
        let repository = try kind.make()
        _ = try await repository.createTask(CreateTaskRequest(title: "A"))
        _ = try await repository.createTask(CreateTaskRequest(title: "B", description: "b"))
        let file = try await repository.exportTasks().encoded()

        for other in Kind.allCases {
            let target = try other.make()
            #expect(try await target.importTasks(TaskExport.decode(file)) == TaskImportSummary(added: 2))
            #expect(try await target.listTasks() == repository.listTasks())
        }
    }
}
