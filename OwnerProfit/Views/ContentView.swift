import SwiftUI

enum Selection: Hashable {
    case summary
    case node(UUID)
}

struct ContentView: View {
    @Environment(BusinessStore.self) private var store
    @State private var selection: Selection? = .summary
    @State private var columns: NavigationSplitViewVisibility = .all
    @State private var showReset = false

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            sidebar
        } detail: {
            detail
        }
        .navigationSplitViewStyle(.balanced)
        #if DEBUG
        .onAppear(perform: applyScreenshotScene)
        #endif
    }

    #if DEBUG
    /// 스크린샷용 실행 인자 `-ScreenshotScene 목록` 또는 `-ScreenshotScene <항목 이름>` 으로 처음 화면을 고른다.
    private func applyScreenshotScene() {
        guard let scene = UserDefaults.standard.string(forKey: "ScreenshotScene") else { return }
        if scene == "목록" {
            selection = nil
        } else if let node = store.revenue.find(where: { $0.name == scene })
                    ?? store.cost.find(where: { $0.name == scene }) {
            selection = .node(node.id)
        }
    }
    #endif

    // MARK: Sidebar

    private var sidebar: some View {
        List(selection: $selection) {
            // 맨 위 줄(매출·비용)이 합계를 색으로 보여 주므로 머리글은 따로 두지 않는다.
            // 하위 항목이 있든 없든 모든 줄이 같은 모양(들여쓰기 + 오른쪽 화살표)이라
            // 어느 줄이나 누를 수 있다는 게 똑같이 보인다.
            // 월급·매출·비용을 한 덩어리로 붙여 섹션 사이 빈 공간을 없앤다.
            Section {
                SummaryRow()
                    .tag(Selection.summary)
                    .listRowBackground(rowBackground(.summary))
                ForEach(flattened(store.revenue) + flattened(store.cost), id: \.node.id) { item in
                    NodeRow(node: item.node, depth: item.depth)
                        .tag(Selection.node(item.node.id))
                        .listRowBackground(rowBackground(.node(item.node.id)))
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }
        }
        .listStyle(.sidebar)
        .listSectionSpacing(.compact)
        .environment(\.defaultMinListRowHeight, 36)
        .contentMargins(.top, 4, for: .scrollContent)
        .focusable(false)
        .navigationTitle("내 장사 점검")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(role: .destructive) { showReset = true } label: {
                        Label("처음부터 다시", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .confirmationDialog("입력한 숫자를 모두 지울까요?", isPresented: $showReset, titleVisibility: .visible) {
            Button("모두 지우기", role: .destructive) {
                store.reset()
                selection = .summary
            }
        }
    }

    /// 트리를 위에서 아래로 펼친 목록. depth 는 들여쓰기 단계.
    private func flattened(_ node: Node, depth: Int = 0) -> [(node: Node, depth: Int)] {
        [(node, depth)] + node.children.flatMap { flattened($0, depth: depth + 1) }
    }

    /// 선택된 줄은 옅은 강조색으로만 칠해서 회색 보조 글자도 그대로 읽히게 한다.
    private func rowBackground(_ item: Selection) -> some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(selection == item ? Color.accentColor.opacity(0.16) : Color.clear)
    }

    // MARK: Detail

    @ViewBuilder
    private var detail: some View {
        switch selection {
        case .node(let id):
            if store.node(id) != nil {
                NodeDetailView(nodeID: id, selection: $selection)
            } else {
                SummaryView()
            }
        default:
            SummaryView()
        }
    }
}

// MARK: - Rows

struct SummaryRow: View {
    @Environment(BusinessStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("한 달 사장님 월급")
                .foregroundStyle(Color.secondary)
            Text(KRW.short(store.ownerMonthlyPay))
                .font(.title.weight(.bold))
                .foregroundStyle(store.ownerMonthlyPay >= 0 ? Color.primary : Color.red)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let w = store.ownerHourlyWage {
                Text("시급 \(KRW.full(w))")
                    .foregroundStyle(w < BusinessStore.minimumWage ? Color.red : Color.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .trailing) { RowChevron() }
    }
}

/// 누르면 들어간다는 표시. 사이드바의 모든 줄에 똑같이 붙인다.
struct RowChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .imageScale(.small)
            .fontWeight(.semibold)
            .foregroundStyle(Color(.tertiaryLabel))
    }
}

struct NodeRow: View {
    @Environment(BusinessStore.self) private var store
    let node: Node
    var depth = 0

    private var isRoot: Bool { node.id == store.revenue.id || node.id == store.cost.id }

    private var stateColor: Color {
        switch node.fillState {
        case .empty: Color(.tertiaryLabel)
        case .estimated: .secondary
        case .filled: .green
        case .partial: .orange
        }
    }

    private var amountColor: Color {
        if isRoot { return node.kind == .revenue ? .green : .orange }
        return node.isEstimated ? .secondary : .primary
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            // 채움 상태: 빈 동그라미 → 반쯤 → 체크. 어디까지 적었는지 한눈에 보인다.
            Image(systemName: node.fillState.symbol)
                .foregroundStyle(stateColor)
                .accessibilityLabel(node.fillState.label)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    // 긴 이름은 자르지 않고 줄바꿈한다.
                    Text(node.name)
                        .fontWeight(isRoot ? .semibold : .regular)
                        .fixedSize(horizontal: false, vertical: true)
                    if node.isOwner {
                        Image(systemName: "person.fill")
                            .imageScale(.small)
                            .foregroundStyle(.secondary)
                    }
                }
                if !node.isLeaf, node.unclassified > 0 {
                    Text("모름 \(KRW.short(node.unclassified))")
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if isRoot, !node.children.isEmpty {
                    let done = node.children.filter { $0.fillState != .empty && $0.fillState != .partial }.count
                    Text("\(done)/\(node.children.count) 채움")
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            // 비율과 금액을 한 줄에 둬서 줄 높이를 줄인다.
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                // 비율은 큰 분류에만 붙여서, 좁은 사이드바에서도 하위 항목 이름이 줄바꿈되지 않게 한다.
                let s = store.share(of: node)
                if s > 0, depth == 1 {
                    Text(KRW.percent(s))
                        .foregroundStyle(.secondary)
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(KRW.short(node.total))
                        .monospacedDigit()
                        .fontWeight(isRoot ? .semibold : .regular)
                        .foregroundStyle(amountColor)
                        .italic(node.isEstimated)
                }
            }
            .lineLimit(1)
            .fixedSize()
            RowChevron()
        }
        .padding(.leading, CGFloat(depth) * 14)
        // 하위 단계로 갈수록 이름을 옅게 해서 큰 분류와 세부 항목이 구분되게 한다.
        .foregroundStyle(depth >= 2 ? Color.secondary : Color.primary)
    }
}
