import Foundation
import Testing

@testable import TaskCore

@Suite struct TaskImportTests {
    let t0 = Date(timeIntervalSince1970: 1_796_311_800)

    func task(_ id: Int, _ title: String = "Task", updatedAt offset: TimeInterval = 0, deleted: Bool = false)
        -> TaskItem
    {
        TaskItem(
            id: UUID(uuidString: String(format: "00000000-0000-7000-8000-%012d", id))!,
            title: title,
            createdAt: t0,
            updatedAt: t0.addingTimeInterval(offset),
            deletedAt: deleted ? t0.addingTimeInterval(offset) : nil)
    }

    @Test func addsNewTasksAndTrimsTitles() {
        let plan = TaskImport.plan([task(1, "  A  ")]) { _ in nil }
        #expect(plan.summary == TaskImportSummary(added: 1))
        #expect(plan.upserts.map(\.title) == ["A"])
    }

    @Test func replacesOnlyOlderStoredTasks() {
        let stored = [task(1, "old", updatedAt: 0), task(2, "newer", updatedAt: 10), task(3, "same", updatedAt: 5)]
        let incoming = [task(1, "new", updatedAt: 5), task(2, "stale", updatedAt: 5), task(3, "equal", updatedAt: 5)]
        let plan = TaskImport.plan(incoming) { id in stored.first { $0.id == id } }
        #expect(plan.summary == TaskImportSummary(updated: 1, skipped: 2))
        #expect(plan.upserts.map(\.title) == ["new"])
    }

    @Test func restoresALocallyDeletedTaskOnlyWithANewerVersion() {
        let stored = [task(1, updatedAt: 10, deleted: true), task(2, updatedAt: 10, deleted: true)]
        let incoming = [task(1, "restored", updatedAt: 20), task(2, "older", updatedAt: 5)]
        let plan = TaskImport.plan(incoming) { id in stored.first { $0.id == id } }
        #expect(plan.summary == TaskImportSummary(updated: 1, skipped: 1))
        #expect(plan.upserts.map(\.title) == ["restored"])
        #expect(plan.upserts.first?.isDeleted == false)
    }

    @Test func skipsDeletedAndCountsInvalidTasks() {
        let incoming = [task(1, deleted: true), task(2, "   "), task(3, String(repeating: "a", count: 201))]
        let plan = TaskImport.plan(incoming) { _ in nil }
        #expect(plan.summary == TaskImportSummary(skipped: 1, invalid: 2))
        #expect(plan.upserts.isEmpty)
    }

    @Test func keepsTheNewestOfDuplicateEntries() {
        let incoming = [
            task(1, "first", updatedAt: 1), task(1, "second", updatedAt: 2), task(1, "older", updatedAt: 0),
        ]
        let plan = TaskImport.plan(incoming) { _ in nil }
        #expect(plan.summary == TaskImportSummary(added: 1, updated: 1, skipped: 1))
        #expect(plan.upserts.map(\.title) == ["second"])
    }
}
