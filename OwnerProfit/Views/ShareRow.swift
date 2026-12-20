import SwiftUI

/// 친구에게 소개하기 한 줄. 꼬리표(ct)로 보낸 링크에서 온 설치를 App Store Connect 가 센다 — 앱은 아무것도 보내지 않는다.
struct ShareRow: View {
    private static let url = URL(string: "https://apps.apple.com/app/id6843874174?pt=121139664&ct=ownerprofit-friend&mt=8")!

    var body: some View {
        ShareLink(item: Self.url) { Label("친구에게 소개하기", systemImage: "square.and.arrow.up") }
    }
}
