import SwiftUI

struct NightComparison: View {
    let archive: Archive
    @State var first: Night
    @State var second: Night
    @State private var exploring = false
    @Environment(\.timeZone) private var localTimeZone
    @State private var picking: Side?
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.dismiss) private var dismiss

    private enum Side: Identifiable {
        case first, second
        var id: Self { self }
    }

    private var trends: [Trend] {
        let choices: [Trend] = [.summary(.usage), .summary(.events), .summary(.leak), .totalLeak,
                                .summary(.mask), .sessions, .apnea, .hypopnea]
        return choices.filter { $0.value(first) != nil || $0.value(second) != nil }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let layout = proxy.foldLayout
                if let secondPane = layout.second {
                    // A side toolbar can leave different widths on either side.
                    // Identical progress values must still draw the same length.
                    let width = min(layout.first.width, secondPane.width)
                    comparisonPage(.first).frame(width: width).inPane(layout.first)
                    comparisonPage(.second).frame(width: width).inPane(secondPane)
                } else {
                    compactComparison.inPane(layout.first)
                }
            }
            .onPreferenceChange(ComparisonHeights.self) { rowHeights = $0 }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Compare nights").navigationBarTitleDisplayMode(.inline)
        .onAppear { DeveloperLog.shared.log(.compare, .ready) }
            .toolbar {
                if UIDevice.current.hasLargeDisplay && first.hasGraphs && second.hasGraphs {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Explore graphs", systemImage: "waveform.path.ecg.rectangle") { exploring = true }
                    }
                }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) }
            }
        }
        .diagnosticCover(isPresented: $exploring) {
            SignalExplorer(archive: archive, nights: [first, second], zone: localTimeZone.identifier).id(localTimeZone)
        }
        .diagnosticSheet(item: $picking) { side in
            NightPicker(title: String(localized: "Choose a night"), nights: archive.nights,
                        selected: side == .first ? first.day : second.day) { night in
                if side == .first {
                    if night.day == second.day { second = first }
                    first = night
                } else {
                    if night.day == first.day { first = second }
                    second = night
                }
            }
        }
    }

    private var compactComparison: some View {
        ScrollView {
            VStack(spacing: 18) {
                let pair = type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
                pair {
                    header(first, .first, .lagoon)
                    header(second, .second, .indigo)
                }
                VStack(spacing: 18) {
                    ForEach(trends) { trend in
                        let left = trend.value(first)
                        let right = trend.value(second)
                        let maxValue = max(left ?? 0, right ?? 0)
                        if trend != trends.first { Divider() }
                        VStack(spacing: 8) {
                            Text(trend.title).font(.headline)
                            pair {
                                reading(trend, night: first, maximum: maxValue, color: .lagoon)
                                reading(trend, night: second, maximum: maxValue, color: .indigo)
                            }
                            if let delta = trend.comparison(second, relativeTo: first) {
                                Text("\(second.day.short) · \(delta)").font(.subheadline.weight(.medium))
                                    .monospacedDigit().foregroundStyle(Color.detailText)
                            }
                        }
                    }
                }.panel()
                Text("Bars compare the two readings in each row. A dash means that reading wasn’t reported.")
                    .font(.footnote).foregroundStyle(Color.detailText)
            }.frame(maxWidth: 880).padding(.horizontal).frame(maxWidth: .infinity)
        }
        .fitVerticalScroll()
    }

    @State private var firstScroll = ScrollPosition(edge: .top)
    @State private var secondScroll = ScrollPosition(edge: .top)
    @State private var driving: Side?
    @State private var rowHeights: [Int: CGFloat] = [:]

    private func comparisonPage(_ side: Side) -> some View {
        let primary = side == .first
        let night = primary ? first : second
        let color: Color = primary ? .lagoon : .indigo
        return ScrollView {
            VStack(spacing: 14) {
                aligned(header(night, side, color), row: 0)
                ForEach(Array(trends.enumerated()), id: \.element) { index, trend in
                    let maximum = max(trend.value(first) ?? 0, trend.value(second) ?? 0)
                    aligned(VStack(spacing: 8) {
                        Text(trend.title).font(.headline)
                        reading(trend, night: night, maximum: maximum, color: color)
                        if !primary, let delta = trend.comparison(second, relativeTo: first) {
                            Text("\(second.day.short) · \(delta)")
                                .font(.subheadline.bold()).monospacedDigit()
                                .foregroundStyle(Color.lagoon)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Color.lagoon.opacity(0.10), in: .capsule)
                        }
                    }, row: index + 1).panel()
                }
                Text("Bars compare the two readings in each row. A dash means that reading wasn’t reported.")
                    .font(.footnote).foregroundStyle(Color.detailText)
            }.padding(12)
        }
        .scrollPosition(primary ? $firstScroll : $secondScroll)
        .onScrollPhaseChange { _, phase in
            if phase == .interacting { driving = side }
            if phase == .idle && driving == side { driving = nil }
        }
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            max(0, geometry.contentOffset.y + geometry.contentInsets.top)
        } action: { _, offset in
            guard driving == side else { return }
            if primary { secondScroll.scrollTo(y: offset) }
            else { firstScroll.scrollTo(y: offset) }
        }
    }

    // Measure before adding the shared minimum so the rows can also shrink
    // after switching dates, shrinking text, or rotating the fold.
    private func aligned(_ content: some View, row: Int) -> some View {
        content.fixedSize(horizontal: false, vertical: true)
            .background {
                GeometryReader { proxy in
                    Color.clear.preference(key: ComparisonHeights.self, value: [row: proxy.size.height])
                }
            }
            .frame(minHeight: rowHeights[row], alignment: .top)
    }

    private func reading(_ trend: Trend, night: Night, maximum: Double, color: Color) -> some View {
        let value = trend.value(night)
        return VStack(spacing: 8) {
            if type.isAccessibilitySize { Text(night.day.label).font(.subheadline) }
            Text(trend.format(value)).font(.body.monospacedDigit().bold())
            ProgressView(value: value ?? 0, total: maximum > 0 ? maximum : 1)
                .tint(color).opacity(value == nil ? 0 : 1).accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(night.day.label), \(trend.title)")
        .accessibilityValue(value == nil ? String(localized: "Unavailable") : trend.format(value))
    }

    private func header(_ night: Night, _ side: Side, _ color: Color) -> some View {
        Button { picking = side } label: {
            VStack(spacing: 10) {
                Label(night.day.label, systemImage: "calendar").font(.headline)
                if let score = night.score {
                    ScoreMoon(score: score, diameter: 72).padding(7)
                    Text("\(score) / 100").font(.title2.bold())
                    Text(night.scoreSource.label).font(.caption)
                } else {
                    Text("No score").font(.headline)
                }
                if let origin = night.displayOrigin ?? archive.device { Text(origin).font(.subheadline) }
                if night.provisional == true { Text("Partial report").font(.footnote.bold()) }
            }
            .frame(maxWidth: .infinity).padding(12).foregroundStyle(.white)
            .background { NightSky().overlay(color.opacity(0.22)) }
            .clipShape(.rect(cornerRadius: 20))
        }.buttonStyle(.plain).accessibilityHint("Choose a different night")
    }
}

private struct ComparisonHeights: PreferenceKey {
    static let defaultValue: [Int: CGFloat] = [:]
    static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) {
        value.merge(nextValue(), uniquingKeysWith: max)
    }
}
