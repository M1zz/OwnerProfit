import LeeoKit
import XCTest
@testable import OwnerProfit

final class SpecTests: XCTestCase {
    func testSpecIsReleasable() {
        let errors = LeeoPreflight.audit(OwnerProfitSpec.self).filter { $0.severity == .error }
        XCTAssertTrue(errors.isEmpty, "\(errors)")
    }
}
