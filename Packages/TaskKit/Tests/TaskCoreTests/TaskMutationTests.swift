import Foundation
import Testing

@testable import TaskCore

@Suite struct TaskMutationTests {
    let now = Date(timeIntervalSince1970: 1_796_311_800)

    @Test func makesATrimmedTodoTaskWithAV7ID() throws {
        let task = try TaskItem.make(from: CreateTaskRequest(title: "  Buy milk ", description: " 2L "), now: now)
        #expect(task.title == "Buy milk")
        #expect(task.description == " 2L ")
        #expect(task.status == .todo)
        #expect(task.priority == "MEDIUM")
        #expect(task.id.version == 7)
        #expect((task.createdAt, task.updatedAt) == (now, now))
        #expect(task.deletedAt == nil)
    }

    @Test func rejectsInvalidCreateRequests() {
        #expect(throws: TaskError.validation([.init(path: "title", message: "Title is required")])) {
            try TaskItem.make(from: CreateTaskRequest(title: "  "), now: now)
        }
    }

    @Test func appliesOnlyTheSetFields() throws {
        var task = TaskItem(title: "A", description: "d", createdAt: now, updatedAt: now)
        let later = now.addingTimeInterval(60)
        try task.apply(UpdateTaskRequest(status: .set(.done)), now: later)
        #expect((task.title, task.description, task.status) == ("A", "d", .done))
        #expect(task.updatedAt == later)

        try task.apply(UpdateTaskRequest(title: .set(" B "), description: .set(nil)), now: later)
        #expect((task.title, task.description) == ("B", nil))
    }

    @Test func leavesTheTaskUnchangedWhenAnUpdateIsInvalid() {
        var task = TaskItem(title: "A", createdAt: now, updatedAt: now)
        let original = task
        #expect(throws: TaskError.self) {
            try task.apply(UpdateTaskRequest(title: .set(""), status: .set(.done)), now: now.addingTimeInterval(1))
        }
        #expect(task == original)
    }

    @Test func softDeletionSetsDeletedAtAndUpdatedAt() {
        var task = TaskItem(title: "A", createdAt: now, updatedAt: now)
        task.markDeleted(now: now.addingTimeInterval(5))
        #expect(task.isDeleted)
        #expect(task.deletedAt == now.addingTimeInterval(5))
        #expect(task.updatedAt == now.addingTimeInterval(5))
    }
}
