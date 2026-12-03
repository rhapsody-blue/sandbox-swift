import SwiftData

/// Every schema version, oldest first, and how to get from one to the next.
/// Each released version has a fixture store in the tests.
public enum TaskMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [TaskSchemaV1.self]
    }

    public static var stages: [MigrationStage] {
        []
    }
}
