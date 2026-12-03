import Foundation
import Testing

@testable import TaskCore

@Suite struct InMemoryTaskRepositoryTests {
    let repository = InMemoryTaskRepository(now: { Date(timeIntervalSince1970: 1_796_311_800) })

    @Test func createsAndListsNewestFirst() async throws {
        let first = try await repository.createTask(CreateTaskRequest(title: "First"))
        let second = try await repository.createTask(CreateTaskRequest(title: "Second"))
        #expect(second.createdAt > first.createdAt)
        #expect(try await repository.listTasks().map(\.title) == ["Second", "First"])
        #expect(try await repository.getTask(id: first.id) == first)
    }

    @Test func updatesAndValidatesBeforeTheLookup() async throws {
        let task = try await repository.createTask(CreateTaskRequest(title: "A"))
        let updated = try await repository.updateTask(id: task.id, UpdateTaskRequest(status: .set(.done)))
        #expect(updated.status == .done)
        #expect(updated.updatedAt > task.updatedAt)

        await #expect(throws: TaskError.validation([.init(path: "title", message: "Title is required")])) {
            try await repository.updateTask(id: UUID(), UpdateTaskRequest(title: .set(" ")))
        }
        await #expect(throws: TaskError.notFound) {
            try await repository.updateTask(id: UUID(), UpdateTaskRequest(status: .set(.done)))
        }
    }

    @Test func hidesSoftDeletedTasks() async throws {
        let task = try await repository.createTask(CreateTaskRequest(title: "A"))
        try await repository.deleteTask(id: task.id)

        #expect(try await repository.listTasks().isEmpty)
        await #expect(throws: TaskError.notFound) { try await repository.getTask(id: task.id) }
        await #expect(throws: TaskError.notFound) { try await repository.deleteTask(id: task.id) }
        await #expect(throws: TaskError.notFound) {
            try await repository.updateTask(id: task.id, UpdateTaskRequest(status: .set(.done)))
        }
        #expect(try await repository.exportTasks().tasks.isEmpty)
    }

    @Test func exportsAndImportsIntoAnotherRepository() async throws {
        _ = try await repository.createTask(CreateTaskRequest(title: "A"))
        _ = try await repository.createTask(CreateTaskRequest(title: "B", description: "b"))
        let file = try await repository.exportTasks().encoded()

        let other = InMemoryTaskRepository()
        let summary = try await other.importTasks(TaskExport.decode(file))
        #expect(summary == TaskImportSummary(added: 2))
        #expect(try await other.listTasks() == repository.listTasks())

        // Importing the same file again changes nothing.
        #expect(try await other.importTasks(TaskExport.decode(file)) == TaskImportSummary(skipped: 2))
    }

    @Test func roundTripsTimestampsWithSubMillisecondClocks() async throws {
        let repository = InMemoryTaskRepository(now: { Date(timeIntervalSince1970: 1_796_311_800.123_456) })
        let task = try await repository.createTask(CreateTaskRequest(title: "A"))
        let decoded = try TaskExport.decode(await repository.exportTasks().encoded())
        #expect(decoded.tasks == [task])
    }
}
