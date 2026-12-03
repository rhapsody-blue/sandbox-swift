import Foundation

/// A task. The domain type used everywhere outside the persistence layer
/// (views, view models, export files, and later the API). Named `TaskItem`
/// to avoid clashing with Swift concurrency's `Task`.
public struct TaskItem: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// UUID v7, created on the device (by the server once there is one).
    public var id: UUID
    /// Trimmed, 1–200 characters.
    public var title: String
    /// At most 2000 characters, not trimmed.
    public var description: String?
    public var status: TaskStatus
    /// `MEDIUM` unless set otherwise; not editable in the UI.
    public var priority: String
    /// A date without a time; not editable in the UI.
    public var dueDate: LocalDate?
    public var createdAt: Date
    /// Set on create, update, and delete. Comes from the device clock, so it
    /// must not be the only input of a future sync's conflict resolution.
    public var updatedAt: Date
    /// Soft deletion: deleted tasks are kept (so a future sync can propagate
    /// the deletion) but hidden everywhere.
    public var deletedAt: Date?

    public init(
        id: UUID = .v7(),
        title: String,
        description: String? = nil,
        status: TaskStatus = .todo,
        priority: String = TaskItem.defaultPriority,
        dueDate: LocalDate? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        deletedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.status = status
        self.priority = priority
        self.dueDate = dueDate
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }

    public static let defaultPriority = "MEDIUM"

    public var isDeleted: Bool { deletedAt != nil }
}

// MARK: - Mutations

// The rules every repository applies, so the in-memory and SwiftData stores
// (and a future server) behave the same. Timestamps are rounded to whole
// milliseconds, so they equal what an export file round trip gives back.
extension TaskItem {
    /// A new task from a create request: validated, title trimmed, status `TODO`.
    public static func make(from request: CreateTaskRequest, id: UUID? = nil, now: Date) throws(TaskError)
        -> TaskItem
    {
        let issues = TaskValidator.issues(title: request.title, description: request.description)
        guard issues.isEmpty else { throw .validation(issues) }
        let now = now.roundedToMilliseconds
        return TaskItem(
            id: id ?? .v7(now: now),
            title: TaskValidator.normalizedTitle(request.title),
            description: request.description,
            createdAt: now,
            updatedAt: now
        )
    }

    /// Applies a partial update: validated first, then only the set fields change.
    public mutating func apply(_ request: UpdateTaskRequest, now: Date) throws(TaskError) {
        var titleToCheck: String?
        if case .set(let title) = request.title { titleToCheck = title }
        var descriptionToCheck: String?
        if case .set(let description) = request.description { descriptionToCheck = description }
        let issues = TaskValidator.issues(title: titleToCheck, description: descriptionToCheck, titleRequired: false)
        guard issues.isEmpty else { throw .validation(issues) }

        if case .set(let title) = request.title {
            self.title = TaskValidator.normalizedTitle(title)
        }
        if case .set(let description) = request.description {
            self.description = description
        }
        if case .set(let status) = request.status {
            self.status = status
        }
        updatedAt = now.roundedToMilliseconds
    }

    /// Soft-deletes the task.
    public mutating func markDeleted(now: Date) {
        deletedAt = now.roundedToMilliseconds
        updatedAt = now.roundedToMilliseconds
    }
}
