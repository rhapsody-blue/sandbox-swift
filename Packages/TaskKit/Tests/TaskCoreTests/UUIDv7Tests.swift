import Foundation
import Testing

@testable import TaskCore

@Suite struct UUIDv7Tests {
    @Test func setsVersionVariantAndTimestamp() throws {
        let now = Date(timeIntervalSince1970: 1_796_311_800.123)
        let id = UUID.v7(now: now)
        #expect(id.version == 7)
        #expect(id.uuid.8 & 0xC0 == 0x80)
        let timestamp = try #require(id.v7Timestamp)
        #expect(abs(timestamp.timeIntervalSince(now)) < 0.001)
        // The textual form starts with the timestamp in hex.
        #expect(id.uuidString.hasPrefix("01A23C86-D93B-7"))
    }

    @Test func sortsByCreationMillisecond() {
        let earlier = UUID.v7(now: Date(timeIntervalSince1970: 1_796_311_800.000))
        let later = UUID.v7(now: Date(timeIntervalSince1970: 1_796_311_800.001))
        #expect(earlier.uuidString < later.uuidString)
    }

    @Test func isUniqueWithinOneMillisecond() {
        let now = Date.now
        let ids = Set((0..<1000).map { _ in UUID.v7(now: now) })
        #expect(ids.count == 1000)
    }

    @Test func reportsNoTimestampForOtherVersions() {
        let v4 = UUID(uuidString: "6F9619FF-8B86-4D11-B42D-00C04FC964FF")!
        #expect(v4.version == 4)
        #expect(v4.v7Timestamp == nil)
    }
}
