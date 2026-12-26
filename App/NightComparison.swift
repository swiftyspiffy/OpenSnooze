import SwiftUI

struct NightComparison: View {
    let archive: Archive
    @State var first: Night
    @State var second: Night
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
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Compare nights").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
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
