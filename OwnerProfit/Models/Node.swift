import Foundation

enum NodeKind: String, Codable {
    case revenue
    case cost
}

/// One line in the tree. A leaf holds a number typed by the owner (or an estimate).
/// Once it has children, its value becomes the sum of its children, plus any
/// "unclassified" remainder when the owner's original guess exceeds that sum.
struct Node: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var kind: NodeKind
    /// 이름을 바꿔도 변하지 않는 역할 키 (예: "재료", "배달"). 직접 만든 항목은 nil.
    var key: String? = nil
    /// Amount typed directly. Meaningful only while there are no children.
    var amount: Double = 0
    /// The owner's rough guess, kept after the node is expanded into children.
    var estimate: Double? = nil
    /// True when the amount was filled from an industry default rather than typed.
    var isEstimated: Bool = false
    /// Ratio of revenue used for the estimate (so the range can widen around it).
    var estimateRatio: Double? = nil
    /// Owner's own labor node: hours drive the hourly-wage figure.
    var isOwner: Bool = false
    var hoursPerDay: Double = 10
    var daysPerWeek: Double = 6
    var children: [Node] = []
    /// 사장님이 금액을 적은 단위. nil 이면 한 달. 예전 저장 파일에는 없으므로 옵셔널로 둔다.
    var period: AmountPeriod? = nil
    /// 그 단위로 적은 원래 숫자 (하루 금액, 1년 금액, 한 번에 낸 총액). `amount` 는 늘 한 달로 바꾼 값이다.
    var periodInput: Double? = nil
    /// 한 번에 낸 돈을 몇 년에 나눠 잡을지.
    var spreadYears: Int? = nil

    var isLeaf: Bool { children.isEmpty }

    var effectivePeriod: AmountPeriod { period ?? .monthly }

    /// 입력칸에 보여 줄 숫자: 사장님이 고른 단위 그대로.
    var displayInput: Double {
        effectivePeriod == .monthly ? amount : (periodInput ?? 0)
    }

    /// 계산과 제안에 쓰는 역할. 키가 없던 예전 데이터는 이름으로 판단한다.
    var role: String { key ?? name }

    var childrenSum: Double { children.reduce(0) { $0 + $1.total } }

    /// Remainder the owner guessed but has not yet broken down.
    var unclassified: Double {
        guard !isLeaf, let estimate else { return 0 }
        return max(estimate - childrenSum, 0)
    }

    var total: Double {
        isLeaf ? amount : childrenSum + unclassified
    }

    /// Total with estimated leaves scaled by a factor (for the uncertainty range).
    func total(estimatedScale: Double) -> Double {
        if isLeaf { return isEstimated ? amount * estimatedScale : amount }
        let sum = children.reduce(0) { $0 + $1.total(estimatedScale: estimatedScale) }
        if let estimate { return max(sum, estimate) }
        return sum
    }

    var estimatedLeafCount: Int {
        if isLeaf { return isEstimated ? 1 : 0 }
        return children.reduce(0) { $0 + $1.estimatedLeafCount }
    }

    var monthlyOwnerHours: Double {
        hoursPerDay * daysPerWeek * 52 / 12
    }

    // MARK: - Tree helpers

    func find(_ id: UUID) -> Node? {
        if self.id == id { return self }
        for c in children { if let f = c.find(id) { return f } }
        return nil
    }

    /// Apply a mutation to the node with the given id. Returns true if found.
    @discardableResult
    mutating func update(_ id: UUID, _ body: (inout Node) -> Void) -> Bool {
        if self.id == id { body(&self); return true }
        for i in children.indices {
            if children[i].update(id, body) { return true }
        }
        return false
    }

    mutating func remove(_ id: UUID) {
        children.removeAll { $0.id == id }
        for i in children.indices { children[i].remove(id) }
    }

    func parent(of id: UUID) -> Node? {
        if children.contains(where: { $0.id == id }) { return self }
        for c in children { if let p = c.parent(of: id) { return p } }
        return nil
    }

    func path(to id: UUID) -> [Node]? {
        if self.id == id { return [self] }
        for c in children { if let p = c.path(to: id) { return [self] + p } }
        return nil
    }
}

/// 금액을 어떤 단위로 적었는지. 계산은 모두 한 달로 바꿔서 한다.
enum AmountPeriod: String, Codable, CaseIterable, Identifiable {
    case daily, monthly, yearly, oneTime

    var id: Self { self }

    var label: String {
        switch self {
        case .daily: String(localized: "하루")
        case .monthly: String(localized: "한 달")
        case .yearly: String(localized: "1년")
        case .oneTime: String(localized: "한 번에")
        }
    }

    var inputTitle: String {
        switch self {
        case .daily: String(localized: "하루 금액")
        case .monthly: String(localized: "한 달 금액")
        case .yearly: String(localized: "1년 금액")
        case .oneTime: String(localized: "한 번에 낸 총액")
        }
    }

    /// 입력칸 뒤에 붙는 단위.
    var unit: String {
        switch self {
        case .daily: String(localized: "원/일")
        case .monthly: KRW.unit
        case .yearly: String(localized: "원/년")
        case .oneTime: String(localized: "원 목돈")
        }
    }

    static let defaultSpreadYears = 3

    /// 제안 목록에서 고른 항목에 미리 정해 두는 단위. 사장님이 언제든 바꿀 수 있다.
    static func suggested(for name: String) -> (period: AmountPeriod, years: Int?)? {
        if name.contains("감가상각") {
            let long = name.contains("인테리어") || name.contains("건물")
            return (.oneTime, long ? 5 : defaultSpreadYears)
        }
        if name == "보험" || name.hasSuffix("연회비") || name == "종합소득세 적립" {
            return (.yearly, nil)
        }
        return nil
    }
}

/// 항목을 얼마나 채웠는지. 목록과 상세 화면에서 진행 표시로 쓴다.
enum FillState {
    case empty, estimated, filled, partial

    var symbol: String {
        switch self {
        case .empty: "circle"
        case .estimated: "questionmark.circle.fill"
        case .filled: "checkmark.circle.fill"
        case .partial: "circle.lefthalf.filled"
        }
    }

    var label: String {
        switch self {
        case .empty: String(localized: "아직 비어 있음")
        case .estimated: String(localized: "업종 평균으로 추정")
        case .filled: String(localized: "채움")
        case .partial: String(localized: "일부만 채움")
        }
    }
}

extension Node {
    var fillState: FillState {
        if isLeaf {
            if isOwner { return .filled }      // 사장님 본인은 근무시간이 입력이라 0원이어도 채운 것으로 본다.
            if isEstimated { return .estimated }
            return amount > 0 ? .filled : .empty
        }
        if unclassified > 0 { return .partial }
        let states = children.map(\.fillState)
        if states.allSatisfy({ $0 == .empty }) { return estimate == nil ? .empty : .partial }
        if states.contains(where: { $0 == .empty || $0 == .partial }) { return .partial }
        if states.contains(.estimated) { return .estimated }
        return .filled
    }

    /// 아직 금액을 적어야 하는 맨 끝 항목인지.
    var needsInput: Bool { isLeaf && fillState == .empty }
}

