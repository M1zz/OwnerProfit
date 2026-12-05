import SwiftUI

@main
struct OwnerProfitApp: App {
    @State private var store = BusinessStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }
}
