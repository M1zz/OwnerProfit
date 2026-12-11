import SwiftUI

@main
struct OwnerProfitApp: App {
    @State private var store = BusinessStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }
}
