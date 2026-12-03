import TaskCore
import Testing

@testable import TaskFeatures

@Test func appInfoDefaultsToCurrentSchemaVersion() {
    #expect(AppInfo().schemaVersion == TaskCore.schemaVersion)
}
