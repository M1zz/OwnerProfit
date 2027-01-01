import Foundation
import LeeoKit

/// LeeoKit 계약. 의견 · 리뷰 요청 · 사용 통계 · 크래시 진단 · 백업이 여기서 켜진다.
/// 매출과 비용은 보내지 않는다. 팁은 아무 기능도 열지 않으므로 앱은 무료다.
enum OwnerProfitSpec: LeeoAppSpec {
    static let appName = "내 장사 점검"
    static let developerEmail = "leeo@kakao.com"
    static let appGroups = ["group.com.leeo.ownerprofit"]
    /// "숫자는 이 기기 안에만" 이 이 앱의 약속이다. 백업도 기기 안에만 둔다.
    static let vaultUsesICloud = false

    static let feedback = LeeoFeedbackConfig(
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        appIdentifier: "com.leeo.ownerprofit"
    )

    private static let isKorean = Bundle.main.preferredLocalizations.first == "ko"
    static let legal = LeeoLegalConfig(
        privacyURL: URL(string: "https://m1zz.github.io/OwnerProfit/\(isKorean ? "" : "en/")privacy.html")!,
        supportURL: URL(string: "https://m1zz.github.io/OwnerProfit/\(isKorean ? "" : "en/")support.html")!,
        createsAccounts: false
    )

    static let monetization = LeeoMonetization.free
    static let analytics: any LeeoAnalytics = LeeoUsageAnalytics(spec: OwnerProfitSpec.self)

    static let capabilities = LeeoCapabilities(
        implemented: [.crashReporting, .analytics, .feedbackChannel, .policyLinks, .supportPage, .darkMode, .automatedTests],
        notApplicable: [.accountDeletion: "계정이 없다."]
    )

    /// 앞으로 만들 기능. id 는 바꾸지 않는다.
    static var roadmap: [LeeoRoadmapItem] {[
        .init(id: "industry.custom", status: .planned,
              title: String(localized: "업종 직접 만들기"),
              detail: String(localized: "목록에 없는 업종도 이름을 붙여 점검합니다.")),
    ]}
}
