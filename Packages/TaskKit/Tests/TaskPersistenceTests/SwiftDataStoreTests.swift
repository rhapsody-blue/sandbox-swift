import Foundation
import TaskCore
import Testing

@testable import TaskPersistence

@Suite struct SwiftDataStoreTests {
    @Test func keepsTasksAcrossContainers() async throws {
        let directory = try TemporaryDirectory()
        let url = directory.url.appending(path: "Tasks.store")

        let task = try await SwiftDataTaskRepository.make(location: .file(url))
            .createTask(CreateTaskRequest(title: "Persisted", description: "d"))

        let reopened = try SwiftDataTaskRepository.make(location: .file(url))
        #expect(try await reopened.listTasks() == [task])
    }

    @Test func storesStatusAndDueDateAsStringCodes() {
        let task = TaskItem(title: "A", status: .inProgress, dueDate: LocalDate("2026-12-10"))
        let record = TaskRecord(task)
        #expect(record.statusRawValue == "IN_PROGRESS")
        #expect(record.dueDate == "2026-12-10")
        #expect(record.item == task)
    }
}

/// A unique directory under the temporary directory, removed on deinit.
final class TemporaryDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory.appending(path: "TaskKitTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }
}
