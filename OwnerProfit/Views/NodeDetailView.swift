import SwiftUI

struct NodeDetailView: View {
    @Environment(BusinessStore.self) private var store
    let nodeID: UUID
    @Binding var selection: Selection?

    @State private var newChildName = ""
    @State private var showCustomAdd = false

    private var node: Node { store.node(nodeID) ?? Node(name: "", kind: .cost) }
    private var isRoot: Bool { node.name == "매출" || node.name == "비용" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                titleBlock
                if node.isLeaf { leafCard } else { childrenCard }
                if node.isOwner { ownerCard }
                if node.name == "수수료" || node.name == "배달앱 중개" { deliveryHint }
                addChildCard
                if !isRoot && !node.isOwner { deleteButton }
            }
            .padding(24)
            .frame(maxWidth: 720, alignment: .leading)
        }
        .navigationTitle(node.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Blocks

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let p = parentName {
                Text(p).font(.caption).foregroundStyle(.secondary)
            }
            HStack(alignment: .firstTextBaseline) {
                Text(node.name).font(.largeTitle.weight(.bold))
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(KRW.short(node.total))
                        .font(.title.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(node.kind == .revenue ? .green : .orange)
                    if !isRoot {
                        Text("\(node.kind == .revenue ? "매출" : "비용")의 \(KRW.percent(store.share(of: node)))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var parentName: String? {
        (store.revenue.parent(of: nodeID) ?? store.cost.parent(of: nodeID))?.name
    }

    private var leafCard: some View {
        Card(title: "한 달 금액") {
            MoneyField(value: Binding(
                get: { node.amount },
                set: { store.setAmount(nodeID, $0) }
            )) {
                if node.kind == .revenue { store.refreshEstimates() }
            }
            if node.isEstimated {
                Label("업종 평균으로 채운 추정치입니다. 실제 숫자를 알게 되면 덮어쓰세요.", systemImage: "questionmark.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if node.kind == .cost {
                Button {
                    store.markUnknown(nodeID)
                } label: {
                    Label("모르겠어요 — 업종 평균으로", systemImage: "wand.and.stars")
                }
                .buttonStyle(.bordered)
            }
            if node.name == "매출" {
                Text("카드단말기·포스에 찍힌 숫자 그대로(부가세 포함) 넣으세요. 홀·배달로 쪼개면 배달 수수료가 자동으로 제안됩니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var childrenCard: some View {
        Card(title: "안에 들어 있는 것") {
            ForEach(node.children) { child in
                Button {
                    selection = .node(child.id)
                } label: {
                    HStack {
                        Text(child.name)
                        if child.isEstimated {
                            Image(systemName: "questionmark.circle").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(KRW.short(child.total))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider()
            }
            if node.unclassified > 0 {
                HStack {
                    Label("미분류", systemImage: "questionmark.square.dashed")
                        .foregroundStyle(.orange)
                    Spacer()
                    Text(KRW.short(node.unclassified))
                        .monospacedDigit()
                        .foregroundStyle(.orange)
                }
                Text("처음에 적은 \(KRW.short(node.estimate ?? 0)) 중 아직 설명되지 않은 금액입니다. 항목을 더 추가해서 줄여 보세요.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let e = node.estimate {
                HStack {
                    Text("처음 감으로 적은 금액").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    MoneyField(value: Binding(
                        get: { e },
                        set: { v in store.update(nodeID) { $0.estimate = v == 0 ? nil : v } }
                    ))
                }
            }
        }
    }

    private var ownerCard: some View {
        Card(title: "사장님 근무시간") {
            Stepper(value: Binding(
                get: { node.hoursPerDay },
                set: { v in store.update(nodeID) { $0.hoursPerDay = v } }
            ), in: 1...18, step: 0.5) {
                LabeledContent("하루", value: "\(formatHours(node.hoursPerDay))시간")
            }
            Stepper(value: Binding(
                get: { node.daysPerWeek },
                set: { v in store.update(nodeID) { $0.daysPerWeek = v } }
            ), in: 1...7) {
                LabeledContent("일주일", value: "\(Int(node.daysPerWeek))일")
            }
            Text("한 달 약 \(Int(node.monthlyOwnerHours))시간. 위 금액은 사장님이 이미 비용으로 잡아둔 본인 월급이고, 0이어도 시급은 순이익으로 계산됩니다.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var deliveryHint: some View {
        let d = store.deliveryRevenue
        let suggested = d * store.industry.deliveryCommission
        return Card(title: "배달 수수료") {
            if d > 0 {
                Text("배달 매출 \(KRW.short(d)) × 약 \(KRW.percent(store.industry.deliveryCommission)) ≈ \(KRW.short(suggested))")
                    .monospacedDigit()
                if node.isLeaf {
                    Button("이 금액으로 채우기") { store.setAmount(nodeID, suggested) }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                Text("매출을 홀·배달로 쪼개면 배달 매출 기준으로 수수료를 제안해 드립니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var addChildCard: some View {
        let suggestions = Industry.suggestedChildren(for: node.name)
            .filter { s in !node.children.contains { $0.name == s } }
        return Card(title: node.isLeaf ? "더 쪼개기" : "항목 추가") {
            if node.isLeaf && node.amount > 0 {
                Text("쪼개면 지금 적은 \(KRW.short(node.amount))은 '감으로 적은 금액'으로 남고, 합계는 안의 항목 합으로 바뀝니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if !suggestions.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(suggestions, id: \.self) { s in
                        Button(s) {
                            store.addChild(to: nodeID, name: s)
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
            HStack {
                TextField("직접 입력", text: $newChildName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addCustom)
                Button("추가", action: addCustom)
                    .disabled(newChildName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func addCustom() {
        let name = newChildName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        store.addChild(to: nodeID, name: name)
        newChildName = ""
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            let parent = parentID
            store.removeNode(nodeID)
            selection = parent.map { .node($0) } ?? .summary
        } label: {
            Label("이 항목 지우기", systemImage: "trash")
        }
    }

    private var parentID: UUID? {
        (store.revenue.parent(of: nodeID) ?? store.cost.parent(of: nodeID))?.id
    }

    private func formatHours(_ h: Double) -> String {
        h.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(h)) : String(format: "%.1f", h)
    }
}

/// Minimal wrapping layout for suggestion chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > width, x > 0 { x = 0; y += rowH + spacing; rowH = 0 }
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
        }
        return CGSize(width: width, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: .unspecified)
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
        }
    }
}
