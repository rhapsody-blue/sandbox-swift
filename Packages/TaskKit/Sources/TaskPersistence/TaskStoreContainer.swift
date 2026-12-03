import Foundation
import SwiftData
import TaskCore

/// Creates the SwiftData container. The app's composition root and the tests
/// use it; nothing else touches SwiftData.
public enum TaskStoreContainer {
    /// The configuration name; part of the default store location.
    public static let storeName = "Tasks"

    /// - Parameter location: where the store lives. `.default` is the app's
    ///   Application Support directory.
    public static func make(location: Location = .default) throws(TaskError) -> ModelContainer {
        let schema = Schema(versionedSchema: TaskSchemaV1.self)
        let configuration =
            switch location {
            case .default:
                ModelConfiguration(storeName, schema: schema)
            case .inMemory:
                ModelConfiguration(storeName, schema: schema, isStoredInMemoryOnly: true)
            case .file(let url):
                ModelConfiguration(storeName, schema: schema, url: url)
            }
        do {
            return try ModelContainer(for: schema, migrationPlan: TaskMigrationPlan.self, configurations: configuration)
        } catch {
            throw .persistence("Opening the store failed: \(error)")
        }
    }

    public enum Location: Sendable {
        case `default`
        /// Gone when the container is released (previews, UI tests, unit tests).
        case inMemory
        case file(URL)
    }
}
