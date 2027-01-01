import AppIntents
import SwiftUI

struct SummaryView: View {
    @Environment(BusinessStore.self) private var store
    @State private var revenueDelta: Double = 0     // percent
    @State private var materialDelta: Double = 0    // percent
    @State private var laborDelta: Double = 0       // KRW

    var body: some View {
        List {
            heroSection
            topAmountSection
            setupSection
            monthSection
            if store.ownerGuessPay != nil { gapSection }
            warningsSection
            whatIfSection
            shortcutsSection
        }
        .listStyle(.insetGrouped)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("점검 결과")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Sections

    private var shortcutsSection: some View {
        Section {
            ShortcutsLink()
                .frame(maxWidth: .infinity)
        } header: {
            Text("Siri와 단축어")
        } footer: {
            FooterText("“내 장사 점검 이번 달 내 시급” 하고 Siri에게 물어보세요. 매출과 비용도 말로 적을 수 있어요.")
        }
    }

    private var heroSection: some View {
        let pay = store.ownerMonthlyPay
        let ratio = store.targetMonthlyPay > 0 ? pay / store.targetMonthlyPay : 0
        return Section {
            VStack(alignment: .leading, spacing: 6) {
                // 좁은 화면에서도 잘리지 않고 줄바꿈된다.
                Text("당신의 장사, 지금 괜찮은가요?")
                    .font(.title2.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 10)
                Text("한 달 사장님 월급")
                    .foregroundStyle(.secondary)
                Text(KRW.short(pay))
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(pay < 0 ? .red : .primary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                ProgressView(value: min(max(ratio, 0), 1))
                    .tint(ratio >= 1 ? .green : ratio >= 0.6 ? .orange : .red)
                    .padding(.vertical, 6)
                Text("원하는 월급의 \(KRW.percent(ratio))")
                    .foregroundStyle(.secondary)
                if store.estimatedCount > 0 {
                    Text("범위 \(KRW.range(store.ownerPayRange)) · 추정 항목 \(store.estimatedCount)개")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 8)
        } footer: {
            FooterText("모든 금액은 한 달 기준입니다.")
        }
    }

    /// 전체 금액부터 먼저 적는 곳. 안을 쪼개는 건 그다음이다.
    private var topAmountSection: some View {
        let unknown = store.revenue.unclassified + store.cost.unclassified
        return Section {
            MoneyRow(title: String(localized: "한 달 매출"), value: Binding(
                get: { store.topAmount(store.revenue.id) },
                set: { store.setTopAmount(store.revenue.id, $0) }
            )) { store.refreshEstimates() }
            MoneyRow(title: String(localized: "한 달 비용"), value: Binding(
                get: { store.topAmount(store.cost.id) },
                set: { store.setTopAmount(store.cost.id, $0) }
            ))
            if store.cost.estimate != nil {
                ValueRow(String(localized: "아는 비용"), KRW.short(store.cost.childrenSum))
                ValueRow(String(localized: "모르는 비용"), KRW.short(store.cost.unclassified),
                         tint: store.cost.unclassified > 0 ? .orange : .secondary)
            }
        } header: {
            Text("먼저 전체 금액부터")
        } footer: {
            FooterText(unknown > 0
                ? String(localized: "전체에서 아직 설명되지 않은 금액이 '모르는 금액'입니다. 목록에서 매출과 비용을 눌러 안을 채우면 줄어듭니다.")
                : String(localized: "정확히 몰라도 감으로 먼저 적으세요. 그다음 목록에서 매출과 비용을 눌러 안을 쪼갭니다."))
        }
    }

    private var monthSection: some View {
        Section {
            ValueRow(String(localized: "매출"), KRW.short(store.revenue.total), tint: .green)
            ValueRow(String(localized: "비용"), KRW.short(store.cost.total), tint: .orange)
            ValueRow(String(localized: "순이익"), KRW.short(store.netProfit), tint: store.netProfit < 0 ? .red : nil)
            if let w = store.ownerHourlyWage {
                ValueRow(store.ownerLaborIsBooked ? String(localized: "사장님 인건비 (직접 적은 금액)") : String(localized: "사장님 인건비 (최저임금 기준)"),
                         KRW.short(store.ownerLaborCost), tint: .orange)
                ValueRow(String(localized: "인건비 빼고 남는 돈"), KRW.short(store.profitAfterOwnerLabor),
                         tint: store.profitAfterOwnerLabor < 0 ? .red : .green)
                ValueRow(String(localized: "사장님 시급"), KRW.full(w), tint: w < BusinessStore.minimumWage ? .red : nil)
                ValueRow(String(localized: "최저임금"), KRW.full(BusinessStore.minimumWage), tint: .secondary)
            }
        } header: {
            Text("이번 달")
        } footer: {
            if store.ownerHourlyWage != nil {
                FooterText(store.ownerLaborIsBooked
                    ? String(localized: "월 \(Int(store.ownerMonthlyHours))시간 기준. 인건비와 근무시간은 비용 › 사람 › 사장님 본인에서 바꿀 수 있어요.")
                    : String(localized: "사장님이 월 \(Int(store.ownerMonthlyHours))시간 일한 것을 최저임금으로만 쳐도 \(KRW.short(store.ownerLaborAtMinimumWage))입니다. 남는 돈이 이보다 적으면 사장님 노동이 공짜로 들어가고 있는 것입니다. 비용 › 사람 › 사장님 본인에서 바꿀 수 있어요."))
            } else {
                FooterText("사장님 근무시간이 비어 있어 시급을 계산하지 못했어요.")
            }
        }
    }

    private var setupSection: some View {
        @Bindable var store = store
        return Section {
            Picker("업종", selection: $store.industry) {
                ForEach(Industry.all) { Text($0.title).tag($0) }
            }
            .onChange(of: store.industry) { _, _ in store.refreshEstimates() }
            FooterText("업종에 따라 매출과 비용 안에 제안되는 항목이 달라집니다. 맞지 않는 제안은 무시하고 직접 추가하거나, 항목 이름을 바꾸거나 지워도 됩니다.")
                .foregroundStyle(.secondary)

            MoneyRow(title: String(localized: "원하는 월급"), value: $store.targetMonthlyPay) { store.save() }

            MoneyRow(title: String(localized: "지금 가져가는 것 같은 금액"), value: Binding(
                get: { store.ownerGuessPay ?? 0 },
                set: { store.ownerGuessPay = $0 == 0 ? nil : $0 }
            )) { store.save() }
        } header: {
            Text("기본 설정")
        } footer: {
            FooterText("쪼개기 전에 먼저 감으로 적어두세요. 나중에 계산값과 비교합니다.")
        }
    }

    private var gapSection: some View {
        let guess = store.ownerGuessPay ?? 0
        let calc = store.ownerMonthlyPay
        let gap = guess - calc
        let isClose = abs(gap) <= abs(calc) * 0.1
        return Section {
            ValueRow(String(localized: "감으로는"), KRW.short(guess))
            ValueRow(String(localized: "계산하면"), KRW.short(calc))
            ValueRow(String(localized: "차이"), KRW.short(gap), tint: isClose ? .green : .red)
        } header: {
            Text("감 vs 계산")
        } footer: {
            FooterText(isClose
                 ? String(localized: "거의 맞게 알고 계시네요.")
                 : gap > 0 ? String(localized: "생각보다 \(KRW.short(gap)) 적게 남습니다. 어디서 새는지 비용을 더 쪼개 보세요.")
                           : String(localized: "생각보다 \(KRW.short(-gap)) 더 남습니다. 빠뜨린 비용이 없는지 확인해 보세요."))
        }
    }

    @ViewBuilder
    private var warningsSection: some View {
        let items = warnings
        if !items.isEmpty {
            Section("짚고 넘어갈 것") {
                ForEach(items, id: \.self) { w in
                    Label {
                        Text(w).fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var warnings: [String] {
        var out: [String] = []
        if store.revenue.total == 0, let hint = store.industry.localizedRevenueHint {
            out.append(String(localized: "매출이 비어 있습니다. \(hint)"))
        } else if store.revenue.total == 0 { out.append(store.industry.vatExempt ? String(localized: "매출이 비어 있습니다. 카드단말기 숫자 그대로 넣으세요.") : String(localized: "매출이 비어 있습니다. 카드단말기 숫자 그대로(부가세 포함) 넣으세요.")) }
        if let o = store.ownerNode, o.total == 0 {
            out.append(String(localized: "사장님 인건비가 0원으로 잡혀 있습니다. 같은 시간을 알바가 했다면 최저임금으로만 쳐도 한 달 \(KRW.short(store.ownerLaborAtMinimumWage))입니다."))
        }
        if let m = store.cost.children.first(where: { $0.role == "재료" }), m.total == 0 {
            out.append(String(localized: "\(m.name) 비용을 모르고 계십니다. 월급을 가장 크게 흔드는 숫자예요. 모르면 '모름'을 눌러 업종 평균으로 시작하세요."))
        }
        if let t = store.cost.children.first(where: { $0.role == "세금" }), t.total == 0, store.revenue.total > 0 {
            out.append(store.industry.vatExempt
                ? String(localized: "세금 적립이 0원입니다. 종합소득세는 1년에 한 번 몰아서 나가니 매달 조금씩 떼어 두세요.")
                : String(localized: "세금 적립이 0원입니다. 부가세 10%는 사장님 돈이 아니라 맡아둔 돈입니다."))
        }
        if store.cost.unclassified > 0 || store.cost.children.contains(where: { $0.unclassified > 0 }) {
            out.append(String(localized: "모르는 비용이 남아 있습니다. 설명 안 되는 지출이 곧 새는 곳입니다."))
        }
        if store.deliveryRevenue > 0,
           let fee = store.cost.find(where: { $0.role == "수수료" }), fee.total == 0 {
            out.append(String(localized: "배달 매출은 있는데 수수료가 0원입니다. 배달 한 건당 대략 25~35%가 빠져나갑니다."))
        }
        return out
    }

    private var whatIfSection: some View {
        let rev = store.revenue.total * (1 + revenueDelta / 100)
        let materialNode = store.cost.children.first(where: { $0.role == "재료" })
        let material = materialNode?.total ?? 0
        let newCost = store.cost.total - material + material * (1 + materialDelta / 100) + laborDelta
        let pay = rev - newCost + (store.ownerNode?.total ?? 0)
        let hourly = store.ownerMonthlyHours > 0 ? pay / store.ownerMonthlyHours : nil
        return Section {
            SliderRow(title: String(localized: "단가·매출"), value: $revenueDelta, range: -20...30, unit: "%")
            SliderRow(title: materialNode?.name ?? L("재료"), value: $materialDelta, range: -30...30, unit: "%")
            SliderRow(title: String(localized: "인건비"), value: $laborDelta, range: -2_000_000...2_000_000, step: 100_000, unit: KRW.unit, money: true)
            ValueRow(String(localized: "사장님 월급"), KRW.short(pay), tint: pay >= store.targetMonthlyPay ? .green : nil)
            if let h = hourly {
                ValueRow(String(localized: "시급"), KRW.full(h), tint: h >= BusinessStore.minimumWage ? .green : .red)
            }
            if revenueDelta != 0 || materialDelta != 0 || laborDelta != 0 {
                Button("원래대로") { revenueDelta = 0; materialDelta = 0; laborDelta = 0 }
            }
        } header: {
            Text("이러면 어떻게 될까")
        } footer: {
            Label {
                FooterText("적은 숫자는 이 기기 안에만 저장됩니다. 개발자에게 보내지 않습니다.")
            } icon: {
                Image(systemName: "lock.fill")
            }
            .padding(.top, 12)
        }
    }
}

// MARK: - Small components

/// 섹션 아래 설명 글. 본문 크기를 유지하고 잘리지 않게 줄바꿈한다.
struct FooterText: View {
    let text: Text
    /// 글자 그대로 쓴 문구는 화면 언어로 옮겨 보인다.
    init(_ key: LocalizedStringKey) { text = Text(key) }
    /// 이미 옮긴 글(`String(localized:)` · 업종 안내 등).
    @_disfavoredOverload init(_ string: String) { text = Text(string) }

    var body: some View {
        text
            .font(.body)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// 이름표 왼쪽, 숫자 오른쪽인 기본 행. 숫자는 절대 잘리지 않고 이름표가 줄바꿈된다.
struct ValueRow: View {
    let label: String
    let value: String
    var tint: Color? = nil

    init(_ label: String, _ value: String, tint: Color? = nil) {
        self.label = label; self.value = value; self.tint = tint
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Text(value)
                .fontWeight(.medium)
                .foregroundStyle(tint ?? .primary)
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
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
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                Spacer(minLength: 12)
                Text(money ? (value >= 0 ? "+" : "") + KRW.short(value)
                           : String(format: "%+.0f%@", value, unit))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            Slider(value: $value, in: range, step: step)
        }
        .padding(.vertical, 4)
    }
}

/// 이름표 + 금액 입력 행. 만 원 단위 읽기는 이름표 아래에 붙인다.
struct MoneyRow: View {
    let title: String
    @Binding var value: Double
    var unit: String = KRW.unit
    var onCommit: () -> Void = {}

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .fixedSize(horizontal: false, vertical: true)
                if value >= 10_000 {
                    Text(KRW.short(value))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            MoneyField(value: $value, unit: unit, onCommit: onCommit)
        }
    }
}

/// 원 단위 금액 입력란. 치는 동안 천 단위 쉼표를 찍어 보여 준다.
struct MoneyField: View {
    @Binding var value: Double
    /// 숫자 뒤에 붙는 단위. 하루·1년·목돈으로 적는 항목은 단위가 달라진다.
    var unit: String = KRW.unit
    var onCommit: () -> Void = {}
    @State private var text = ""
    @FocusState private var focused: Bool
    /// 숫자만의 너비. 단위 길이(원 · KRW · KRW/day)와 상관없이 십억 단위까지 다 보이게 글자 크기를 따라 커진다.
    @ScaledMetric private var amountWidth = 124.0

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            TextField("0", text: $text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .focused($focused)
                .frame(width: min(amountWidth, 150))
                .toolbar {
                    // 숫자 키패드에는 닫는 키가 없다. 지금 적는 칸만 '완료' 를 단다.
                    if focused {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("완료") { focused = false }
                        }
                    }
                }
                .onAppear { text = KRW.grouped(value) }
                .onChange(of: value) { _, v in
                    if !focused { text = KRW.grouped(v) }
                }
                .onChange(of: text) { _, t in
                    // 숫자만 남기고(최대 13자리) 천 단위 쉼표를 다시 찍는다.
                    let digits = String(t.filter { $0.isASCII && $0.isNumber }.prefix(13))
                    let number = Double(digits) ?? 0
                    let formatted = KRW.grouped(number)
                    if formatted != t { text = formatted }
                    if number != value { value = number }
                }
                .onSubmit { onCommit() }
                .onChange(of: focused) { _, f in if !f { onCommit() } }
            Text(unit).foregroundStyle(.secondary).fixedSize()
        }
    }
}
