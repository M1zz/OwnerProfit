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
    }

    // MARK: Sidebar

    private var sidebar: some View {
        List(selection: $selection) {
            Section {
                SummaryRow()
                    .tag(Selection.summary)
            }

            Section {
                OutlineGroup(store.revenue, children: \.outlineChildren) { node in
                    NodeRow(node: node)
                        .tag(Selection.node(node.id))
                }
            } header: {
                sectionHeader("매출", total: store.revenue.total, color: .green)
            }

            Section {
                OutlineGroup(store.cost, children: \.outlineChildren) { node in
                    NodeRow(node: node)
                        .tag(Selection.node(node.id))
                }
            } header: {
                sectionHeader("비용", total: store.cost.total, color: .orange)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("내 장사 점검")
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

    private func sectionHeader(_ title: String, total: Double, color: Color) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(KRW.short(total))
                .foregroundStyle(color)
                .monospacedDigit()
        }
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
            Text("사장님 월급")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(KRW.short(store.ownerMonthlyPay))
                .font(.title2.weight(.semibold))
                .foregroundStyle(store.ownerMonthlyPay >= 0 ? .primary : Color.red)
                .monospacedDigit()
            if let w = store.ownerHourlyWage {
                Text("시급 \(KRW.full(w))")
                    .font(.caption)
                    .foregroundStyle(w < BusinessStore.minimumWage ? .red : .secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct NodeRow: View {
    @Environment(BusinessStore.self) private var store
    let node: Node

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(node.name)
                    if node.isOwner {
                        Image(systemName: "person.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                if !node.isLeaf, node.unclassified > 0 {
                    Text("미분류 \(KRW.short(node.unclassified))")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(KRW.short(node.total))
                    .monospacedDigit()
                    .foregroundStyle(node.isEstimated ? .secondary : .primary)
                    .italic(node.isEstimated)
                let s = store.share(of: node)
                if s > 0, node.name != "매출", node.name != "비용" {
                    Text(KRW.percent(s))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            if node.isEstimated {
                Image(systemName: "questionmark.circle")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            } else if node.isLeaf && node.amount == 0 && node.estimate == nil {
                Circle().fill(.quaternary).frame(width: 6, height: 6)
            }
        }
    }
}
