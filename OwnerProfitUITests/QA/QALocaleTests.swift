import XCTest

/// 다국어: 언어마다 주요 화면을 돌며 번역 구멍 · 키 노출 · 화면 안 뜸을 잡는다.
/// 문구가 아니라 자리 · 종류 · 아이콘 식별자로 찾는다.
class QALocaleBase: QABase {
    var found: [String] = []

    func scan(_ screen: String) {
        let ls = dumpLabels("\(lang)_\(screen)")
        shot("\(lang)_\(screen)")
        let keyRx = try! NSRegularExpression(pattern: "^[a-z][a-zA-Z0-9]*([._][a-zA-Z0-9]+)+$")
        for l in ls {
            let hasHangul = l.unicodeScalars.contains { (0xAC00...0xD7A3).contains($0.value) }
            let isKey = keyRx.firstMatch(in: l, range: NSRange(l.startIndex..., in: l)) != nil
            if lang == "en" && hasHangul { found.append("[\(screen)] 한글: \(l)") }
            if isKey && !l.contains(" ") && l.contains(".") && !["ellipsis.circle"].contains(l) { found.append("[\(screen)] 키 노출?: \(l)") }
        }
    }

    func tour() {
        goList(); scan("list")
        app.swipeUp(); scan("list2")
        app.swipeDown(); app.swipeDown()
        // 결과: 목록 맨 위 요약 칸
        app.cells.element(boundBy: 0).tap(); sleep(1)
        XCTAssertTrue(app.navigationBars.count > 0)
        let tfs = app.textFields
        if tfs.count >= 2 {
            enter(tfs.element(boundBy: 0), "10000000")
            enter(tfs.element(boundBy: 1), "6000000")
            dismissKeyboard()   // 키패드가 떠 있으면 아래 쪽들이 가려져 훑지 못한다
        }
        scrollTop(); scan("result1")
        for i in 2...5 { app.swipeUp(); scan("result\(i)") }
        goList()
        // 매출 상세 (두 번째 칸)
        app.cells.element(boundBy: 1).tap(); sleep(1); scan("sales")
        let split = app.buttons.containing(.image, identifier: "square.split.2x1").firstMatch
        if split.exists { split.tap(); sleep(1); scan("sales_split"); app.swipeUp(); scan("sales_split2") }
        goList()
        // 사장님 본인
        let owner = app.cells.containing(.image, identifier: "person.fill").firstMatch
        scrollTo(owner); owner.tap(); sleep(1); scan("owner")
        goList()
        // 비용 중 아직 빈 것 하나 (평균 채우기 버튼)
        let empty = app.cells.containing(.image, identifier: "circle").element(boundBy: 0)
        if empty.exists { empty.tap(); sleep(1); scan("cost_item"); goList() }
        app.buttons.containing(.image, identifier: "ellipsis.circle").firstMatch.tap(); sleep(1); scan("more")
        print("=== LOCALE_FINDINGS \(lang) ===\n" + found.joined(separator: "\n") + "\n=== END ===")
    }
}

final class QALocaleEnTests: QALocaleBase {
    override func setUp() { lang = "en"; locale = "en_US"; super.setUp() }
    func test_en_tour() {
        tour()
        XCTAssertTrue(found.isEmpty, "영어 화면의 번역 구멍:\n" + found.joined(separator: "\n"))
    }
}

final class QALocaleKoTests: QALocaleBase {
    func test_ko_tour() {
        tour()
        XCTAssertTrue(found.isEmpty, "한국어 화면 문제:\n" + found.joined(separator: "\n"))
    }
}
