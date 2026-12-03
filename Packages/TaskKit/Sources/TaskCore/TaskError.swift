/// A field-level validation problem. The client-side validator, the stores,
/// and a future API's 400 `issues` all use this shape, so the form shows them
/// in the same place.
public struct ValidationIssue: Codable, Equatable, Hashable, Sendable {
    /// The field name (`title`, `description`).
    public var path: String
    public var message: String

    public init(path: String, message: String) {
        self.path = path
        self.message = message
    }
}

/// Why an export file could not be imported.
public enum ImportFailure: Equatable, Sendable {
    /// Not JSON, or not the export format.
    case unreadable
    /// Written by a newer version of the app.
    case unsupportedSchemaVersion(Int)
}

/// Errors of `TaskRepository`. A future HTTP repository adds cases such as
/// `transport` and `unauthorized`.
public enum TaskError: Error, Equatable, Sendable {
    /// Per-field validation issues.
    case validation([ValidationIssue])
    /// The task does not exist or was deleted.
    case notFound
    /// The store failed. The detail is for logs only, never shown verbatim.
    case persistence(String)
    /// An export file could not be imported.
    case importFailed(ImportFailure)

    /// Whether retrying the same operation can succeed.
    public var isRetryable: Bool {
        switch self {
        case .persistence: true
        case .validation, .notFound, .importFailed: false
        }
    }

    /// A short message for the UI.
    public var userMessage: String {
        switch self {
        case .validation: "Please fix the errors below."
        case .notFound: "Task not found."
        case .persistence: "Could not save your changes. Please try again."
        case .importFailed(.unreadable): "This file is not a Task Manager export."
        case .importFailed(.unsupportedSchemaVersion):
            "This file was exported by a newer version of the app. Update the app and try again."
        }
    }
}
