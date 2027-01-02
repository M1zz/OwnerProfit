import XCTest

/// 핵심 기능: 스토어 설명이 약속한 일을 처음부터 결과까지 따라간다 (한국어 고정).
final class QACoreTests: QABase {

    func fillTotals(_ sales: String = "10000000", _ cost: String = "6000000") {
        openResult()
        XCTAssertTrue(app.navigationBars["점검 결과"].waitForExistence(timeout: 5))
        enter(field(after: "한 달 매출"), sales)
        enter(field(after: "한 달 비용"), cost)
        dismissKeyboard()
    }

    /// 전체 금액만 감으로 적어도 사장님 월급 · 시급이 나온다 (1000만 - 600만 = 400만, 260시간 → 15,385원)
    func test01_totalsGiveOwnerPayAndHourly() {
        fillTotals()
        let v = field(after: "한 달 비용")
        XCTAssertEqual(v.value as? String, "6,000,000", "적은 비용이 그대로 들어가야 함")
        scrollTop()
        XCTAssertTrue(label("400만 원").waitForExistence(timeout: 3), "월급 400만 원이 보여야 함")
        let wage = label("15,385원"); scrollTo(wage)
        XCTAssertTrue(wage.exists, "시급 15,385원")
        let minimum = app.cells.containing(NSPredicate(format: "label == '최저임금'")).firstMatch
        XCTAssertTrue(minimum.exists && minimum.staticTexts.count >= 2, "최저임금이 나란히 보여야 함 (값이 올해 것인지는 test10)")
        goList()
        XCTAssertTrue(label("시급 15,385원").exists, "목록 위 요약에도 시급")
    }

    /// 쪼갠 만큼 아는 금액이 되고 나머지는 모르는 금액으로 남는다
    func test02_unknownCostShrinksWhenSplit() {
        fillTotals()
        goList()
        XCTAssertTrue(label("모름 600만 원").exists)
        label("재료").tap(); sleep(1)
        enter(app.textFields.firstMatch, "2000000")
        dismissKeyboard()
        goList()
        XCTAssertTrue(label("모름 400만 원").waitForExistence(timeout: 3), "재료 200만을 적으면 모르는 비용이 400만으로 줄어야 함")
    }

    /// 몰라도 업종 평균으로 채우면 물음표와 범위가 보인다
    func test03_industryAverageFill() {
        fillTotals()
        goList()
        label("재료").tap(); sleep(1)
        let avg = app.buttons["모르겠어요, 업종 평균으로"]
        XCTAssertTrue(avg.waitForExistence(timeout: 3))
        avg.tap(); sleep(1)
        _ = dumpLabels("AVG_DETAIL"); shot("avg_detail")
        goList()
        let ls = dumpLabels("AVG_LIST"); shot("avg_list")
        // 재료 줄 금액이 0원이 아니게 된다
        let row = app.cells.containing(NSPredicate(format: "label == '재료'")).firstMatch
        let rowLabels = row.staticTexts.allElementsBoundByIndex.map { $0.label }
        XCTAssertFalse(rowLabels.contains("0원"), "평균으로 채운 재료가 0원이면 안 됨: \(rowLabels)")
        XCTAssertTrue(ls.contains { $0.contains("?") || $0.contains("평균") }, "평균 표시(물음표)가 보여야 함")
        openResult()
        let res = dumpLabels("AVG_RESULT"); shot("avg_result")
        XCTAssertTrue(res.contains { $0.contains("~") || $0.contains("–") || $0.contains("범위") }, "결과에 범위가 함께 나와야 함")
    }

    /// 매출을 쪼개고 배달 매출을 적으면 배달 수수료가 제안된다
    func test04_deliverySplitSuggestsFee() {
        fillTotals()
        goList()
        label("매출").tap(); sleep(1)
        let split = app.buttons["이 금액을 더 쪼개기"]
        if split.exists { split.tap(); sleep(1) }
        let delivery = app.buttons["배달"]; scrollTo(delivery)
        delivery.tap(); sleep(1)
        _ = dumpLabels("AFTER_DELIVERY_TAP")
        // 배달 항목이 생겼으면 열어서 금액을 적는다
        let dRow = label("배달"); scrollTo(dRow); dRow.tap(); sleep(1)
        _ = dumpLabels("DELIVERY_DETAIL")
        enter(app.textFields.firstMatch, "4000000")
        dismissKeyboard()
        goList()
        let ls = dumpLabels("LIST_AFTER_DELIVERY")
        let feeRow = label("수수료"); scrollTo(feeRow)
        feeRow.tap(); sleep(1)
        let fee = dumpLabels("FEE_DETAIL"); shot("fee_detail")
        XCTAssertTrue((ls + fee).contains { $0.contains("제안") || $0.contains("예상") }, "배달 매출 기준 수수료 제안이 보여야 함")
    }

