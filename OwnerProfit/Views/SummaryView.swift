import SwiftUI

struct SummaryView: View {
    @Environment(BusinessStore.self) private var store
    @State private var revenueDelta: Double = 0     // percent
    @State private var materialDelta: Double = 0    // percent
    @State private var laborDelta: Double = 0       // KRW

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                setupCard
                resultCard
                if store.ownerGuessPay != nil { gapCard }
                warningsCard
                whatIfCard
                privacyNote
            }
            .padding(24)
            .frame(maxWidth: 720, alignment: .leading)
        }
        .navigationTitle("점검 결과")
    }

    // MARK: Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("당신의 장사, 지금 괜찮은가요?")
                .font(.largeTitle.weight(.bold))
            Text("왼쪽에서 매출과 비용을 누르면 안으로 들어갑니다. 쪼갤수록 범위가 좁아집니다.")
                .foregroundStyle(.secondary)
        }
    }

    private var setupCard: some View {
        @Bindable var store = store
        return Card(title: "기본 설정") {
            Picker("업종", selection: $store.industry) {
                ForEach(Industry.all) { Text($0.name).tag($0) }
            }
            .onChange(of: store.industry) { _, _ in store.refreshEstimates() }

            LabeledContent("원하는 월급") {
                MoneyField(value: $store.targetMonthlyPay) { store.save() }
            }

            LabeledContent("지금 가져가는 것 같은 금액") {
                MoneyField(value: Binding(
                    get: { store.ownerGuessPay ?? 0 },
                    set: { store.ownerGuessPay = $0 == 0 ? nil : $0 }
                )) { store.save() }
            }
            Text("쪼개기 전에 먼저 감으로 적어두세요. 나중에 계산값과 비교합니다.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var resultCard: some View {
        let pay = store.ownerMonthlyPay
        let ratio = store.targetMonthlyPay > 0 ? pay / store.targetMonthlyPay : 0
        return Card(title: "이번 달") {
            Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 12) {
                GridRow {
                    Stat("매출", KRW.short(store.revenue.total))
                    Stat("비용", KRW.short(store.cost.total))
                    Stat("순이익", KRW.short(store.netProfit), tint: store.netProfit < 0 ? .red : nil)
                }
            }
            Divider()
            VStack(alignment: .leading, spacing: 4) {
                Text("사장님 월급")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(KRW.short(pay))
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(pay < 0 ? .red : .primary)
                    .monospacedDigit()
                if store.estimatedCount > 0 {
                    Text("범위 \(KRW.range(store.ownerPayRange)) · 추정 항목 \(store.estimatedCount)개")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: min(max(ratio, 0), 1))
                    .tint(ratio >= 1 ? .green : ratio >= 0.6 ? .orange : .red)
                Text("원하는 월급의 \(KRW.percent(ratio))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Divider()
            if let w = store.ownerHourlyWage {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("사장님 시급").font(.subheadline).foregroundStyle(.secondary)
                        Text(KRW.full(w))
                            .font(.title.weight(.semibold))
                            .foregroundStyle(w < BusinessStore.minimumWage ? .red : .primary)
                            .monospacedDigit()
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("최저임금").font(.subheadline).foregroundStyle(.secondary)
                        Text(KRW.full(BusinessStore.minimumWage))
                            .font(.title3)
                            .monospacedDigit()
                    }
                }
                Text("월 \(Int(store.ownerMonthlyHours))시간 기준 · 비용 › 사람 › 사장님 본인에서 바꿀 수 있어요")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("사장님 근무시간이 비어 있어 시급을 계산하지 못했어요.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var gapCard: some View {
        let guess = store.ownerGuessPay ?? 0
        let calc = store.ownerMonthlyPay
        let gap = guess - calc
        return Card(title: "감 vs 계산") {
            HStack(spacing: 24) {
                Stat("감으로는", KRW.short(guess))
                Stat("계산하면", KRW.short(calc))
                Stat("차이", KRW.short(gap), tint: abs(gap) > guess * 0.2 ? .red : .green)
            }
            Text(abs(gap) <= max(guess * 0.2, 100_000)
                 ? "거의 맞게 알고 계시네요."
                 : gap > 0 ? "생각보다 \(KRW.short(gap)) 적게 남습니다. 어디서 새는지 비용을 더 쪼개 보세요."
                           : "생각보다 \(KRW.short(-gap)) 더 남습니다. 빠뜨린 비용이 없는지 확인해 보세요.")
                .font(.callout)
        }
    }

    private var warningsCard: some View {
        let items = warnings
        return Group {
            if !items.isEmpty {
                Card(title: "짚고 넘어갈 것") {
                    ForEach(items, id: \.self) { w in
                        Label(w, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
    }

    private var warnings: [String] {
        var out: [String] = []
        if store.revenue.total == 0 { out.append("매출이 비어 있습니다. 카드단말기 숫자 그대로(부가세 포함) 넣으세요.") }
        if let o = store.ownerNode, o.total == 0 {
            out.append("사장님 인건비가 0원입니다. 알바를 쓰면 비용인데 본인이 하면 공짜로 계산되고 있어요.")
        }
        if let m = store.cost.children.first(where: { $0.name == "재료" }), m.total == 0 {
            out.append("재료비를 모르고 계십니다. 월급을 가장 크게 흔드는 숫자예요. 모르면 '모름'을 눌러 업종 평균으로 시작하세요.")
        }
        if let t = store.cost.children.first(where: { $0.name == "세금" }), t.total == 0, store.revenue.total > 0 {
            out.append("세금 적립이 0원입니다. 부가세 10%는 사장님 돈이 아니라 맡아둔 돈입니다.")
        }
        if store.cost.unclassified > 0 || store.cost.children.contains(where: { $0.unclassified > 0 }) {
            out.append("미분류 비용이 남아 있습니다. 설명 안 되는 지출이 곧 새는 곳입니다.")
        }
        if store.deliveryRevenue > 0,
           let fee = store.cost.find(where: { $0.name == "수수료" }), fee.total == 0 {
            out.append("배달 매출은 있는데 수수료가 0원입니다. 배달 한 건당 대략 25~35%가 빠져나갑니다.")
        }
        return out
    }

    private var whatIfCard: some View {
        let rev = store.revenue.total * (1 + revenueDelta / 100)
        let material = store.cost.children.first(where: { $0.name == "재료" })?.total ?? 0
        let newCost = store.cost.total - material + material * (1 + materialDelta / 100) + laborDelta
        let pay = rev - newCost + (store.ownerNode?.total ?? 0)
        let hourly = store.ownerMonthlyHours > 0 ? pay / store.ownerMonthlyHours : nil
        return Card(title: "손잡이 — 이러면 어떻게 될까") {
            VStack(alignment: .leading, spacing: 16) {
                SliderRow(title: "단가·매출", value: $revenueDelta, range: -20...30, unit: "%")
                SliderRow(title: "재료비", value: $materialDelta, range: -30...30, unit: "%")
                SliderRow(title: "인건비", value: $laborDelta, range: -2_000_000...2_000_000, step: 100_000, unit: "원", money: true)
            }
            Divider()
            HStack(spacing: 24) {
                Stat("사장님 월급", KRW.short(pay), tint: pay >= store.targetMonthlyPay ? .green : nil)
                if let h = hourly {
                    Stat("시급", KRW.full(h), tint: h >= BusinessStore.minimumWage ? .green : .red)
                }
            }
            if revenueDelta != 0 || materialDelta != 0 || laborDelta != 0 {
                Button("원래대로") { revenueDelta = 0; materialDelta = 0; laborDelta = 0 }
                    .font(.caption)
            }
        }
    }

    private var privacyNote: some View {
        Label("모든 숫자는 이 기기 안에만 저장됩니다. 서버로 보내지 않습니다.", systemImage: "lock")
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}

// MARK: - Small components

struct Card<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct Stat: View {
    let label: String
    let value: String
    var tint: Color? = nil

    init(_ label: String, _ value: String, tint: Color? = nil) {
        self.label = label; self.value = value; self.tint = tint
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint ?? .primary)
                .monospacedDigit()
        }
    }
}

struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double = 1
    let unit: String
    var money = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(money ? (value >= 0 ? "+" : "") + KRW.short(value)
                           : String(format: "%+.0f%@", value, unit))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Slider(value: $value, in: range, step: step)
        }
    }
}

/// Numeric field that accepts raw won and shows a 만원 hint.
struct MoneyField: View {
    @Binding var value: Double
    var onCommit: () -> Void = {}
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 8) {
            TextField("0", text: $text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(minWidth: 140)
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .onAppear { text = value == 0 ? "" : String(Int(value)) }
                .onChange(of: value) { _, v in
                    if !focused { text = v == 0 ? "" : String(Int(v)) }
                }
                .onChange(of: text) { _, t in
                    let digits = t.filter(\.isNumber)
                    if digits != t { text = digits }
                    value = Double(digits) ?? 0
                }
                .onSubmit { onCommit() }
                .onChange(of: focused) { _, f in if !f { onCommit() } }
            Text("원").foregroundStyle(.secondary)
            if value >= 10_000 {
                Text(KRW.short(value)).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
