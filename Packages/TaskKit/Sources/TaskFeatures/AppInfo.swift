import Foundation
import Observation
import TaskCore

/// Placeholder view model for Phase 0: proves that @Observable view models in
/// this target build for every platform we care about. Replaced by the task
/// view models in Phase 3.
@Observable
public final class AppInfo {
    public var schemaVersion: Int

    public init(schemaVersion: Int = TaskExport.currentSchemaVersion) {
        self.schemaVersion = schemaVersion
    }
}
