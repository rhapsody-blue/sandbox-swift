import Testing

@testable import TaskPersistence

@Test func inMemoryContainerOpens() throws {
    _ = try TaskPersistence.makeInMemoryContainer()
}
