import XCTest

/// 버튼: 주요 화면의 누를 수 있는 것이 반응하는가 (한국어 고정).
final class QAButtonTests: QABase {

    func test01_inputUnitConvertsToMonth() {
        goList()
        label("매출").tap(); sleep(1)
        let unit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '적는 단위'")).firstMatch
        unit.tap(); sleep(1)
        _ = dumpLabels("UNIT_MENU")
        let day = app.buttons.matching(NSPredicate(format: "label CONTAINS '하루'")).firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 3), "적는 단위에 하루가 있어야 함")
        day.tap(); sleep(1)
        enter(app.textFields.firstMatch, "300000")
        sleep(1)
        let ls = dumpLabels("UNIT_AFTER"); shot("unit")
        XCTAssertTrue(ls.contains { $0.contains("900만") || $0.contains("913만") || $0.contains("912만") || $0.contains("780만") || $0.contains("910만") }, "하루 30만을 한 달로 바꿔 보여야 함")
    }

    func test02_nextEmptyItemNavigates() {
        goList()
        label("매출").tap(); sleep(1)
        let next = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '다음 빈 항목'")).firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 3))
        let target = next.label.components(separatedBy: ", ").last ?? ""
        next.tap(); sleep(1)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label == %@", target)).firstMatch.exists, "다음 빈 항목 \(target) 화면으로 가야 함")
        XCTAssertTrue(app.navigationBars.buttons.firstMatch.exists, "돌아갈 길이 있어야 함")
    }

    func test03_putMinimumWageAsOwnerPay() {
        goList()
        let owner = label("사장님 본인"); scrollTo(owner); owner.tap(); sleep(1)
        let put = app.buttons["이 금액을 내 인건비로 넣기"]
        XCTAssertTrue(put.waitForExistence(timeout: 3))
        // 화면이 말한 그 금액이 들어가야 한다 (금액이 올해 최저임금인지는 QACoreTests/test10)
        let offered = app.cells.containing(NSPredicate(format: "label == '최저임금으로 친 내 인건비'")).firstMatch
            .staticTexts.matching(NSPredicate(format: "label ENDSWITH '만 원'")).firstMatch.label
        put.tap(); sleep(1)
        goList()
        let row = app.cells.containing(NSPredicate(format: "label == '사장님 본인'")).firstMatch
        scrollTo(row)
        let ls = row.staticTexts.allElementsBoundByIndex.map { $0.label }
        XCTAssertTrue(ls.contains(offered), "사장님 본인이 \(offered) 이 돼야 함: \(ls)")
    }

    func test04_shortcutsButtonOpensAndReturns() {
        openResult()
        let sc = app.buttons["내 장사 점검 단축어"]
        scrollTo(sc)
        XCTAssertTrue(sc.exists)
        let before = app.debugDescription.components(separatedBy: "label: ").count
        sc.tap()
        // 단축어 화면이 앱 안에 뜨거나 단축어 앱으로 넘어가야 '열렸다'고 본다. 아무 변화가 없으면 실패.
        let shortcuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        let outside = shortcuts.wait(for: .runningForeground, timeout: 10)
        let s = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); s.name = "shortcuts"; s.lifetime = .keepAlways; add(s)
        print("=== SHORTCUTS_STATE app=\(app.state.rawValue) shortcuts=\(shortcuts.state.rawValue)\n" + (outside ? shortcuts.debugDescription : app.debugDescription) + "\n=== END SHORTCUTS_STATE")
        if outside {
            app.activate()
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "앱으로 돌아올 수 있어야 함")
            return
        }
        XCTAssertNotEqual(app.debugDescription.components(separatedBy: "label: ").count, before, "단축어 단추를 눌렀는데 아무 화면도 열리지 않음")
        XCTAssertTrue(app.navigationBars.buttons.firstMatch.exists || app.buttons.matching(NSPredicate(format: "label == '닫기' OR label == '완료'")).firstMatch.exists, "돌아갈 길이 있어야 함")
    }

    func test05_renameItem() {
        goList()
        let r = label("자리"); scrollTo(r); r.tap(); sleep(1)
        let nameField = app.cells.containing(NSPredicate(format: "label == '이름'")).textFields.firstMatch
        scrollTo(nameField)
        XCTAssertTrue(nameField.exists, "항목 고치기 › 이름 칸")
        clear(nameField)
        nameField.typeText("월세QA\n"); sleep(1)
        _ = dumpLabels("RENAME_DETAIL"); shot("rename_detail")
        goList()
        _ = dumpLabels("RENAME_LIST")
        let renamed = label("월세QA"); scrollTo(renamed)
        XCTAssertTrue(renamed.exists, "바꾼 이름이 목록에 보여야 함")
    }

    func test06_resetAsksConfirmation() {
        goList()
        app.buttons["더 보기"].tap()
        app.buttons["arrow.counterclockwise"].tap()
        XCTAssertTrue(app.sheets.firstMatch.waitForExistence(timeout: 3), "모두 지우기 전에 확인을 물어야 함")
        // 바깥을 눌러 닫히는가
        app.otherElements["PopoverDismissRegion"].firstMatch.tap(); sleep(1)
        XCTAssertFalse(app.sheets.firstMatch.exists)
    }
}
