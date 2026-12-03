import Foundation
import TaskCore

/// Example tasks for previews and screenshots (the sample tasks of the Rails
/// sandboxes). Nonisolated: plain values, usable from any context.
nonisolated public enum SampleTasks {
    public static func make(now: Date = .now) -> [TaskItem] {
        let samples: [(String, String?, TaskStatus)] = [
            ("Prepare project proposal", "Outline the goals, budget, and timeline.", .inProgress),
            ("Review pull request", "Check the new sign-in flow.", .todo),
            ("Book flights", nil, .done),
        ]
        return samples.enumerated().map { index, sample in
            let created = now.addingTimeInterval(Double(-3600 * (index + 1))).roundedToMilliseconds
            return TaskItem(
                id: .v7(now: created), title: sample.0, description: sample.1, status: sample.2,
                createdAt: created, updatedAt: created)
        }
    }
}
