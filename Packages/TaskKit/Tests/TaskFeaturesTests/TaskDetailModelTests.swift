import Foundation
import TaskCore
import Testing

@testable import TaskFeatures

@Suite struct TaskDetailModelTests {
    @Test func showsACachedTaskAtOnceAndFollowsEdits() async throws {
        let store = TaskStore(repository: InMemoryTaskRepository())
        let task = try await store.createTask(CreateTaskRequest(title: "A"))
        let model = TaskDetailModel(id: task.id, store: store)
        #expect(model.state == .loaded)

        try await store.updateTask(id: task.id, UpdateTaskRequest(title: .set("B")))
        #expect(model.task?.title == "B")
    }

    @Test func reportsMissingTasks() async {
        let model = TaskDetailModel(id: UUID(), store: TaskStore(repository: InMemoryTaskRepository()))
        #expect(model.state == .loading)
        await model.load()
        #expect(model.state == .notFound)
    }

    @Test func deletes() async throws {
        let store = TaskStore(repository: InMemoryTaskRepository())
        let task = try await store.createTask(CreateTaskRequest(title: "A"))
        let model = TaskDetailModel(id: task.id, store: store)
        #expect(await model.delete())
        #expect(store.tasks.isEmpty)
    }

    @Test func showsDeleteFailures() async {
        let model = TaskDetailModel(id: UUID(), store: TaskStore(repository: FailingRepository()))
        #expect(await model.delete() == false)
        #expect(model.deleteError == "Could not save your changes. Please try again.")
    }
}
