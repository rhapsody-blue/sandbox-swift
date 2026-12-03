import Foundation
import TaskCore
import Testing

@testable import TaskFeatures

@Suite struct TaskStoreTests {
    @Test func loadsAndKeepsTheListInSync() async throws {
        let store = TaskStore(repository: InMemoryTaskRepository())
        #expect(store.listState == .idle)
        await store.loadTasks()
        #expect(store.listState == .loaded)
        #expect(store.tasks.isEmpty)

        let first = try await store.createTask(CreateTaskRequest(title: "First"))
        let second = try await store.createTask(CreateTaskRequest(title: "Second"))
        #expect(store.tasks.map(\.id) == [second.id, first.id])

        let updated = try await store.updateTask(id: first.id, UpdateTaskRequest(status: .set(.done)))
        #expect(store.task(id: first.id) == updated)

        try await store.deleteTask(id: second.id)
        #expect(store.tasks.map(\.id) == [first.id])
    }

    @Test func treatsAnAlreadyDeletedTaskAsDeleted() async throws {
        let repository = InMemoryTaskRepository()
        let store = TaskStore(repository: repository)
        let task = try await store.createTask(CreateTaskRequest(title: "A"))
        try await repository.deleteTask(id: task.id)

        try await store.deleteTask(id: task.id)
        #expect(store.tasks.isEmpty)
    }

    @Test func dropsTasksThatTurnOutToBeGone() async throws {
        let repository = InMemoryTaskRepository()
        let store = TaskStore(repository: repository)
        let task = try await store.createTask(CreateTaskRequest(title: "A"))
        try await repository.deleteTask(id: task.id)

        await #expect(throws: TaskError.notFound) { try await store.fetchTask(id: task.id) }
        #expect(store.tasks.isEmpty)
    }

    @Test func reportsLoadFailures() async {
        let store = TaskStore(repository: FailingRepository())
        await store.loadTasks()
        #expect(store.listState == .failed(.persistence("test")))
    }

    @Test func reloadsAfterAnImport() async throws {
        let store = TaskStore(repository: InMemoryTaskRepository())
        await store.loadTasks()
        let summary = try await store.importTasks(TaskExport(exportedAt: .now, tasks: SampleTasks.make()))
        #expect(summary.added == 3)
        #expect(store.tasks.map(\.title) == ["Prepare project proposal", "Review pull request", "Book flights"])
    }
}

/// A repository whose every call fails with `persistence`.
struct FailingRepository: TaskRepository {
    func listTasks() async throws(TaskError) -> [TaskItem] { throw .persistence("test") }
    func getTask(id: UUID) async throws(TaskError) -> TaskItem { throw .persistence("test") }
    func createTask(_ request: CreateTaskRequest) async throws(TaskError) -> TaskItem { throw .persistence("test") }
    func updateTask(id: UUID, _ request: UpdateTaskRequest) async throws(TaskError) -> TaskItem {
        throw .persistence("test")
    }
    func deleteTask(id: UUID) async throws(TaskError) { throw .persistence("test") }
    func exportTasks() async throws(TaskError) -> TaskExport { throw .persistence("test") }
    func importTasks(_ export: TaskExport) async throws(TaskError) -> TaskImportSummary { throw .persistence("test") }
}
