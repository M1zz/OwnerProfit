//
//  WageWidget.swift
//
//  홈 · 잠금 화면: 이번 달 사장님 시급과 월급. 무료. 앱이 앱 그룹에 적어 둔 WidgetRow 만 읽는다.
//

import SwiftUI
import WidgetKit

struct RowsEntry: TimelineEntry {
    let date: Date
    let rows: [WidgetRow]
}

struct RowsProvider: TimelineProvider {
    func placeholder(in context: Context) -> RowsEntry { RowsEntry(date: .now, rows: WidgetRow.load()) }

    func getSnapshot(in context: Context, completion: @escaping (RowsEntry) -> Void) {
        completion(placeholder(in: context))
    }

    /// 앱이 줄을 바꿀 때마다 직접 다시 그리게 하므로 정해진 때가 없다.
    func getTimeline(in context: Context, completion: @escaping (Timeline<RowsEntry>) -> Void) {
        completion(Timeline(entries: [placeholder(in: context)], policy: .never))
    }
}

struct RowsWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let rows: [WidgetRow]

    private var tint: Color {
        scheme == .dark ? Color(red: 0.298, green: 0.784, blue: 0.588) : Color(red: 0.071, green: 0.478, blue: 0.337)
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .containerBackground(.background, for: .widget)
    }

    @ViewBuilder private var content: some View {
        if let first = rows.first {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 0) {
                    Text(first.title).font(.headline).lineLimit(first.value.isEmpty ? 2 : 1).widgetAccentable()
                    Text(first.value.isEmpty ? first.detail : first.value).font(.caption).lineLimit(1)
                }
                .privacySensitive()
                .accessibilityElement(children: .combine)
            case .systemSmall:
                VStack(alignment: .leading, spacing: 4) {
                    label
                    Text(first.title).font(.headline).lineLimit(first.value.isEmpty ? 3 : 2).minimumScaleFactor(0.8)
                    if !first.value.isEmpty {
                        Text(first.value)
                            .font(.system(.title2, design: .rounded, weight: .bold))
                            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                    }
                    Spacer(minLength: 0)
                    Text(first.detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
                .accessibilityElement(children: .combine)
            default:
                VStack(alignment: .leading, spacing: 5) {
                    label
                    ForEach(rows.prefix(family == .systemLarge ? 7 : 3), id: \.id) { row in
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(row.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                                if !row.detail.isEmpty {
                                    Text(row.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                }
                            }
                            Spacer(minLength: 8)
                            Text(row.value)
                                .font(.system(.body, design: .rounded, weight: .bold))
                                .monospacedDigit().lineLimit(1).layoutPriority(1)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        } else {
            Text("아직 매출과 비용이 비어 있어요. 한 달 매출부터 적어 주세요.")
                .font(family == .accessoryRectangular ? .caption : .subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var label: some View {
        Text("이번 달")
            .font(.caption.weight(.semibold))
            .foregroundStyle(tint)
            .lineLimit(1)
            .widgetAccentable()
    }
}

@main
struct WageWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WageWidget", provider: RowsProvider()) { entry in
            RowsWidgetView(rows: entry.rows)
                .widgetURL(entry.rows.first.map { URL(string: "com.leeo.ownerprofit://widget/\($0.id)")! })
        }
        .configurationDisplayName("이번 달")
        .description("이번 달 사장님 월급과 시급을 알려 줍니다.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
