import AppIntents

// Siri · 단축어. 화면의 '먼저 전체 금액부터' · '이번 달' 칸과 같은 계산을 그대로 부른다.

/// 이번 달 사장님 월급과 시급.
struct CheckThisMonthIntent: AppIntent {
    static var title: LocalizedStringResource = "이번 달 점검 결과"
    static var description = IntentDescription("이번 달 사장님 월급과 시급을 알려 줍니다.")

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let store = BusinessStore.shared
        let pay = store.ownerMonthlyPay
        return .result(value: Int(pay.rounded()), dialog: IntentDialog(stringLiteral: Self.summary(store)))
    }

    @MainActor
    static func summary(_ store: BusinessStore) -> String {
        if store.revenue.total == 0 && store.cost.total == 0 {
            return String(localized: "아직 매출과 비용이 비어 있어요. 한 달 매출부터 적어 주세요.")
        }
        var text = String(localized: "이번 달 사장님 월급은 \(KRW.short(store.ownerMonthlyPay))이에요.")
        if let w = store.ownerHourlyWage {
            text += " " + (w < BusinessStore.minimumWage
                ? String(localized: "시급으로는 \(KRW.full(w)), 최저임금보다 낮아요.")
                : String(localized: "시급으로는 \(KRW.full(w)), 최저임금보다 높아요."))
        }
        return text
    }
}

/// 한 달 매출 적기. 점검 결과의 '한 달 매출' 칸과 같다.
struct SetMonthlyRevenueIntent: AppIntent {
    static var title: LocalizedStringResource = "한 달 매출 적기"
    static var description = IntentDescription("한 달 매출을 적고, 바뀐 사장님 월급을 알려 줍니다.")

    @Parameter(title: "한 달 매출(원)", requestValueDialog: "한 달 매출이 얼마인가요?")
    var amount: Int

    static var parameterSummary: some ParameterSummary {
        Summary("한 달 매출을 \(\.$amount)원으로 적기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = BusinessStore.shared
        store.setTopAmount(store.revenue.id, Double(max(amount, 0)))
        store.refreshEstimates()
        let text = String(localized: "한 달 매출을 \(KRW.short(Double(amount)))으로 적었어요.") + " " + CheckThisMonthIntent.summary(store)
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}

/// 한 달 비용 적기. 점검 결과의 '한 달 비용' 칸과 같다.
struct SetMonthlyCostIntent: AppIntent {
    static var title: LocalizedStringResource = "한 달 비용 적기"
    static var description = IntentDescription("한 달 비용을 적고, 바뀐 사장님 월급을 알려 줍니다.")

    @Parameter(title: "한 달 비용(원)", requestValueDialog: "한 달 비용이 얼마인가요?")
    var amount: Int

    static var parameterSummary: some ParameterSummary {
        Summary("한 달 비용을 \(\.$amount)원으로 적기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = BusinessStore.shared
        store.setTopAmount(store.cost.id, Double(max(amount, 0)))
        let text = String(localized: "한 달 비용을 \(KRW.short(Double(amount)))으로 적었어요.") + " " + CheckThisMonthIntent.summary(store)
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}

struct OwnerProfitShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CheckThisMonthIntent(),
            phrases: [
                "\(.applicationName)에서 이번 달 점검",
                "\(.applicationName) 이번 달 내 시급",
                "\(.applicationName) 이번 달 내 월급",
                "\(.applicationName) 점검 결과 알려 줘",
            ],
            shortTitle: "이번 달 점검 결과",
            systemImageName: "wonsign.circle"
        )
        AppShortcut(
            intent: SetMonthlyRevenueIntent(),
            phrases: [
                "\(.applicationName)에 매출 적기",
                "\(.applicationName)에 한 달 매출 적어 줘",
            ],
            shortTitle: "한 달 매출 적기",
            systemImageName: "arrow.down.circle"
        )
        AppShortcut(
            intent: SetMonthlyCostIntent(),
            phrases: [
                "\(.applicationName)에 비용 적기",
                "\(.applicationName)에 한 달 비용 적어 줘",
            ],
            shortTitle: "한 달 비용 적기",
            systemImageName: "arrow.up.circle"
        )
    }
}
