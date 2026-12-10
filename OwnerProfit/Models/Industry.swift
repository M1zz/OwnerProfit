import Foundation

/// Industry presets. Ratios are rough, revenue-relative defaults used only to
/// fill a node the owner marks as "모름". They are deliberately coarse; the app
/// widens the result range for every estimated node so the owner is nudged to
/// replace them with real figures.
///
/// 업종마다 적어야 할 항목이 다르므로, 큰 분류의 이름표와 그 안에 제안하는 항목도 업종별로 갖는다.
/// 제안은 제안일 뿐이고, 사장님이 직접 추가하거나 이름을 바꾸거나 지울 수 있다.
struct Industry: Identifiable, Hashable {
    var id: String { name }
    let name: String
    /// Default cost ratios keyed by top-level cost category key.
    let costRatios: [String: Double]
    /// Typical commission on delivery revenue (platform + payment + courier).
    let deliveryCommission: Double
    /// 큰 분류의 업종별 이름표 (없으면 키 그대로). 예: 학원의 "재료" → "교재·교구".
    var labels: [String: String] = [:]
    /// 항목 키별로 제안하는 하위 항목. 없는 키는 `commonSuggestions` 를 쓴다.
    var suggestions: [String: [String]] = [:]
    /// 부가세가 면제되는 업종(학원 등). 세금 제안과 안내에서 부가세를 뺀다.
    var vatExempt: Bool = false

    static let all: [Industry] = [
        Industry(name: "외식(식당·치킨·분식)",
                 costRatios: ["재료": 0.35, "사람": 0.20, "자리": 0.10, "수수료": 0.05, "세금": 0.04, "기타": 0.05],
                 deliveryCommission: 0.30,
                 suggestions: [
                    "매출": ["홀", "배달", "포장"],
                    "재료": ["육류·생선", "채소·과일", "소스·양념", "음료·주류", "포장재", "본사 물류(가맹점)"],
                    "수수료": ["배달앱 중개", "카드 결제", "배달대행", "광고", "가맹 로열티"],
                 ]),
        Industry(name: "카페·디저트",
                 costRatios: ["재료": 0.30, "사람": 0.22, "자리": 0.12, "수수료": 0.03, "세금": 0.04, "기타": 0.05],
                 deliveryCommission: 0.28,
                 suggestions: [
                    "매출": ["매장", "포장", "배달"],
                    "재료": ["원두", "우유·시럽", "베이커리·디저트 재료", "컵·포장재", "본사 물류(가맹점)"],
                    "수수료": ["배달앱 중개", "카드 결제", "광고", "가맹 로열티"],
                    "기타": ["커피머신 렌탈", "대출 이자", "감가상각(인테리어·장비)", "소모품", "보험"],
                 ]),
        Industry(name: "소매·편의점",
                 costRatios: ["재료": 0.70, "사람": 0.08, "자리": 0.06, "수수료": 0.02, "세금": 0.03, "기타": 0.03],
                 deliveryCommission: 0.15,
                 labels: ["재료": "상품 매입"],
                 suggestions: [
                    "매출": ["매장 판매", "온라인 판매", "배달"],
                    "재료": ["상품 매입", "폐기·손실", "포장재"],
                    "수수료": ["가맹 수수료(본사)", "카드 결제", "온라인몰 수수료", "배달앱 중개", "광고"],
                 ]),
        Industry(name: "미용·네일·서비스",
                 costRatios: ["재료": 0.12, "사람": 0.30, "자리": 0.15, "수수료": 0.03, "세금": 0.05, "기타": 0.05],
                 deliveryCommission: 0.0,
                 labels: ["재료": "재료·제품", "직원": "디자이너·직원"],
                 suggestions: [
                    "매출": ["시술", "제품 판매", "회원권·정액권"],
                    "재료": ["약제·시술 재료", "판매용 제품", "일회용품"],
                    "사람": ["디자이너·직원", "인센티브", "4대보험", "퇴직금 적립"],
                    "수수료": ["예약 플랫폼", "카드 결제", "광고"],
                 ]),
        Industry(name: "학원·교육",
                 costRatios: ["재료": 0.05, "사람": 0.35, "자리": 0.18, "수수료": 0.02, "세금": 0.05, "기타": 0.05],
                 deliveryCommission: 0.0,
                 labels: ["재료": "교재·교구", "직원": "강사"],
                 suggestions: [
                    "매출": ["수강료", "교재비", "특강"],
                    "재료": ["교재", "교구·기자재", "인쇄·복사"],
                    "사람": ["강사", "강사료(프리랜서 3.3%)", "데스크·직원", "4대보험", "퇴직금 적립"],
                    "수수료": ["카드 결제", "광고·전단", "학원 관리 프로그램"],
                    "기타": ["차량 운행", "대출 이자", "감가상각(인테리어·장비)", "소모품", "보험"],
                    "세금": ["종합소득세 적립"],
                 ],
                 vatExempt: true),
        Industry(name: "기타",
                 costRatios: ["재료": 0.30, "사람": 0.20, "자리": 0.12, "수수료": 0.04, "세금": 0.04, "기타": 0.05],
                 deliveryCommission: 0.25,
                 labels: ["재료": "재료·매입"],
                 suggestions: [
                    "매출": ["매장", "온라인", "배달"],
                    "재료": ["재료", "상품 매입", "포장재"],
                    "수수료": ["카드 결제", "플랫폼 수수료", "배달앱 중개", "광고"],
                 ]),
    ]

    static let `default` = all[0]

    /// Default cost category keys in display order.
    static let costCategories = ["재료", "사람", "자리", "수수료", "세금", "기타"]

    /// 사장님 본인 말고 기본으로 넣어 두는 직원 항목의 키.
    static let staffKey = "직원"

    /// 업종과 상관없이 쓰는 제안.
    private static let commonSuggestions: [String: [String]] = [
        "배달": ["배달의민족", "쿠팡이츠", "요기요"],
        "사람": ["알바·직원", "4대보험", "퇴직금 적립"],
        "자리": ["임대료", "관리비", "전기·가스·수도", "인터넷·통신"],
        "수수료": ["카드 결제", "광고"],
        "세금": ["부가세 적립", "종합소득세 적립"],
        "기타": ["대출 이자", "감가상각(인테리어·장비)", "소모품", "보험"],
    ]

    /// 이 업종에서 해당 키의 항목에 붙이는 이름.
    func label(for key: String) -> String {
        if let l = labels[key] { return l }
        return key == Self.staffKey ? "알바·직원" : key
    }

    /// Suggested sub-items when the owner expands an item with the given key.
    func suggestedChildren(for key: String) -> [String] {
        suggestions[key] ?? Self.commonSuggestions[key] ?? []
    }

    /// 배달 매출이 있을 수 있는 업종인지.
    var hasDelivery: Bool { deliveryCommission > 0 }
}
