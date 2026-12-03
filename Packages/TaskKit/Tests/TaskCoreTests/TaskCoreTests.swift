import Testing

@testable import TaskCore

@Test func schemaVersionStartsAtOne() {
    #expect(TaskCore.schemaVersion == 1)
}
