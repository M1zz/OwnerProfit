import SwiftUI

struct NodeDetailView: View {
    @Environment(BusinessStore.self) private var store
    let nodeID: UUID
    @Binding var selection: Selection?

    @State private var newChildName = ""
    @State private var editedName = ""
    @FocusState private var nameFocused: Bool

    private var node: Node { store.node(nodeID) ?? Node(name: "", kind: .cost) }
    private var isRoot: Bool { nodeID == store.revenue.id || nodeID == store.cost.id }

    var body: some View {
        List {
            titleSection
            if node.isLeaf {
                leafSection
            } else {
                totalSection
                childrenSection
            }
            if node.isOwner { ownerSection }
            if store.industry.hasDelivery || store.deliveryRevenue > 0,
               node.role == "수수료" || node.role == "배달앱 중개" { deliverySection }
            addChildSection
            if !isRoot && !node.isOwner { manageSection }
        }
        .onAppear { editedName = node.name }
        .onChange(of: nodeID) { _, _ in editedName = node.name }
        .onChange(of: node.name) { _, n in if !nameFocused { editedName = n } }
        .onChange(of: nameFocused) { _, f in if !f { commitName() } }
        .listStyle(.insetGrouped)
        .scrollDismissesKeyboard(.interactively)
        // 긴 이름이 내비게이션 바에서 잘리지 않도록 이름은 본문 맨 위에만 둔다.
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Sections

    private var titleSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                if let p = parentName {
                    Text(p).foregroundStyle(.secondary)
                }
                // 이름과 금액을 위아래로 둬서 긴 이름도 잘리지 않게.
                Text(node.name)
                    .font(.title2.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(KRW.short(node.total))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(node.kind == .revenue ? .green : .orange)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if !isRoot {
                    Text("한 달 기준 · \(node.kind == .revenue ? "매출" : "비용")의 \(KRW.percent(store.share(of: node)))")
                        .foregroundStyle(.secondary)
                } else {
                    Text("한 달 기준")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private var parentName: String? {
        (store.revenue.parent(of: nodeID) ?? store.cost.parent(of: nodeID))?.name
    }

    private var leafSection: some View {
        Section {
            MoneyRow(title: "한 달 금액", value: Binding(
                get: { node.amount },
                set: { store.setAmount(nodeID, $0) }
            )) {
                if node.kind == .revenue { store.refreshEstimates() }
            }
            if !node.isEstimated, node.kind == .cost {
                Button {
                    store.markUnknown(nodeID)
                } label: {
                    Label("모르겠어요, 업종 평균으로", systemImage: "wand.and.stars")
                }
            }
        } footer: {
            if node.isEstimated {
                FooterText("업종 평균으로 채운 추정치입니다. 실제 숫자를 알게 되면 덮어쓰세요.")
            } else if node.role == "매출" {
                FooterText(store.industry.hasDelivery
                    ? "카드단말기·포스에 찍힌 숫자 그대로(부가세 포함) 넣으세요. 배달 매출을 따로 쪼개면 배달 수수료가 자동으로 제안됩니다."
                    : "카드단말기·포스에 찍힌 숫자 그대로(부가세 포함) 넣으세요.")
            }
        }
    }

    private var childrenSection: some View {
        Section {
            ForEach(node.children) { child in
                Button {
                    selection = .node(child.id)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(child.name)
                            .foregroundStyle(Color.primary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        if child.isEstimated {
                            Image(systemName: "questionmark.circle").foregroundStyle(Color.secondary)
                        }
                        Spacer(minLength: 12)
                        Text(KRW.short(child.total))
                            .monospacedDigit()
                            .foregroundStyle(Color.secondary)
                            .lineLimit(1)
                            .fixedSize()
                        Image(systemName: "chevron.right")
                            .imageScale(.small)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color(.tertiaryLabel))
                    }
                    .contentShape(Rectangle())
                }
                .swipeActions(edge: .trailing) {
                    if !child.isOwner {
                        Button("지우기", systemImage: "trash", role: .destructive) {
                            store.removeNode(child.id)
                        }
                    }
                }
            }
        } header: {
            Text("아는 금액: 안에 들어 있는 것")
        }
    }

    /// 전체를 먼저 적고, 그 안을 아는 금액과 모르는 금액으로 나눠 보여 준다.
    private var totalSection: some View {
        let known = node.childrenSum
        let unknown = node.unclassified
        return Section {
            MoneyRow(title: "한 달 전체 금액", value: Binding(
                get: { store.topAmount(nodeID) },
                set: { store.setTopAmount(nodeID, $0) }
            )) {
                if node.kind == .revenue { store.refreshEstimates() }
            }
            if let e = node.estimate {
                ProgressView(value: min(known / max(e, 1), 1))
                    .tint(unknown > 0 ? .orange : .green)
                    .padding(.vertical, 6)
                ValueRow("아는 금액", KRW.short(known))
                ValueRow("모르는 금액", KRW.short(unknown), tint: unknown > 0 ? .orange : .secondary)
            }
        } footer: {
            if let e = node.estimate {
                if known > e {
                    FooterText("안의 항목 합이 전체로 적은 \(KRW.short(e))보다 큽니다. 합계는 항목 합 \(KRW.short(known))으로 계산됩니다.")
                } else if unknown > 0 {
                    FooterText("전체 \(KRW.short(e)) 중 \(KRW.short(unknown))이 아직 어디에 쓰였는지 모르는 금액입니다. 아래 항목을 채울수록 줄어듭니다.")
                } else {
                    FooterText("전체 금액이 모두 설명됐습니다.")
                }
            } else {
                FooterText("정확히 몰라도 전체를 먼저 감으로 적어 보세요. 아래 항목을 채우면 아는 금액과 모르는 금액으로 나뉩니다.")
            }
        }
    }

    private var ownerSection: some View {
        Section {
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
            ValueRow("최저임금으로 친 내 인건비", KRW.short(store.ownerLaborAtMinimumWage), tint: .orange)
            if node.isLeaf, node.amount != store.ownerLaborAtMinimumWage {
                Button("이 금액을 내 인건비로 넣기") {
                    store.setAmount(nodeID, store.ownerLaborAtMinimumWage)
                }
            }
        } header: {
            Text("사장님 근무시간")
        } footer: {
            FooterText("한 달 약 \(Int(node.monthlyOwnerHours))시간. 위 금액은 사장님이 이미 비용으로 잡아둔 본인 월급이고, 0이어도 시급은 순이익으로 계산됩니다.")
        }
    }

    private var deliverySection: some View {
        let d = store.deliveryRevenue
        let suggested = d * store.industry.deliveryCommission
        return Section {
            if d > 0 {
                ValueRow("배달 매출", KRW.short(d))
                ValueRow("수수료율", "약 \(KRW.percent(store.industry.deliveryCommission))")
                ValueRow("예상 수수료", KRW.short(suggested), tint: .orange)
                if node.isLeaf {
                    Button("이 금액으로 채우기") { store.setAmount(nodeID, suggested) }
                }
            }
        } header: {
            Text("배달 수수료")
        } footer: {
            if d <= 0 {
                FooterText("매출 안에 배달을 따로 쪼개면 배달 매출 기준으로 수수료를 제안해 드립니다.")
            }
        }
    }

    private var addChildSection: some View {
        let suggestions = store.industry.suggestedChildren(for: node.role)
            .filter { s in !node.children.contains { $0.name == s } }
        return Section {
            ForEach(suggestions, id: \.self) { s in
                Button {
                    withAnimation { store.addChild(to: nodeID, name: s, suggested: true) }
                } label: {
                    Label {
                        Text(s).foregroundStyle(Color.primary)
                    } icon: {
                        Image(systemName: "plus.circle.fill").foregroundStyle(Color.green)
                    }
                }
            }
            HStack(spacing: 12) {
                Image(systemName: "pencil.circle.fill")
                    .imageScale(.large)
                    .foregroundStyle(Color.accentColor)
                TextField("원하는 항목 이름 직접 입력", text: $newChildName)
                    .submitLabel(.done)
                    .onSubmit(addCustom)
                if !newChildName.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button("추가", action: addCustom)
                        .buttonStyle(.borderless)
                        .fontWeight(.semibold)
                }
            }
        } header: {
            Text(node.isLeaf ? "더 쪼개기" : "항목 추가")
        } footer: {
            if node.isLeaf && node.amount > 0 {
                FooterText("제안은 \(store.industry.name) 업종 기준입니다. 없는 항목은 직접 입력해 추가하세요. 쪼개면 지금 적은 \(KRW.short(node.amount))은 '한 달 전체 금액'으로 남고, 안의 항목을 채우는 만큼 아는 금액으로 바뀝니다.")
            } else {
                FooterText("제안은 \(store.industry.name) 업종 기준입니다. 맞지 않으면 무시하고, 없는 항목은 직접 입력해 추가하세요.")
            }
        }
    }

    private func addCustom() {
        let name = newChildName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        store.addChild(to: nodeID, name: name)
        newChildName = ""
    }

    private func commitName() {
        store.rename(nodeID, editedName)
        editedName = node.name
    }

    private var manageSection: some View {
        Section {
            HStack(spacing: 12) {
                Text("이름")
                TextField("항목 이름", text: $editedName)
                    .multilineTextAlignment(.trailing)
                    .submitLabel(.done)
                    .focused($nameFocused)
                    .onSubmit(commitName)
            }
            Button(role: .destructive) {
                let parent = parentID
                store.removeNode(nodeID)
                selection = parent.map { .node($0) } ?? .summary
            } label: {
                Label("이 항목 지우기", systemImage: "trash")
                    .foregroundStyle(Color.red)
            }
        } header: {
            Text("항목 고치기")
        } footer: {
            FooterText("이름은 우리 가게에서 부르는 대로 바꿔도 됩니다. 필요 없는 항목은 지우세요.")
        }
    }

    private var parentID: UUID? {
        (store.revenue.parent(of: nodeID) ?? store.cost.parent(of: nodeID))?.id
    }

    private func formatHours(_ h: Double) -> String {
        h.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(h)) : String(format: "%.1f", h)
    }
}
