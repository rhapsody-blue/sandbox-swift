import Foundation
import Testing

@testable import TaskCore

@Suite struct LocalDateTests {
    @Test func parsesAndFormatsYYYYMMDD() throws {
        let date = try #require(LocalDate("2026-02-05"))
        #expect((date.year, date.month, date.day) == (2026, 2, 5))
        #expect(date.description == "2026-02-05")
        #expect(LocalDate(year: 7, month: 1, day: 1)?.description == "0007-01-01")
    }

    @Test(arguments: [
        "2026-2-05", "2026-02-30", "2025-02-29", "2026-13-01", "26-01-01", "2026/01/01", "", "２０２６-01-01",
    ])
    func rejectsMalformedOrNonexistentDates(_ text: String) {
        #expect(LocalDate(text) == nil)
    }

    @Test func acceptsLeapDays() {
        #expect(LocalDate("2024-02-29") != nil)
        #expect(LocalDate("2000-02-29") != nil)
        #expect(LocalDate("1900-02-29") == nil)
    }

    @Test func takesTheDateInTheGivenTimeZone() throws {
        // 2026-12-03T15:30:00Z is still Dec 3 in UTC but already Dec 4 in Tokyo.
        let instant = Date(timeIntervalSince1970: 1_796_311_800)
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        #expect(LocalDate(instant, in: .gmt).description == "2026-12-03")
        #expect(LocalDate(instant, in: tokyo).description == "2026-12-04")
        #expect(LocalDate(LocalDate("2026-12-04")!.startOfDay(in: tokyo), in: tokyo).description == "2026-12-04")
    }

    @Test func comparesChronologically() {
        #expect(LocalDate("2026-01-31")! < LocalDate("2026-02-01")!)
        #expect(LocalDate("2025-12-31")! < LocalDate("2026-01-01")!)
    }

    @Test func codesAsAJSONString() throws {
        let data = try JSONEncoder().encode([LocalDate("2026-12-10")!])
        #expect(String(decoding: data, as: UTF8.self) == #"["2026-12-10"]"#)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode([LocalDate].self, from: Data(#"["2026-12-10T00:00:00Z"]"#.utf8))
        }
    }
}
