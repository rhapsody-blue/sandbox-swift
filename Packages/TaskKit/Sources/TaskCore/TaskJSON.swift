import Foundation

/// JSON coding for export files (and a future API). Instants are UTC ISO 8601
/// with milliseconds (`2026-12-03T12:00:00.123Z`); decoding also accepts them
/// without fractional seconds. Both directions round to whole milliseconds,
/// so a timestamp survives a round trip unchanged.
public enum TaskJSON {
    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            if let date = parseDate(text) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid ISO 8601 date")
        }
        return decoder
    }

    /// - Parameter pretty: indented output, for files people may open.
    public static func encoder(pretty: Bool = false) -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = pretty ? [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes] : [.sortedKeys]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(formatDate(date))
        }
        return encoder
    }

    public static func parseDate(_ text: String) -> Date? {
        let date = (try? Date(text, strategy: millisecondsStyle)) ?? (try? Date(text, strategy: .iso8601))
        return date?.roundedToMilliseconds
    }

    public static func formatDate(_ date: Date) -> String {
        // The format style truncates, and a millisecond such as .123 is stored
        // as .12299…; nudge into the middle of the millisecond first.
        let milliseconds = (date.timeIntervalSince1970 * 1000).rounded()
        return Date(timeIntervalSince1970: (milliseconds + 0.25) / 1000).formatted(millisecondsStyle)
    }

    private static let millisecondsStyle = Date.ISO8601FormatStyle(timeZone: .gmt)
        .year().month().day()
        .time(includingFractionalSeconds: true)
        .timeZone(separator: .omitted)
}

extension Date {
    /// This instant rounded to the nearest millisecond, the precision of
    /// stored and serialized timestamps.
    public var roundedToMilliseconds: Date {
        Date(timeIntervalSince1970: (timeIntervalSince1970 * 1000).rounded() / 1000)
    }
}
