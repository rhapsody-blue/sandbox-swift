import Foundation

/// Counts shown after an import.
public struct TaskImportSummary: Equatable, Sendable {
    /// Tasks that did not exist yet.
    public var added = 0
    /// Existing tasks replaced by a newer version from the file.
    public var updated = 0
    /// Tasks whose stored version is the same or newer, or that are deleted in the file.
    public var skipped = 0
    /// Tasks that break the validation rules.
    public var invalid = 0

    public init(added: Int = 0, updated: Int = 0, skipped: Int = 0, invalid: Int = 0) {
        self.added = added
        self.updated = updated
        self.skipped = skipped
        self.invalid = invalid
    }
}

/// The import rules, shared by every repository:
///
/// - Tasks that break the validation rules are counted as invalid; the title is trimmed.
/// - Tasks marked deleted in the file are skipped (exports never contain them).
/// - Tasks are matched by `id`. A missing one is added; an existing one (even
///   a deleted one) is replaced only when the file's `updatedAt` is newer.
///   A soft-deleted task replaced this way is restored, because the file's
///   version is newer than the deletion.
/// - Within one file, a later entry with the same `id` is compared against the
///   earlier one. Every entry is counted once in the summary.
public enum TaskImport {
    public struct Plan: Equatable, Sendable {
        /// The tasks to insert or overwrite, in file order (one per `id`).
        public var upserts: [TaskItem]
        public var summary: TaskImportSummary
    }

    /// - Parameter existing: looks up a stored task by `id`, deleted ones included.
    public static func plan(_ incoming: [TaskItem], existing: (UUID) -> TaskItem?) -> Plan {
        var summary = TaskImportSummary()
        var pending: [UUID: TaskItem] = [:]
        var order: [UUID] = []

        for var task in incoming {
            guard TaskValidator.issues(title: task.title, description: task.description).isEmpty else {
                summary.invalid += 1
                continue
            }
            guard !task.isDeleted else {
                summary.skipped += 1
                continue
            }
            task.title = TaskValidator.normalizedTitle(task.title)

            if let current = pending[task.id] ?? existing(task.id) {
                guard task.updatedAt > current.updatedAt else {
                    summary.skipped += 1
                    continue
                }
                summary.updated += 1
            } else {
                summary.added += 1
            }
            if pending[task.id] == nil { order.append(task.id) }
            pending[task.id] = task
        }
        return Plan(upserts: order.compactMap { pending[$0] }, summary: summary)
    }
}
