import UIKit
import XCTest

/// 금액 칸: 적은 뒤 키패드를 닫을 수 있고, 큰 금액도 잘리지 않는다.
/// 시작할 때 자료를 비우므로 시뮬레이터에서 돌린다.
class AmountFieldTests: QABase {
    fileprivate func typeSales(_ amount: String) -> XCUIElement {
        openResult()
        let field = app.textFields.firstMatch
        enter(field, amount)
        return field
    }

    fileprivate func closeKeypad(_ title: String) {
        let done = app.buttons[title]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "키패드에 닫는 단추가 없다")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == %@", title)).count, 1, "닫는 단추가 겹쳐 나온다")
        done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "키패드가 닫히지 않는다")
    }

    /// 화면에 보이는 칸이 숫자 전체보다 넓어야 잘리지 않는다.
    fileprivate func assertFits(_ field: XCUIElement, _ shown: String) {
        XCTAssertEqual(field.value as? String, shown)
        let size = UIFont.preferredFont(forTextStyle: .body).pointSize
        let font = UIFont.monospacedDigitSystemFont(ofSize: size, weight: .regular)
        let needed = (shown as NSString).size(withAttributes: [.font: font]).width
        XCTAssertGreaterThanOrEqual(field.frame.width, needed, "\(shown) 이 잘린다")
    }

    func testKeypadClosesAndAmountFits() {
        let field = typeSales("1000000000")
        closeKeypad("완료")
        assertFits(field, "1,000,000,000")
    }
}

final class AmountFieldEnglishTests: AmountFieldTests {
    override func setUp() {
        lang = "en"
        locale = "en_US"
        super.setUp()
    }

    override func testKeypadClosesAndAmountFits() {
        _ = typeSales("1000000000")
        closeKeypad("Done")
        goList()
        app.cells.element(boundBy: 1).tap()   // 매출 상세
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        assertFits(field, "1,000,000,000")
        shot("en-sales-amount")
    }
}
