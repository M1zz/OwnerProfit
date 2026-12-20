import SwiftUI
import UserNotifications

@main
struct OwnerProfitApp: App {
    @State private var store = BusinessStore.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // 매달 1일 점검 알림을 앱이 앞에 있어도 보인다 (→ Store/ComebackReminder.swift).
        UNUserNotificationCenter.current().delegate = ComebackReminderDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .task { await TipJar.shared.start() }
                .task { store.refreshWidget() }
                // 알림 본문의 사장님 몫을 지금 장부로 다시 쓴다.
                .onChange(of: scenePhase) { _, phase in
                    if phase == .background { ComebackReminder.refresh() }
                }
        }
    }
}
