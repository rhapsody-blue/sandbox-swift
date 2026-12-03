import Foundation
import Observation
import TaskCore

/// The app's single source of task data. Screens read `tasks` / `task(id:)`
/// and change tasks through the store, so the list and the detail screen stay
/// in sync after an edit or delete without reloading.
@Observable
public final class TaskStore {
    public enum ListState: Equatable, Sendable {
        case idle
        case loading
        case loaded
        /// The last load failed. `tasks` may still hold the previous list.
        case failed(TaskError)
    }

    public private(set) var tasks: [TaskItem] = []
    public private(set) var listState: ListState = .idle

    private let repository: any TaskRepository

    public init(repository: any TaskRepository) {
        self.repository = repository
    }

    /// Loads the list (newest first). A reload keeps showing the current tasks.
    public func loadTasks() async {
        if listState != .loaded { listState = .loading }
        do {
            tasks = try await repository.listTasks()
            listState = .loaded
        } catch {
            listState = .failed(error)
        }
    }

    public func task(id: UUID) -> TaskItem? {
        tasks.first { $0.id == id }
    }

    /// Fetches one task and stores it. `notFound` removes it from the list.
    @discardableResult
    public func fetchTask(id: UUID) async throws(TaskError) -> TaskItem {
        do {
            let task = try await repository.getTask(id: id)
            upsert(task)
            return task
        } catch .notFound {
            remove(id: id)
            throw .notFound
        }
    }

    @discardableResult
    public func createTask(_ request: CreateTaskRequest) async throws(TaskError) -> TaskItem {
        let task = try await repository.createTask(request)
        tasks.insert(task, at: 0)
        return task
    }

    @discardableResult
    public func updateTask(id: UUID, _ request: UpdateTaskRequest) async throws(TaskError) -> TaskItem {
        do {
            let task = try await repository.updateTask(id: id, request)
            upsert(task)
            return task
        } catch .notFound {
            remove(id: id)
            throw .notFound
        }
    }

    /// Deletes a task. A task that is already gone counts as deleted.
    public func deleteTask(id: UUID) async throws(TaskError) {
        do {
            try await repository.deleteTask(id: id)
        } catch .notFound {
            // Already deleted: the outcome the user asked for.
        }
        remove(id: id)
    }

    public func exportTasks() async throws(TaskError) -> TaskExport {
        try await repository.exportTasks()
    }

    /// Imports an export and reloads the list.
    public func importTasks(_ export: TaskExport) async throws(TaskError) -> TaskImportSummary {
        let summary = try await repository.importTasks(export)
        await loadTasks()
        return summary
    }

    private func upsert(_ task: TaskItem) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index] = task
        } else {
            tasks.append(task)
            tasks.sort { $0.createdAt > $1.createdAt }
        }
    }

    private func remove(id: UUID) {
        tasks.removeAll { $0.id == id }
    }
}
