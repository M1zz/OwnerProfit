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

    var isLeaf: Bool { children.isEmpty }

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
        case .empty: "아직 비어 있음"
        case .estimated: "업종 평균으로 추정"
        case .filled: "채움"
        case .partial: "일부만 채움"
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

