import Foundation
import Testing

@testable import TaskCore

@Suite struct TaskExportTests {
    let export = TaskExport(
        exportedAt: Date(timeIntervalSince1970: 1_796_311_800),
        tasks: [
            TaskItem(
                title: "A", description: "d", dueDate: LocalDate("2026-12-10"),
                createdAt: Date(timeIntervalSince1970: 1_796_311_000.25),
                updatedAt: Date(timeIntervalSince1970: 1_796_311_100.5))
        ])

    @Test func roundTrips() throws {
        #expect(try TaskExport.decode(export.encoded()) == export)
    }

    @Test func writesTheSchemaVersionAndIndentedSortedJSON() throws {
        let text = String(decoding: try export.encoded(), as: UTF8.self)
        #expect(text.hasPrefix("{\n  \"exportedAt\" : \"2026-12-03T15:30:00.000Z\",\n  \"schemaVersion\" : 1,"))
    }

    @Test func rejectsFilesFromANewerApp() {
        let json = #"{"schemaVersion":2,"exportedAt":"2026-12-03T15:30:00.000Z","items":[]}"#
        #expect(throws: TaskError.importFailed(.unsupportedSchemaVersion(2))) {
            try TaskExport.decode(Data(json.utf8))
        }
    }

    @Test(arguments: [
        "not json",
        #"{"tasks":[]}"#,
        #"{"schemaVersion":0,"exportedAt":"2026-12-03T15:30:00.000Z","tasks":[]}"#,
        #"{"schemaVersion":1,"exportedAt":"2026-12-03T15:30:00.000Z","tasks":[{"id":"x"}]}"#,
    ])
    func rejectsOtherFiles(_ json: String) {
        #expect(throws: TaskError.importFailed(.unreadable)) {
            try TaskExport.decode(Data(json.utf8))
        }
    }
}
