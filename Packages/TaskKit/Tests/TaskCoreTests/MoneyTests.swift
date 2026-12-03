import Foundation
import Testing

@testable import TaskCore

@Suite struct MoneyTests {
    @Test func requiresAnISO4217Code() {
        #expect(Money(minorUnits: 1200, currencyCode: "JPY") != nil)
        #expect(Money(minorUnits: 1200, currencyCode: "jpy") == nil)
        #expect(Money(minorUnits: 1200, currencyCode: "YEN!") == nil)
    }

    @Test func addsOnlyTheSameCurrency() {
        let yen = Money(minorUnits: 100, currencyCode: "JPY")!
        #expect(yen.adding(yen) == Money(minorUnits: 200, currencyCode: "JPY"))
        #expect(yen.adding(Money(minorUnits: 100, currencyCode: "USD")!) == nil)
        #expect(Money(minorUnits: .max, currencyCode: "JPY")!.adding(yen) == nil)
    }

    @Test func codesAsAnIntegerAndACode() throws {
        let data = try TaskJSON.encoder().encode(Money(minorUnits: 1999, currencyCode: "USD")!)
        #expect(String(decoding: data, as: UTF8.self) == #"{"currencyCode":"USD","minorUnits":1999}"#)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Money.self, from: Data(#"{"currencyCode":"usd","minorUnits":1}"#.utf8))
        }
    }
}
