import Foundation

/// 업종 이름 · 항목 이름처럼 코드 안에서 키로 쓰는 한국어 낱말을 화면 언어로 바꾼다.
/// 키는 저장 파일과 계산에 그대로 남고, 보이는 글만 바뀐다.
func L(_ key: String) -> String {
    String(localized: String.LocalizationValue(key))
}

/// 금액은 모두 원화다. 한국어 화면은 "1,234만 원", 그 밖의 언어는 "₩12.3M" 처럼 읽는다.
enum KRW {
    private static let whole: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f
    }()

    /// 앱이 지금 한국어로 떠 있는지. 만 단위 읽기는 한국어에만 쓴다.
    static var isKorean: Bool { Bundle.main.preferredLocalizations.first == "ko" }

    /// 입력칸 뒤에 붙는 기본 단위.
    static var unit: String { String(localized: "원", comment: "Currency unit shown after an amount field") }

    private static func number(_ v: Double) -> String {
        whole.string(from: NSNumber(value: v.rounded())) ?? "0"
    }

    /// "1,234만 원" for large values, "8,500원" for small ones.
    static func short(_ v: Double) -> String {
        let sign = v < 0 ? "-" : ""
        let a = abs(v)
        guard isKorean else { return sign + compact(a) }
        if a >= 10_000 {
            let man = a / 10_000
            let s = man >= 100 ? number(man)
                               : String(format: "%.1f", man).replacingOccurrences(of: ".0", with: "")
            return "\(sign)\(s)만 원"
        }
        return "\(sign)\(number(a))원"
    }

    /// "₩12.3M", "₩850K", "₩8,500".
    private static func compact(_ a: Double) -> String {
        func trimmed(_ x: Double) -> String {
            x >= 100 ? number(x) : String(format: "%.1f", x).replacingOccurrences(of: ".0", with: "")
        }
        if a >= 1_000_000_000 { return "₩\(trimmed(a / 1_000_000_000))B" }
        if a >= 1_000_000 { return "₩\(trimmed(a / 1_000_000))M" }
        if a >= 10_000 { return "₩\(number(a / 1_000))K" }
        return "₩\(number(a))"
    }

    /// 입력란용: 단위 없이 천 단위 쉼표만. 0이면 빈 문자열(자리 표시자가 보이게).
    static func grouped(_ v: Double) -> String {
        v == 0 ? "" : number(v)
    }

    static func full(_ v: Double) -> String {
        isKorean ? number(v) + "원" : "₩" + number(v)
    }

    static func percent(_ r: Double) -> String {
        String(format: "%.0f%%", r * 100)
    }

    /// 화면에 같은 금액으로 읽히면 하나만 적는다.
    static func range(_ r: ClosedRange<Double>) -> String {
        let low = short(r.lowerBound), high = short(r.upperBound)
        return low == high ? low : "\(low) ~ \(high)"
    }
}
