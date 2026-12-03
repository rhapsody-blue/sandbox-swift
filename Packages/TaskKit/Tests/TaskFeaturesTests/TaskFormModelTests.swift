import Foundation
import TaskCore
import Testing

@testable import TaskFeatures

@Suite struct TaskFormModelTests {
    @Test func createsATrimmedTask() async throws {
        let store = TaskStore(repository: InMemoryTaskRepository())
        let model = TaskFormModel(mode: .create, store: store)
        #expect(model.navigationTitle == "Create a task")
        #expect(model.submitLabel == "Create task")
        model.title = "  Buy milk "
        model.description = "   "

        let task = try #require(await model.submit())
        #expect(task.title == "Buy milk")
        #expect(task.description == nil)
        #expect(store.tasks == [task])
    }

    @Test func showsFieldErrorsWithoutSaving() async {
        let store = TaskStore(repository: InMemoryTaskRepository())
        let model = TaskFormModel(mode: .create, store: store)
        model.description = String(repeating: "a", count: 2001)

        #expect(await model.submit() == nil)
        #expect(
            model.fieldErrors == [
                "title": "Title is required", "description": "Description must be 2000 characters or fewer",
            ])
        #expect(store.tasks.isEmpty)
    }

    @Test func editsTitleDescriptionAndStatus() async throws {
        let store = TaskStore(repository: InMemoryTaskRepository())
        let task = try await store.createTask(CreateTaskRequest(title: "A", description: "d"))
        let model = TaskFormModel(mode: .edit(task), store: store)
        #expect(model.navigationTitle == "Edit task")
        #expect((model.title, model.description, model.status) == ("A", "d", .todo))
        model.title = "B"
        model.description = ""
        model.status = .done

        let saved = try #require(await model.submit())
        #expect((saved.title, saved.description, saved.status) == ("B", nil, .done))
    }

    @Test func showsAFormErrorWhenTheTaskIsGone() async throws {
        let repository = InMemoryTaskRepository()
        let store = TaskStore(repository: repository)
        let task = try await store.createTask(CreateTaskRequest(title: "A"))
        try await repository.deleteTask(id: task.id)

        let model = TaskFormModel(mode: .edit(task), store: store)
        #expect(await model.submit() == nil)
        #expect(model.formError == "Task not found.")
        #expect(store.tasks.isEmpty)
    }
}
