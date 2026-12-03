/// Workflow state of a task. Stored and serialized as the raw value (a stable
/// string code), never as the label.
public enum TaskStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case todo = "TODO"
    case inProgress = "IN_PROGRESS"
    case done = "DONE"

    public var id: String { rawValue }

    /// Display label, the same as the other task sandboxes.
    public var label: String {
        switch self {
        case .todo: "To do"
        case .inProgress: "In progress"
        case .done: "Done"
        }
    }
}
