import XCTest

/// 저장: 만든 것 · 고친 것 · 지운 것이 강제 종료 후 다시 켜도 남는가 (한국어 고정).
final class QAPersistTests: QABase {

    func relaunch() {
        app.terminate()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
        sleep(2)
    }

    func test01_numbersAndSettingsSurviveKill() {
        openResult()
        enter(field(after: "한 달 매출"), "10000000")
        enter(field(after: "한 달 비용"), "6000000")
        enter(field(after: "원하는 월급"), "5000000")
        // 업종 바꾸기
        let biz = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '업종'")).firstMatch
        scrollTo(biz); biz.tap(); sleep(1)
        _ = dumpLabels("BIZ_MENU")
        let cafe = app.buttons.matching(NSPredicate(format: "label CONTAINS '카페'")).firstMatch
        XCTAssertTrue(cafe.waitForExistence(timeout: 3), "업종 목록에 카페가 있어야 함")
        cafe.tap(); sleep(1)
        // 근무시간 바꾸기
        goList()
        let owner = label("사장님 본인"); scrollTo(owner); owner.tap(); sleep(1)
        let hoursDefault = app.steppers.firstMatch.label
        app.steppers.firstMatch.buttons["Increment"].tap(); sleep(1) // 한 번에 30분씩 는다
        let hoursSet = app.steppers.firstMatch.label
        XCTAssertNotEqual(hoursSet, hoursDefault, "+ 를 누르면 근무시간이 늘어야 함")
        goList()
        let wageBefore = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '시급 '")).firstMatch.label

        relaunch()
        goList()
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '시급 '")).firstMatch.label, wageBefore, "다시 켠 뒤 시급(=매출·비용·근무시간)이 같아야 함")
        XCTAssertTrue(label("1,000만 원").exists, "매출 1,000만 원이 남아야 함")
        openResult()
        XCTAssertEqual(field(after: "한 달 비용").value as? String, "6,000,000")
        let biz2 = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '업종'")).firstMatch
        scrollTo(biz2)
        XCTAssertTrue(biz2.label.contains("카페"), "업종 설정이 남아야 함: \(biz2.label)")
        let want = field(after: "원하는 월급"); scrollTo(want)
        XCTAssertEqual(want.value as? String, "5,000,000", "원하는 월급 설정이 남아야 함")
        goList()
        let owner2 = label("사장님 본인"); scrollTo(owner2); owner2.tap(); sleep(1)
        print("=== HOURS \(hoursDefault) -> \(hoursSet) -> \(app.steppers.firstMatch.label)")
        XCTAssertEqual(app.steppers.firstMatch.label, hoursSet, "바꾼 근무시간이 남아야 함")
    }

    func test02_addedRenamedDeletedItemsSurviveKill() {
        openResult()
        enter(field(after: "한 달 비용"), "6000000")
        goList()
        let etc = label("기타"); scrollTo(etc); etc.tap(); sleep(1)
        let split = app.buttons["이 금액을 더 쪼개기"]
        if split.exists { split.tap(); sleep(1) }
        let name = app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS '이름'")).firstMatch
        scrollTo(name); name.tap(); name.typeText("QA남길항목\n"); sleep(1)
        scrollTo(name); name.tap(); name.typeText("QA지울항목\n"); sleep(1)
        _ = dumpLabels("TWO_ITEMS")
        // 하나 지우기: 항목 이름을 눌러 '이 항목 지우기'
        let del = label("QA지울항목")
        scrollTo(del)
        XCTAssertTrue(del.exists, "직접 더한 항목이 보여야 함")
        del.tap(); sleep(1)
        let delBtn = app.buttons.matching(NSPredicate(format: "label CONTAINS '이 항목 지우기'")).firstMatch
        scrollTo(delBtn)
        XCTAssertTrue(delBtn.exists, "항목 지우기 버튼이 있어야 함")
        delBtn.tap(); sleep(1)
        let confirm = app.sheets.buttons.firstMatch
        if confirm.waitForExistence(timeout: 2) { confirm.tap(); sleep(1) }
        if app.alerts.count > 0 { app.alerts.buttons.element(boundBy: app.alerts.buttons.count - 1).tap(); sleep(1) }
        _ = dumpLabels("AFTER_DELETE")
        XCTAssertFalse(label("QA지울항목").exists, "지운 항목이 화면에서 사라져야 함")

        relaunch()
        goList()
        let etc2 = label("기타"); scrollTo(etc2); etc2.tap(); sleep(1)
        let keep = label("QA남길항목"); scrollTo(keep)
        XCTAssertTrue(keep.exists, "더한 항목이 다시 켠 뒤에도 남아야 함")
        XCTAssertFalse(label("QA지울항목").exists, "지운 항목이 다시 켠 뒤 살아나면 안 됨")
    }

    func test03_resetSurvivesKill() {
        openResult()
        enter(field(after: "한 달 매출"), "10000000")
        resetAll()
        relaunch()
        goList()
        XCTAssertFalse(label("1,000만 원").exists, "모두 지운 뒤 다시 켜도 비어 있어야 함")
        XCTAssertTrue(label("시급 0원").exists)
    }
}
