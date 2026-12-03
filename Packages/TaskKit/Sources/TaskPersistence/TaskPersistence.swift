import SwiftData
import TaskCore

/// Namespace for the SwiftData store. The schema arrives in Phase 2.
public enum TaskPersistence {
    /// An empty in-memory container, used until the schema exists.
    public static func makeInMemoryContainer() throws -> ModelContainer {
        try ModelContainer(for: Schema([]), configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }
}
