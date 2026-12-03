import Foundation

extension UUID {
    /// A version 7 UUID (RFC 9562): a 48-bit Unix timestamp in milliseconds
    /// followed by random bits, so IDs sort by creation time. IDs created in
    /// the same millisecond are not ordered among themselves.
    public static func v7(now: Date = .now) -> UUID {
        var generator = SystemRandomNumberGenerator()
        return v7(now: now, using: &generator)
    }

    /// `v7(now:)` with a given random number generator (for tests).
    public static func v7(now: Date, using generator: inout some RandomNumberGenerator) -> UUID {
        let milliseconds = UInt64(max(0, (now.timeIntervalSince1970 * 1000).rounded(.down)))
        var bytes = (0..<16).map { _ in UInt8.random(in: .min ... .max, using: &generator) }
        for index in 0..<6 {
            bytes[index] = UInt8(truncatingIfNeeded: milliseconds >> (8 * (5 - index)))
        }
        bytes[6] = 0x70 | (bytes[6] & 0x0F)  // version 7
        bytes[8] = 0x80 | (bytes[8] & 0x3F)  // RFC 9562 variant
        return UUID(
            uuid: (
                bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
            ))
    }

    /// The version field (the high nibble of byte 6).
    public var version: Int {
        Int(uuid.6 >> 4)
    }

    /// The embedded creation time of a version 7 UUID, `nil` for other versions.
    public var v7Timestamp: Date? {
        guard version == 7 else { return nil }
        let bytes = [uuid.0, uuid.1, uuid.2, uuid.3, uuid.4, uuid.5]
        let milliseconds = bytes.reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        return Date(timeIntervalSince1970: Double(milliseconds) / 1000)
    }
}
