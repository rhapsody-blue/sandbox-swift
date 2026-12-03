import Foundation
import SwiftData
import TaskCore

/// Version 1 of the on-device schema. Never change a released version: add
/// `TaskSchemaV2` (copying the models), a stage in `TaskMigrationPlan`, a
/// fixture store, and move the `TaskRecord` typealias.
public enum TaskSchemaV1: VersionedSchema {
    public static let versionIdentifier = Schema.Version(1, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [TaskRecord.self]
    }

    /// The stored form of `TaskItem`. Only `TaskPersistence` sees it.
    ///
    /// - Every property has a default (simpler lightweight migrations, and
    ///   CloudKit sync stays possible).
    /// - No `#Unique` on `id` for the same reason; the repository looks a task
    ///   up before inserting, and `id`s are UUID v7.
    /// - `status` and `dueDate` are stored as their string codes, which
    ///   predicates and sorting handle reliably.
    @Model
    public final class TaskRecord {
        #Index<TaskRecord>([\.id], [\.createdAt])

        public var id = UUID()
        public var title = ""
        /// `description` would shadow `CustomStringConvertible`.
        public var taskDescription: String?
        public var statusRawValue = TaskStatus.todo.rawValue
        public var priority = "MEDIUM"
        /// `YYYY-MM-DD`.
        public var dueDate: String?
        public var createdAt = Date.distantPast
        public var updatedAt = Date.distantPast
        public var deletedAt: Date?

        public init(
            id: UUID,
            title: String,
            taskDescription: String?,
            statusRawValue: String,
            priority: String,
            dueDate: String?,
            createdAt: Date,
            updatedAt: Date,
            deletedAt: Date?
        ) {
            self.id = id
            self.title = title
            self.taskDescription = taskDescription
            self.statusRawValue = statusRawValue
            self.priority = priority
            self.dueDate = dueDate
            self.createdAt = createdAt
            self.updatedAt = updatedAt
            self.deletedAt = deletedAt
        }
    }
}

/// The current version of the record. Code outside the schema files uses this.
public typealias TaskRecord = TaskSchemaV1.TaskRecord
