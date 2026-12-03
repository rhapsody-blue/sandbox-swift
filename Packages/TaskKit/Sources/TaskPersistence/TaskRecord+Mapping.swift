import Foundation
import TaskCore

extension TaskRecord {
    convenience init(_ task: TaskItem) {
        self.init(
            id: task.id,
            title: task.title,
            taskDescription: task.description,
            statusRawValue: task.status.rawValue,
            priority: task.priority,
            dueDate: task.dueDate?.description,
            createdAt: task.createdAt,
            updatedAt: task.updatedAt,
            deletedAt: task.deletedAt
        )
    }

    /// Copies every field except `id`.
    func update(from task: TaskItem) {
        title = task.title
        taskDescription = task.description
        statusRawValue = task.status.rawValue
        priority = task.priority
        dueDate = task.dueDate?.description
        createdAt = task.createdAt
        updatedAt = task.updatedAt
        deletedAt = task.deletedAt
    }

    var item: TaskItem {
        TaskItem(
            id: id,
            title: title,
            description: taskDescription,
            // Records are written only from TaskItem, so unknown codes do not
            // occur; fall back rather than hide the task.
            status: TaskStatus(rawValue: statusRawValue) ?? .todo,
            priority: priority,
            dueDate: dueDate.flatMap(LocalDate.init),
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt
        )
    }
}
