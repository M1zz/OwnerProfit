import Foundation

/// Industry presets. Ratios are rough, revenue-relative defaults used only to
/// fill a node the owner marks as "모름". They are deliberately coarse; the app
/// widens the result range for every estimated node so the owner is nudged to
/// replace them with real figures.
struct Industry: Identifiable, Codable, Hashable {
    var id: String { name }
    let name: String
    /// Default cost ratios keyed by top-level cost category name.
    let costRatios: [String: Double]
    /// Typical commission on delivery revenue (platform + payment + courier).
    let deliveryCommission: Double

    static let all: [Industry] = [
        Industry(name: "외식(식당·치킨·분식)",
                 costRatios: ["재료": 0.35, "사람": 0.20, "자리": 0.10, "수수료": 0.05, "세금": 0.04, "기타": 0.05],
                 deliveryCommission: 0.30),
        Industry(name: "카페·디저트",
                 costRatios: ["재료": 0.30, "사람": 0.22, "자리": 0.12, "수수료": 0.03, "세금": 0.04, "기타": 0.05],
                 deliveryCommission: 0.28),
        Industry(name: "소매·편의점",
                 costRatios: ["재료": 0.70, "사람": 0.08, "자리": 0.06, "수수료": 0.02, "세금": 0.03, "기타": 0.03],
                 deliveryCommission: 0.15),
        Industry(name: "미용·네일·서비스",
                 costRatios: ["재료": 0.12, "사람": 0.30, "자리": 0.15, "수수료": 0.03, "세금": 0.05, "기타": 0.05],
                 deliveryCommission: 0.0),
        Industry(name: "학원·교육",
                 costRatios: ["재료": 0.05, "사람": 0.35, "자리": 0.18, "수수료": 0.02, "세금": 0.05, "기타": 0.05],
                 deliveryCommission: 0.0),
        Industry(name: "기타",
                 costRatios: ["재료": 0.30, "사람": 0.20, "자리": 0.12, "수수료": 0.04, "세금": 0.04, "기타": 0.05],
                 deliveryCommission: 0.25),
    ]

    static let `default` = all[0]

    /// Default cost categories in display order.
    static let costCategories = ["재료", "사람", "자리", "수수료", "세금", "기타"]

    /// Suggested sub-items when the owner expands a category.
    static func suggestedChildren(for name: String) -> [String] {
        switch name {
        case "매출": return ["홀", "배달", "포장"]
        case "배달": return ["배달의민족", "쿠팡이츠", "요기요"]
        case "재료": return ["육류·생선", "채소·과일", "소스·양념", "음료", "포장재"]
        case "사람": return ["알바·직원", "4대보험"]
        case "자리": return ["임대료", "관리비", "전기·가스·수도", "인터넷·통신"]
        case "수수료": return ["배달앱 중개", "카드 결제", "배달대행", "광고"]
        case "세금": return ["부가세 적립", "종합소득세 적립"]
        case "기타": return ["대출 이자", "감가상각(인테리어·장비)", "소모품", "보험"]
        default: return []
        }
    }
}
