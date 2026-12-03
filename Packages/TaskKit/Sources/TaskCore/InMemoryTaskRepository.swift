import Foundation

/// A `TaskRepository` kept in memory, with the same rules as the SwiftData
/// store. Used by unit tests of the view models (and usable on any platform).
public actor InMemoryTaskRepository: TaskRepository {
    private var tasks: [UUID: TaskItem]
    private let now: @Sendable () -> Date
    private var lastTimestamp: Date

    /// - Parameters:
    ///   - tasks: initial tasks (deleted ones included).
    ///   - now: the clock. Timestamps are made strictly increasing, so the
    ///     order is deterministic even within one clock tick.
    public init(tasks: [TaskItem] = [], now: @escaping @Sendable () -> Date = { .now }) {
        self.tasks = Dictionary(tasks.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        self.now = now
        self.lastTimestamp = tasks.map(\.updatedAt).max() ?? .distantPast
    }

    public func listTasks() async throws(TaskError) -> [TaskItem] {
        visibleTasks()
    }

    public func getTask(id: UUID) async throws(TaskError) -> TaskItem {
        guard let task = tasks[id], !task.isDeleted else { throw .notFound }
        return task
    }

    public func createTask(_ request: CreateTaskRequest) async throws(TaskError) -> TaskItem {
        let task = try TaskItem.make(from: request, now: tick())
        tasks[task.id] = task
        return task
    }

    public func updateTask(id: UUID, _ request: UpdateTaskRequest) async throws(TaskError) -> TaskItem {
        // Validate before the lookup, as the API does.
        var probe = TaskItem(title: "probe")
        try probe.apply(request, now: .distantPast)

        guard var task = tasks[id], !task.isDeleted else { throw .notFound }
        try task.apply(request, now: tick())
        tasks[id] = task
        return task
    }

    public func deleteTask(id: UUID) async throws(TaskError) {
        guard var task = tasks[id], !task.isDeleted else { throw .notFound }
        task.markDeleted(now: tick())
        tasks[id] = task
    }

    public func exportTasks() async throws(TaskError) -> TaskExport {
        TaskExport(exportedAt: now(), tasks: visibleTasks())
    }

    public func importTasks(_ export: TaskExport) async throws(TaskError) -> TaskImportSummary {
        let plan = TaskImport.plan(export.tasks) { tasks[$0] }
        for task in plan.upserts {
            tasks[task.id] = task
        }
        return plan.summary
    }

    private func visibleTasks() -> [TaskItem] {
        tasks.values.filter { !$0.isDeleted }.sorted {
            ($0.createdAt, $0.id.uuidString) > ($1.createdAt, $1.id.uuidString)
        }
    }

    private func tick() -> Date {
        lastTimestamp = max(lastTimestamp.addingTimeInterval(0.001), now()).roundedToMilliseconds
        return lastTimestamp
    }
}
