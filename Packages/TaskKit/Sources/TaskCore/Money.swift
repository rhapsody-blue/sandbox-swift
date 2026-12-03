/// An amount of money: an integer in the currency's minor unit (cents for USD,
/// yen for JPY) plus its ISO 4217 code. Never a floating-point number.
///
/// Not used by tasks; part of the template for apps that handle money. Prices
/// of in-app purchases are not stored: show the store's formatted price.
public struct Money: Codable, Hashable, Sendable {
    public let minorUnits: Int64
    /// ISO 4217 alphabetic code, such as `JPY` or `USD`.
    public let currencyCode: String

    /// Returns `nil` unless `currencyCode` is three uppercase ASCII letters.
    public init?(minorUnits: Int64, currencyCode: String) {
        guard Money.isValidCurrencyCode(currencyCode) else { return nil }
        self.minorUnits = minorUnits
        self.currencyCode = currencyCode
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let minorUnits = try container.decode(Int64.self, forKey: .minorUnits)
        let currencyCode = try container.decode(String.self, forKey: .currencyCode)
        guard let money = Money(minorUnits: minorUnits, currencyCode: currencyCode) else {
            throw DecodingError.dataCorruptedError(
                forKey: .currencyCode, in: container, debugDescription: "Expected an ISO 4217 code")
        }
        self = money
    }

    /// The sum, or `nil` when the currencies differ or the result overflows.
    public func adding(_ other: Money) -> Money? {
        guard currencyCode == other.currencyCode else { return nil }
        let (sum, overflow) = minorUnits.addingReportingOverflow(other.minorUnits)
        return overflow ? nil : Money(minorUnits: sum, currencyCode: currencyCode)
    }

    private enum CodingKeys: String, CodingKey { case minorUnits, currencyCode }

    private static func isValidCurrencyCode(_ code: String) -> Bool {
        code.utf8.count == 3 && code.utf8.allSatisfy { (UInt8(ascii: "A")...UInt8(ascii: "Z")).contains($0) }
    }
}
