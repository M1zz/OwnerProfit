import Foundation

enum KRW {
    private static let whole: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f
    }()

    /// "1,234만 원" for large values, "8,500원" for small ones.
    static func short(_ v: Double) -> String {
        let sign = v < 0 ? "-" : ""
        let a = abs(v)
        if a >= 10_000 {
            let man = a / 10_000
            let s = man >= 100 ? whole.string(from: NSNumber(value: man.rounded())) ?? "0"
                               : String(format: "%.1f", man).replacingOccurrences(of: ".0", with: "")
            return "\(sign)\(s)만 원"
        }
        return "\(sign)\(whole.string(from: NSNumber(value: a.rounded())) ?? "0")원"
    }

    /// 입력란용: 단위 없이 천 단위 쉼표만. 0이면 빈 문자열(자리 표시자가 보이게).
    static func grouped(_ v: Double) -> String {
        v == 0 ? "" : (whole.string(from: NSNumber(value: v.rounded())) ?? "")
    }

    static func full(_ v: Double) -> String {
        (whole.string(from: NSNumber(value: v.rounded())) ?? "0") + "원"
    }

    static func percent(_ r: Double) -> String {
        String(format: "%.0f%%", r * 100)
    }

    static func range(_ r: ClosedRange<Double>) -> String {
        "\(short(r.lowerBound)) ~ \(short(r.upperBound))"
    }
}
