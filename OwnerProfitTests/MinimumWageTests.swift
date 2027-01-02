import XCTest
@testable import OwnerProfit

final class MinimumWageTests: XCTestCase {
    private func seoul(_ text: String) -> Date {
        ISO8601DateFormatter().date(from: text + "+09:00")!
    }

    /// 해가 바뀌면 여기서 멈춘다: `BusinessStore.minimumWages` 에 올해 금액을 더한다.
    func testThisYearIsInTheTable() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        XCTAssertNotNil(BusinessStore.minimumWages[calendar.component(.year, from: .now)])
    }

    func testWageChangesAtNewYearInKorea() {
        XCTAssertEqual(BusinessStore.minimumWage(on: seoul("2026-12-31T23:59:59")), 10_320)
        XCTAssertEqual(BusinessStore.minimumWage(on: seoul("2027-01-01T00:00:00")), 10_700)
    }

    func testUnknownYearsUseTheNearestKnownWage() {
        XCTAssertEqual(BusinessStore.minimumWage(on: seoul("2020-06-01T00:00:00")), 10_320)
        XCTAssertEqual(BusinessStore.minimumWage(on: seoul("2099-06-01T00:00:00")),
                       BusinessStore.minimumWages[BusinessStore.minimumWages.keys.max()!])
    }
}
