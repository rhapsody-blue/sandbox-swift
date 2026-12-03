import Foundation
import SwiftData
import TaskCore

/// The on-device `TaskRepository`. A model actor: it owns its own
/// `ModelContext` and runs off the main actor, and only `TaskItem` values
/// (never records) leave it.
///
/// Applies the shared `TaskCore` rules, so it behaves like
/// `InMemoryTaskRepository`: soft deletion, newest first, validation before
/// lookups, and `TaskImport` for imports. Every change is saved at once; a
/// failed save is rolled back and reported as `persistence`.
@ModelActor
public actor SwiftDataTaskRepository: TaskRepository {
    private var now: @Sendable () -> Date = { .now }
    private var lastTimestamp = Date.distantPast

    /// - Parameter now: the clock. Timestamps are made strictly increasing,
    ///   so the list order is deterministic even within one clock tick.
    public init(modelContainer: ModelContainer, now: @escaping @Sendable () -> Date) {
        let modelContext = ModelContext(modelContainer)
        modelContext.autosaveEnabled = false
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: modelContext)
        self.modelContainer = modelContainer
        self.now = now
    }

    public func listTasks() async throws(TaskError) -> [TaskItem] {
        let descriptor = FetchDescriptor<TaskRecord>(
            predicate: #Predicate { $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse), SortDescriptor(\.id, order: .reverse)]
        )
        return try fetch(descriptor).map(\.item)
    }

    public func getTask(id: UUID) async throws(TaskError) -> TaskItem {
        try visibleRecord(id: id).item
    }

    public func createTask(_ request: CreateTaskRequest) async throws(TaskError) -> TaskItem {
        let task = try TaskItem.make(from: request, now: tick())
        modelContext.insert(TaskRecord(task))
        try save()
        return task
    }

    public func updateTask(id: UUID, _ request: UpdateTaskRequest) async throws(TaskError) -> TaskItem {
        // Validate before the lookup, as the API does.
        var probe = TaskItem(title: "probe")
        try probe.apply(request, now: .distantPast)

        let record = try visibleRecord(id: id)
        var task = record.item
        try task.apply(request, now: tick())
        record.update(from: task)
        try save()
        return task
    }

    public func deleteTask(id: UUID) async throws(TaskError) {
        let record = try visibleRecord(id: id)
        var task = record.item
        task.markDeleted(now: tick())
        record.update(from: task)
        try save()
    }

    public func exportTasks() async throws(TaskError) -> TaskExport {
        TaskExport(exportedAt: now(), tasks: try await listTasks())
    }

    public func importTasks(_ export: TaskExport) async throws(TaskError) -> TaskImportSummary {
        // Exports are small (one person's tasks), so load every record once.
        let records = try fetch(FetchDescriptor<TaskRecord>())
        let recordsByID = Dictionary(records.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let plan = TaskImport.plan(export.tasks) { recordsByID[$0]?.item }
        for task in plan.upserts {
            if let record = recordsByID[task.id] {
                record.update(from: task)
            } else {
                modelContext.insert(TaskRecord(task))
            }
        }
        try save()
        return plan.summary
    }

    // MARK: - Helpers

    private func visibleRecord(id: UUID) throws(TaskError) -> TaskRecord {
        var descriptor = FetchDescriptor<TaskRecord>(predicate: #Predicate { $0.id == id && $0.deletedAt == nil })
        descriptor.fetchLimit = 1
        guard let record = try fetch(descriptor).first else { throw .notFound }
        return record
    }

    private func fetch(_ descriptor: FetchDescriptor<TaskRecord>) throws(TaskError) -> [TaskRecord] {
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            throw .persistence("Fetching tasks failed: \(error)")
        }
    }

    private func save() throws(TaskError) {
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw .persistence("Saving tasks failed: \(error)")
        }
    }

    private func tick() -> Date {
        lastTimestamp = max(lastTimestamp.addingTimeInterval(0.001), now()).roundedToMilliseconds
        return lastTimestamp
    }
}

extension SwiftDataTaskRepository {
    /// A repository over a new container at `location`, with the system clock.
    public static func make(location: TaskStoreContainer.Location = .default) throws(TaskError)
        -> SwiftDataTaskRepository
    {
        SwiftDataTaskRepository(modelContainer: try TaskStoreContainer.make(location: location), now: { .now })
    }
}
