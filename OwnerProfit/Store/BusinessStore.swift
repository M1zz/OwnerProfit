import Foundation
import Observation

struct BusinessDocument: Codable {
    var industryName: String
    var targetMonthlyPay: Double
    var ownerGuessPay: Double?
    var revenue: Node
    var cost: Node
}

@Observable
final class BusinessStore {
    /// 앱 화면과 Siri · 단축어가 같은 장부를 보도록 하나만 둔다.
    static let shared = BusinessStore()

    var revenue: Node
    var cost: Node
    var industry: Industry {
        didSet { if oldValue != industry { relabel(from: oldValue) } }
    }
    /// What the owner wants to take home each month.
    var targetMonthlyPay: Double
    /// What the owner *thinks* they take home, asked before any breakdown.
    var ownerGuessPay: Double?

    private static let fileURL: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("business.json")
    }()

    init() {
        if let data = try? Data(contentsOf: Self.fileURL),
           let doc = try? JSONDecoder().decode(BusinessDocument.self, from: data) {
            revenue = doc.revenue
            cost = doc.cost
            industry = Industry.all.first { $0.name == doc.industryName } ?? .default
            targetMonthlyPay = doc.targetMonthlyPay
            ownerGuessPay = doc.ownerGuessPay
        } else {
            industry = .default
            targetMonthlyPay = 3_000_000
            ownerGuessPay = nil
            revenue = Node(name: L("매출"), kind: .revenue, key: "매출")
            cost = Self.makeDefaultCostTree(for: .default)
        }
    }

    static func makeDefaultCostTree(for industry: Industry) -> Node {
        var root = Node(name: L("비용"), kind: .cost, key: "비용")
        root.children = Industry.costCategories.map {
            Node(name: industry.label(for: $0), kind: .cost, key: $0)
        }
        if let i = root.children.firstIndex(where: { $0.key == "사람" }) {
            root.children[i].children = [
                Node(name: industry.label(for: Industry.staffKey), kind: .cost, key: Industry.staffKey),
                Node(name: L("사장님 본인"), kind: .cost, key: "사장님 본인", isOwner: true),
            ]
        }
        return root
    }

    /// 업종을 바꾸면, 사장님이 손대지 않은 기본 항목의 이름표만 새 업종 것으로 바꾼다.
    /// 직접 이름을 바꾼 항목과 적어 둔 금액은 건드리지 않는다.
    private func relabel(from old: Industry) {
        func walk(_ n: inout Node) {
            let role = n.role
            if n.name == old.label(for: role), n.name != industry.label(for: role) {
                n.key = role
                n.name = industry.label(for: role)
            }
            for i in n.children.indices { walk(&n.children[i]) }
        }
        walk(&cost)
    }

    func save() {
        let doc = BusinessDocument(industryName: industry.name,
                                   targetMonthlyPay: targetMonthlyPay,
                                   ownerGuessPay: ownerGuessPay,
                                   revenue: revenue,
                                   cost: cost)
        if let data = try? JSONEncoder().encode(doc) {
            try? data.write(to: Self.fileURL, options: .atomic)
        }
        refreshWidget()
    }

    /// 홈 화면 위젯에 이번 달 시급과 월급을 넘긴다 (→ WidgetRow.swift).
    func refreshWidget() { WidgetRow.save(widgetRows) }

    /// 매출과 비용이 모두 비어 있으면 빈 줄 — 위젯이 먼저 적어 달라고 말한다.
    var widgetRows: [WidgetRow] {
        guard revenue.total > 0 || cost.total > 0 else { return [] }
        let wage = ownerHourlyWage.map {
            WidgetRow(id: "wage", title: String(localized: "사장님 시급"),
                      detail: String(localized: "최저임금") + " " + KRW.full(Self.minimumWage), value: KRW.full($0))
        }
        return [wage, WidgetRow(id: "pay", title: String(localized: "사장님 월급"), value: KRW.short(ownerMonthlyPay))].compactMap { $0 }
    }

    func reset() {
        revenue = Node(name: L("매출"), kind: .revenue, key: "매출")
        cost = Self.makeDefaultCostTree(for: industry)
        ownerGuessPay = nil
        save()
    }

    // MARK: - Derived figures

    var netProfit: Double { revenue.total - cost.total }

    var ownerNode: Node? { cost.find(where: { $0.isOwner }) }

    /// Owner's take-home = net profit + whatever was already booked as owner pay.
    var ownerMonthlyPay: Double { netProfit + (ownerNode?.total ?? 0) }

    var ownerMonthlyHours: Double { ownerNode?.monthlyOwnerHours ?? 0 }

    var ownerHourlyWage: Double? {
        ownerMonthlyHours > 0 ? ownerMonthlyPay / ownerMonthlyHours : nil
    }

    /// 사장님이 일한 시간을 최저임금으로 친 금액. 남을 썼다면 최소한 나갔을 돈.
    var ownerLaborAtMinimumWage: Double { (ownerMonthlyHours * Self.minimumWage).rounded() }

    /// 사장님이 본인 월급을 비용으로 직접 적어 뒀는지.
    var ownerLaborIsBooked: Bool { (ownerNode?.total ?? 0) > 0 }

    /// 사장님 인건비: 직접 적은 금액이 있으면 그 금액, 없으면 최저임금 기준.
    var ownerLaborCost: Double {
        ownerLaborIsBooked ? (ownerNode?.total ?? 0) : ownerLaborAtMinimumWage
    }

    /// 사장님 인건비까지 빼고 가게에 남는 돈.
    var profitAfterOwnerLabor: Double { ownerMonthlyPay - ownerLaborCost }

    /// 해마다 고시되는 최저임금 (원/시간). 8월에 다음 해 금액이 고시되면 한 줄 더한다.
    static let minimumWages: [Int: Double] = [2026: 10_320, 2027: 10_700]

    /// 오늘 적용되는 최저임금.
    static var minimumWage: Double { minimumWage(on: .now) }

    /// 그날(한국 시각)의 최저임금. 그해 금액이 아직 없으면 가장 최근 금액.
    static func minimumWage(on date: Date) -> Double {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul") ?? .current
        let year = calendar.component(.year, from: date)
        let latest = minimumWages.keys.filter { $0 <= year }.max() ?? minimumWages.keys.min()
        return latest.flatMap { minimumWages[$0] } ?? 0
    }

    var estimatedCount: Int { revenue.estimatedLeafCount + cost.estimatedLeafCount }

    /// Net-profit range when estimated nodes swing ±30%.
    var netRange: ClosedRange<Double> {
        let a = revenue.total(estimatedScale: 0.7) - cost.total(estimatedScale: 1.3)
        let b = revenue.total(estimatedScale: 1.3) - cost.total(estimatedScale: 0.7)
        return min(a, b)...max(a, b)
    }

    var ownerPayRange: ClosedRange<Double> {
        let o = ownerNode?.total ?? 0
        return (netRange.lowerBound + o)...(netRange.upperBound + o)
    }

    var deliveryRevenue: Double {
        revenue.find(where: { $0.role == "배달" })?.total ?? 0
    }

    /// Share of the parent root (revenue or cost) a node accounts for.
    func share(of node: Node) -> Double {
        let root = node.kind == .revenue ? revenue : cost
        guard root.total > 0 else { return 0 }
        return node.total / root.total
    }

    // MARK: - Mutations

    func node(_ id: UUID) -> Node? {
        revenue.find(id) ?? cost.find(id)
    }

    func update(_ id: UUID, _ body: (inout Node) -> Void) {
        if !revenue.update(id, body) { cost.update(id, body) }
        // 영업일이 바뀌었을 수도 있으니 단위로 적은 금액은 매번 한 달로 다시 바꾼다.
        applyPeriods()
        save()
    }

    /// 한 달 영업일. 사장님 본인의 일주일 근무일로 센다.
    var businessDaysPerMonth: Double {
        (ownerNode?.daysPerWeek ?? 6) * 52 / 12
    }

    /// 단위로 적은 숫자를 한 달 금액으로.
    func monthlyAmount(_ input: Double, _ period: AmountPeriod, spreadYears: Int?) -> Double {
        switch period {
        case .daily: (input * businessDaysPerMonth).rounded()
        case .monthly: input
        case .yearly: (input / 12).rounded()
        case .oneTime: (input / Double(max(spreadYears ?? AmountPeriod.defaultSpreadYears, 1) * 12)).rounded()
        }
    }

    private func applyPeriods() {
        func walk(_ n: inout Node) {
            if n.isLeaf, let p = n.period, p != .monthly, let input = n.periodInput {
                n.amount = monthlyAmount(input, p, spreadYears: n.spreadYears)
            }
            for i in n.children.indices { walk(&n.children[i]) }
        }
        walk(&revenue)
        walk(&cost)
    }

    /// 한 달 금액을 바로 넣는다 (자동 계산값 채우기 등). 적던 단위는 한 달로 돌아간다.
    func setAmount(_ id: UUID, _ value: Double) {
        update(id) { n in
            n.amount = value
            n.period = nil
            n.periodInput = nil
            n.isEstimated = false
            n.estimateRatio = nil
        }
    }

    /// 사장님이 고른 단위로 적은 숫자.
    func setInput(_ id: UUID, _ value: Double) {
        update(id) { n in
            if n.effectivePeriod == .monthly {
                n.amount = value
            } else {
                n.periodInput = value
            }
            n.isEstimated = false
            n.estimateRatio = nil
        }
    }

    /// 단위를 바꾼다. 적어 둔 숫자는 그대로 두고 새 단위로 읽는다
    /// (한 달 칸에 하루 매출을 적었다가 '하루'로 고치는 경우가 많아서).
    func setPeriod(_ id: UUID, _ period: AmountPeriod) {
        update(id) { n in
            guard n.effectivePeriod != period else { return }
            let typed = n.isEstimated ? 0 : n.displayInput
            n.isEstimated = false
            n.estimateRatio = nil
            if period == .monthly {
                n.period = nil
                n.periodInput = nil
                n.amount = typed
            } else {
                n.period = period
                n.periodInput = typed
                if period == .oneTime, n.spreadYears == nil {
                    n.spreadYears = AmountPeriod.suggested(for: n.role)?.years ?? AmountPeriod.defaultSpreadYears
                }
            }
        }
    }

    func setSpreadYears(_ id: UUID, _ years: Int) {
        update(id) { $0.spreadYears = years }
    }

    /// 맨 위에서 먼저 적는 전체 금액. 하위 항목이 없으면 그 값이 곧 금액이고,
    /// 하위 항목이 있으면 '감으로 적은 전체'가 되어 남는 만큼이 모르는 금액(미분류)으로 잡힌다.
    func topAmount(_ id: UUID) -> Double {
        guard let n = node(id) else { return 0 }
        return n.isLeaf ? n.amount : (n.estimate ?? 0)
    }

    func setTopAmount(_ id: UUID, _ value: Double) {
        update(id) { n in
            if n.isLeaf {
                // 결과 화면의 '한 달 매출·비용' 칸에서 적은 값이라 단위는 한 달로 돌린다.
                n.amount = value
                n.period = nil
                n.periodInput = nil
                n.isEstimated = false
                n.estimateRatio = nil
            } else {
                n.estimate = value == 0 ? nil : value
            }
        }
    }

    /// Fill a leaf from the industry default and mark it as estimated.
    func markUnknown(_ id: UUID) {
        guard let node = node(id) else { return }
        let ratio = defaultRatio(for: node)
        let base = node.role == "배달앱 중개" ? deliveryRevenue : revenue.total
        update(id) { n in
            n.period = nil
            n.periodInput = nil
            n.isEstimated = true
            n.estimateRatio = ratio
            n.amount = base * ratio
        }
    }

    /// Re-derive every estimated leaf after revenue changed.
    func refreshEstimates() {
        func walk(_ n: inout Node) {
            if n.isLeaf, n.isEstimated, let r = n.estimateRatio {
                let base = n.role == "배달앱 중개" ? deliveryRevenue : revenue.total
                n.amount = base * r
            }
            for i in n.children.indices { walk(&n.children[i]) }
        }
        walk(&cost)
        save()
    }

    private func defaultRatio(for node: Node) -> Double {
        if node.kind == .revenue { return 0 }
        if node.role == "배달앱 중개" { return industry.deliveryCommission }
        // Climb to the top-level category to pick a ratio; split evenly among siblings.
        if let top = cost.children.first(where: { $0.id == node.id || $0.find(node.id) != nil }) {
            let catRatio = industry.costRatios[top.role] ?? 0.05
            if top.id == node.id { return catRatio }
            let leafCount = max(top.leafCount, 1)
            return catRatio / Double(leafCount)
        }
        return 0.05
    }

    /// 목록 순서대로 이 항목 다음에 오는, 아직 비어 있는 항목.
    func nextEmpty(after id: UUID) -> Node? {
        func flat(_ n: Node) -> [Node] { [n] + n.children.flatMap(flat) }
        let all = flat(revenue) + flat(cost)
        guard let i = all.firstIndex(where: { $0.id == id }) else { return all.first(where: \.needsInput) }
        return (all[(i + 1)...] + all[..<i]).first(where: \.needsInput)
    }

    /// `suggested` 가 참이면 `name` 은 제안 목록의 키다. 키로 남기고 이름은 화면 언어로 붙인다.
    func addChild(to id: UUID, name: String, suggested: Bool = false) {
        update(id) { n in
            if n.isLeaf {
                // First expansion: keep the typed amount as the owner's guess.
                // 한 달로 바꾼 금액이 감으로 적은 전체가 된다.
                if n.amount > 0 { n.estimate = n.amount }
                n.amount = 0
                n.period = nil
                n.periodInput = nil
                n.isEstimated = false
            }
            var child = Node(name: suggested ? L(name) : name, kind: n.kind, key: suggested ? name : nil)
            if let s = AmountPeriod.suggested(for: name) {
                child.period = s.period
                child.spreadYears = s.years
            }
            n.children.append(child)
        }
    }

    func removeNode(_ id: UUID) {
        revenue.remove(id)
        cost.remove(id)
        // Collapse parents that lost all children back into leaves.
        func collapse(_ n: inout Node) {
            for i in n.children.indices { collapse(&n.children[i]) }
            if n.isLeaf, let e = n.estimate { n.amount = e; n.estimate = nil }
        }
        collapse(&revenue); collapse(&cost)
        save()
    }

    func rename(_ id: UUID, _ name: String) {
        let name = name.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty, node(id)?.name != name else { return }
        // 이름을 바꿔도 역할(제안·계산 기준)은 그대로 남도록 키를 굳혀 둔다.
        update(id) { n in
            if n.key == nil { n.key = n.name }
            n.name = name
        }
    }
}

extension Node {
    func find(where pred: (Node) -> Bool) -> Node? {
        if pred(self) { return self }
        for c in children { if let f = c.find(where: pred) { return f } }
        return nil
    }

    var leafCount: Int {
        isLeaf ? 1 : children.reduce(0) { $0 + $1.leafCount }
    }
}
