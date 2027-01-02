import XCTest

/// QA 시험이 같이 쓰는 도우미. 앱 소스를 보지 않고 화면만으로 찾는다.
class QABase: XCTestCase {
    var app: XCUIApplication!
    var lang = "ko"
    var locale = "ko_KR"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
        resetAll()
    }

    func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    func label(_ text: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label == %@", text)).firstMatch
    }
    func labelContaining(_ text: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// 첫 목록 화면(사이드바)으로 돌아간다.
    func goList() {
        for _ in 0..<4 {
            if app.images["ellipsis.circle"].exists { return }
            let back = app.navigationBars.buttons["BackButton"]
            if back.exists { back.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
            sleep(1)
        }
    }

    /// 더 보기 › 처음부터 다시 › 모두 지우기 (사용자가 이 폰의 이 앱 자료는 지워도 된다고 함)
    func resetAll() {
        goList()
        let more = app.buttons.containing(.image, identifier: "ellipsis.circle").firstMatch
        more.tap()
        app.buttons["arrow.counterclockwise"].tap()
        let sheetBtn = app.sheets.buttons.firstMatch
        if sheetBtn.waitForExistence(timeout: 3) { app.sheets.buttons.element(boundBy: 0).tap() }
        sleep(1)
    }

    func scrollTo(_ e: XCUIElement, max: Int = 10) {
        var n = 0
        while !(e.exists && e.isHittable) && n < max { app.swipeUp(velocity: .slow); n += 1 }
        n = 0
        while !(e.exists && e.isHittable) && n < max { app.swipeDown(velocity: .slow); n += 1 }
    }
    func scrollTop() { for _ in 0..<6 { app.swipeDown(velocity: .fast) } }

    /// 라벨이 붙은 칸(셀)의 입력란
    func field(after text: String) -> XCUIElement {
        app.cells.containing(NSPredicate(format: "label == %@", text)).textFields.firstMatch
    }

    /// 칸을 비운다. 끝을 눌러도 커서가 글자 앞에 설 때가 있어, 남으면 세 번 눌러 모두 고른 뒤 지운다.
    func clear(_ f: XCUIElement) {
        func left() -> String {
            guard let v = f.value as? String, v != f.placeholderValue else { return "" }
            return v
        }
        f.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap(); usleep(500_000)
        if !left().isEmpty { f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: left().count + 2)) }
        if !left().isEmpty {
            f.tap(withNumberOfTaps: 3, numberOfTouches: 1); usleep(500_000)
            f.typeText(XCUIKeyboardKey.delete.rawValue)
        }
    }

    func enter(_ f: XCUIElement, _ t: String) {
        // 앞 칸의 키패드가 이 칸을 가릴 수 있어, 사용자처럼 먼저 닫는다
        dismissKeyboard()
        scrollTo(f)
        clear(f)
        // 사람 손 빠르기로 한 글자씩
        for ch in t { f.typeText(String(ch)); usleep(150_000) }
    }

    func dismissKeyboard() {
        guard app.keyboards.count > 0 else { return }
        let done = app.buttons[lang == "en" ? "Done" : "완료"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        usleep(500_000)
    }

    /// 목록에서 결과 화면을 열고 전체 매출·비용을 넣는다
    func openResult() {
        goList()
        app.cells.element(boundBy: 0).tap()
        sleep(1)
    }

    func dumpLabels(_ tag: String) -> [String] {
        let ls = app.debugDescription.split(separator: "\n").compactMap { line -> String? in
            guard let r = line.range(of: "label: '") else { return nil }
            let rest = line[r.upperBound...]
            guard let end = rest.range(of: "'", options: .backwards) else { return nil }
            return String(rest[..<end.lowerBound])
        }
        print("=== \(tag) ===\n" + ls.joined(separator: "\n") + "\n=== END \(tag) ===")
        return ls
    }
}
