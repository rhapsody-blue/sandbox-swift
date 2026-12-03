import Foundation

/// Where tasks live. `SwiftDataTaskRepository` (TaskPersistence) stores them
/// on the device and `InMemoryTaskRepository` backs tests; an HTTP repository
/// can be added later without changing the view models.
///
/// Every implementation applies the same rules (`TaskItem.make`, `apply`,
/// `markDeleted`, `TaskImport`): deleted tasks are hidden and reported as
/// `notFound`, and lists are newest first.
public protocol TaskRepository: Sendable {
    /// Tasks that are not deleted, newest first.
    func listTasks() async throws(TaskError) -> [TaskItem]
    /// - Throws: `notFound` when the task is missing or deleted.
    func getTask(id: UUID) async throws(TaskError) -> TaskItem
    func createTask(_ request: CreateTaskRequest) async throws(TaskError) -> TaskItem
    /// - Throws: `validation` (checked before the lookup) or `notFound`.
    func updateTask(id: UUID, _ request: UpdateTaskRequest) async throws(TaskError) -> TaskItem
    /// Soft-deletes the task.
    /// - Throws: `notFound` when the task is missing or already deleted.
    func deleteTask(id: UUID) async throws(TaskError)
    /// All tasks that are not deleted, in the export format.
    func exportTasks() async throws(TaskError) -> TaskExport
    /// Merges an export into the store with the `TaskImport` rules.
    func importTasks(_ export: TaskExport) async throws(TaskError) -> TaskImportSummary
}
