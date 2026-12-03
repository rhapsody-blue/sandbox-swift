import Foundation
import Testing

@testable import TaskCore

@Suite struct TaskCodingTests {
    let task = TaskItem(
        id: UUID(uuidString: "019ae45a-e1fb-7336-9476-a23ca9fdd071")!,
        title: "Try the export",
        status: .inProgress,
        dueDate: LocalDate("2026-12-10"),
        createdAt: Date(timeIntervalSince1970: 1_796_311_800.123).roundedToMilliseconds,
        updatedAt: Date(timeIntervalSince1970: 1_796_311_800.5)
    )

    @Test func encodesNeutralFormats() throws {
        let json = try encoded(task)
        #expect(
            json == #"{"createdAt":"2026-12-03T15:30:00.123Z","dueDate":"2026-12-10","#
                + #""id":"019AE45A-E1FB-7336-9476-A23CA9FDD071","priority":"MEDIUM","status":"IN_PROGRESS","#
                + #""title":"Try the export","updatedAt":"2026-12-03T15:30:00.500Z"}"#)
    }

    @Test func roundTripsThroughJSON() throws {
        var deleted = task
        deleted.description = "Notes"
        deleted.deletedAt = Date(timeIntervalSince1970: 1_796_311_900.007).roundedToMilliseconds
        let decoded = try TaskJSON.decoder().decode(TaskItem.self, from: TaskJSON.encoder().encode(deleted))
        #expect(decoded == deleted)
    }

    @Test func roundsToTheNearestMillisecond() {
        #expect(TaskJSON.formatDate(Date(timeIntervalSince1970: 1_796_311_800.123)) == "2026-12-03T15:30:00.123Z")
        #expect(TaskJSON.formatDate(Date(timeIntervalSince1970: 1_796_311_800.9996)) == "2026-12-03T15:30:01.000Z")
        for milliseconds in stride(from: 1_796_311_800_000, to: 1_796_311_801_000, by: 1) {
            let date = Date(timeIntervalSince1970: Double(milliseconds) / 1000)
            #expect(TaskJSON.parseDate(TaskJSON.formatDate(date)) == date)
        }
    }

    @Test func parsesDatesWithAndWithoutFractionalSeconds() {
        #expect(TaskJSON.parseDate("2026-12-02T12:00:00.5Z") != nil)
        #expect(TaskJSON.parseDate("2026-12-02T12:00:00Z") != nil)
        #expect(TaskJSON.parseDate("yesterday") == nil)
    }

    @Test func rejectsUnknownStatuses() throws {
        let json = try encoded(task).replacingOccurrences(of: "IN_PROGRESS", with: "ARCHIVED")
        #expect(throws: DecodingError.self) {
            try TaskJSON.decoder().decode(TaskItem.self, from: Data(json.utf8))
        }
    }

    @Test func createRequestOmitsAMissingDescription() throws {
        #expect(try encoded(CreateTaskRequest(title: "A")) == #"{"title":"A"}"#)
        #expect(try encoded(CreateTaskRequest(title: "A", description: "d")) == #"{"description":"d","title":"A"}"#)
    }

    @Test func updateRequestSendsOnlySetFieldsAndNullToClear() throws {
        #expect(try encoded(UpdateTaskRequest()) == "{}")
        #expect(try encoded(UpdateTaskRequest(description: .set(nil))) == #"{"description":null}"#)
        #expect(
            try encoded(UpdateTaskRequest(title: .set("B"), status: .set(.done))) == #"{"status":"DONE","title":"B"}"#)
    }

    @Test func statusLabelsMatchTheOtherSandboxes() {
        #expect(TaskStatus.allCases.map(\.label) == ["To do", "In progress", "Done"])
        #expect(TaskStatus.allCases.map(\.rawValue) == ["TODO", "IN_PROGRESS", "DONE"])
    }

    private func encoded(_ value: some Encodable) throws -> String {
        String(decoding: try TaskJSON.encoder().encode(value), as: UTF8.self)
    }
}