    /// 업종 제안에 없는 항목을 직접 이름 붙여 더할 수 있다
    func test05_customItem() {
        fillTotals()
        goList()
        let etc = label("기타"); scrollTo(etc); etc.tap(); sleep(1)
        let split = app.buttons["이 금액을 더 쪼개기"]
        if split.exists { split.tap(); sleep(1) }
        let name = app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS '이름'")).firstMatch
        scrollTo(name)
        XCTAssertTrue(name.exists)
        name.tap(); name.typeText("QA정수기렌탈\n"); sleep(1)
        dismissKeyboard()
        _ = dumpLabels("CUSTOM")
        goList()
        let etc2 = label("기타"); scrollTo(etc2); etc2.tap(); sleep(1)
        let item = label("QA정수기렌탈"); scrollTo(item)
        XCTAssertTrue(item.exists, "직접 적은 항목이 기타 안에 있어야 함")
    }

    /// 감으로 적은 내 몫과 계산값의 차이를 알려 준다 (500만 감 vs 400만 계산)
    func test06_gutVsMath() {
        fillTotals()
        let gut = field(after: "지금 가져가는 것 같은 금액")
        scrollTo(gut)
        enter(gut, "5000000")
        dismissKeyboard()
        scrollTop()
        var all: [String] = []
        for i in 0..<7 { all += dumpLabels("GUT\(i)"); app.swipeUp(velocity: .slow) }
        XCTAssertTrue(all.contains("감 vs 계산"), "감 vs 계산 비교가 보여야 함")
        let i = all.firstIndex(of: "차이") ?? 0
        XCTAssertTrue(all[i...].prefix(3).contains { $0.contains("100만") }, "감 500만과 계산 400만의 차이 100만이어야 함")
    }

    /// 짚고 넘어갈 것: 사장님 인건비 0, 배달 수수료 빔
    func test07_nudges() {
        fillTotals()
        let n = labelContaining("사장님 인건비가 0원"); scrollTo(n)
        XCTAssertTrue(n.exists)
        XCTAssertTrue(labelContaining("세금").exists || dumpLabels("NUDGE").contains { $0.contains("세금") }, "세금으로 떼어 둔 돈이 없다는 짚음")
    }

    /// 이러면 어떻게 될까: 단가를 올리면 월급이 바로 바뀐다
    func test08_whatIf() {
        fillTotals()
        let slider = app.sliders.firstMatch; scrollTo(slider)
        XCTAssertTrue(slider.exists)
        let before = dumpLabels("WHATIF_BEFORE")
        slider.adjust(toNormalizedSliderPosition: 0.8); sleep(1)
        let after = dumpLabels("WHATIF_AFTER"); shot("whatif")
        XCTAssertNotEqual(before, after, "슬라이더를 움직이면 결과가 바뀌어야 함")
        XCTAssertFalse(after.contains("+0%") && after.filter { $0 == "400만 원" }.count >= 2, "단가를 올렸는데 월급이 400만 그대로")
    }

    /// 근무시간을 바꾸면 시급이 바뀐다
    func test09_ownerHoursChangeWage() {
        fillTotals()
        goList()
        label("사장님 본인").tap(); sleep(1)
        let inc = app.steppers.firstMatch.buttons["Increment"]
        XCTAssertTrue(inc.waitForExistence(timeout: 3))
        inc.tap(); inc.tap(); sleep(1) // 한 번에 30분씩, 하루 11시간
        goList()
        XCTAssertFalse(label("시급 15,385원").exists, "근무시간을 늘렸는데 시급이 그대로")
        XCTAssertTrue(labelContaining("시급 ").exists)
    }

    /// 최저임금은 올해 값이어야 한다. 2027년 시급 10,700원(고용노동부 고시) × 260시간 = 278만 원.
    /// 해가 바뀌면 이 두 값을 새 고시로 고친다.
    func test10_minimumWageIsThisYears() {
        continueAfterFailure = true
        fillTotals()
        let cell = app.cells.containing(NSPredicate(format: "label == '최저임금'")).firstMatch
        scrollTo(cell); shot("minimum_wage")
        let shown = cell.staticTexts.allElementsBoundByIndex.map { $0.label }
        XCTAssertTrue(shown.contains("10,700원"), "2027년 최저임금은 10,700원인데 화면에는 \(shown)")
        goList()
        let owner = label("사장님 본인"); scrollTo(owner); owner.tap(); sleep(1)
        let pay = app.cells.containing(NSPredicate(format: "label == '최저임금으로 친 내 인건비'")).firstMatch
        scrollTo(pay); shot("minimum_wage_owner")
        let payShown = pay.staticTexts.allElementsBoundByIndex.map { $0.label }
        XCTAssertTrue(payShown.contains("278만 원"), "260시간 × 10,700원 = 278만 원인데 화면에는 \(payShown)")
    }
}
