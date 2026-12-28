import SwiftUI
import Charts

struct GuideCaption: View {
    let guide: ChartGuide
    let reading: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Path { path in
                    path.move(to: CGPoint(x: 0, y: 4))
                    path.addLine(to: CGPoint(x: 23, y: 4))
                }.stroke(Color.chartIndigo, style: StrokeStyle(lineWidth: 2, dash: [5, 3]))
                    .frame(width: 23, height: 8).accessibilityHidden(true)
                Text(guide.title).font(.subheadline.weight(.semibold))
            }
            if let comparison = guide.comparison(for: reading) {
                Text(comparison).font(.callout.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let explanation = guide.explanation {
                Text(explanation).font(.callout).foregroundStyle(Color.detailText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let source = guide.source, let url = URL(string: source.rawValue) {
                Link(destination: url) {
                    Label("About this reference", systemImage: "arrow.up.right.square")
                        .font(.subheadline.weight(.medium)).frame(minHeight: 36)
                }
            }
        }
    }
}

func readingAxis() -> some AxisContent {
    AxisMarks { _ in
        AxisGridLine()
        AxisValueLabel().foregroundStyle(Color.detailText)
    }
}

func nightAxis(from first: Day, through last: Day, simple: Bool = false) -> some AxisContent {
    let middle = Day(local: first.value.addingTimeInterval(last.value.timeIntervalSince(first.value) / 2), zone: .gmt)
    return AxisMarks(values: simple ? [first.value, last.value] : [first.value, middle.value, last.value]) { tick in
        if let date = tick.as(Date.self) {
            let day = Day(local: date, zone: .gmt)
            AxisValueLabel(anchor: day == first ? .topLeading : (day == last ? .topTrailing : .top)) {
                Text(day.short).foregroundStyle(Color.detailText).fixedSize()
            }
        }
    }
}

struct GuideLines: ChartContent {
    let guide: ChartGuide
    var body: some ChartContent {
        ForEach(guide.lines, id: \.self) { level in
            RuleMark(y: .value(String(localized: "Reference"), level))
                .foregroundStyle(Color.chartIndigo)
                .lineStyle(StrokeStyle(lineWidth: 1.6, dash: [5, 3]))
                .accessibilityLabel(guide.title)
        }
    }
}

struct ChangeLabel: View {
    let trend: Trend
    let night: Night
    let previous: Night?

    var body: some View {
        if let previous, let change = trend.difference(night, from: previous) {
            Text(change).font(.subheadline.weight(.medium).monospacedDigit())
                .accessibilityLabel("Change since \(previous.day.label), \(change)")
        }
    }
}

private extension Trend {
    var accent: Color {
        switch self {
        case .summary(.usage): .lagoon
        case .summary(.events): .chartRose
        case .summary(.leak), .totalLeak, .lunaMeanLeak, .lunaHighLeak: .chartIndigo
        case .summary(.score): .lagoon
        default: .chartAmber
        }
    }

    var icon: String {
        switch self {
        case .summary(.usage): "clock.fill"
        case .summary(.events): "waveform.path.ecg"
        case .summary(.leak), .totalLeak, .lunaMeanLeak, .lunaHighLeak: "wind"
        case .lunaRespiratoryRate: "lungs.fill"
        case .lunaPressure: "gauge.with.dots.needle.50percent"
        case .summary(.mask): "facemask.fill"
        default: "moon.zzz.fill"
        }
    }

    var name: String {
        switch self {
        case .summary(.events): String(localized: "Events / hour")
        case .summary(.leak): String(localized: "Mask seal")
        default: title
        }
    }
}

private extension Trend {
    func labeledValue(for night: Night) -> String {
        let reading = value(night)
        let estimate = reading != nil && night.readingScope == .pdfChart
        return (estimate ? String(localized: "Est. ") : "") + format(reading)
    }
}

struct MetricDetails: View {
    let trend: Trend
    let night: Night
    let archive: Archive
    @State private var exploring = false
    @Environment(\.timeZone) private var zone
    private var isLeak: Bool { trend == .summary(.leak) || trend == .totalLeak || trend == .lunaMeanLeak }

    @ViewBuilder private var detail: some View {
        if trend == .summary(.events) || isLeak {
            let group: NightDetails.Group = isLeak ? .leak : .events
            let readings = NightDetails(night).sections.first { $0.group == group }?.items ?? []
            let events = isLeak ? [] : night.markedEvents
            let peak = isLeak ? night.peakLeak : nil
            if !readings.isEmpty || !events.isEmpty || peak != nil {
                VStack(alignment: .leading, spacing: 12) {
                    Text(group.localizedTitle).font(.headline)
                    ForEach(readings.indices, id: \.self) { i in
                        NightReadingRow(title: readings[i].name.localizedLabel, reading: readings[i])
                    }
                    if !events.isEmpty {
                        Text("Recorded event counts").font(.subheadline.bold())
                        ForEach(events, id: \.kind) { event in
                            LabeledContent(event.kind.title, value: "\(event.count)")
                        }
                        Button("Explore graphs", systemImage: "waveform.path.ecg") { exploring = true }
                    }
                    if let peak {
                        LabeledContent("Highest sample", value: trend.format(peak.point.value))
                        Button {
                            exploring = true
                        } label: {
                            Label(clock(peak.point.time, zone.identifier) + " · " + String(localized: "Explore graphs"),
                                  systemImage: "waveform.path.ecg")
                        }
                    }
                }
                .panel()
                .diagnosticSheet(isPresented: $exploring) {
                    SignalExplorer(archive: archive, nights: [night], zone: zone.identifier,
                                   focus: peak?.point.time, trace: peak?.index)
                }
            }
        }
    }

    var body: some View {
        let previous = archive.previousUse(before: night)
        let recent = archive.nights.last { $0.minutes > 0 && trend.value($0) != nil }
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Label(trend.name, systemImage: trend.icon).foregroundStyle(Color.seafoam).font(.headline)
                    Text(trend.labeledValue(for: night))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
                    Text(night.day.label + (night.provisional == true ? String(localized: " · Partial") : ""))
                    if let change = trend.difference(night, from: previous), let previous {
                        Text("\(change) since \(previous.day.short)").fontWeight(.semibold).foregroundStyle(Color.seafoam)
                    }
                }
                .padding(20).frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(.white).background { NightSky() }.clipShape(.rect(cornerRadius: 24))
                detail
                VStack(alignment: .leading, spacing: 14) {
                    Text("What it means").font(.headline)
                    Text(trend.explanation).fixedSize(horizontal: false, vertical: true)
                    Text("Talk to your doctor before making medical decisions or changing therapy.")
                        .font(.footnote).foregroundStyle(Color.detailText).fixedSize(horizontal: false, vertical: true)
                    if trend == .summary(.events), let value = night.ahi, value >= 0.1, value < 40 {
                        Text("That works out to about one event every \(Int((60 / value).rounded())) minutes on average. Events can happen close together.")
                            .font(.callout).foregroundStyle(Color.detailText).fixedSize(horizontal: false, vertical: true)
                    }
                    if let recent {
                        LabeledContent(String(localized: "Latest · ") + recent.day.short, value: trend.labeledValue(for: recent))
                    }
                    if let previous, trend.value(previous) != nil {
                        LabeledContent(String(localized: "Previous use · ") + previous.day.short, value: trend.labeledValue(for: previous))
                    }
                }.panel()
                MetricHistory(trend: trend, night: night, archive: archive)
            }.frame(maxWidth: 600).padding(.horizontal).frame(maxWidth: .infinity)
        }
        .fitVerticalScroll().background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(trend.name).navigationBarTitleDisplayMode(.inline).helpTools(.night, counting: .metricViews)
    }
}

private struct MetricHistory: View {
    let trend: Trend
    let night: Night
    let archive: Archive
    @State private var focus: Date?

    var body: some View {
        let nights = archive.period(ending: night.day, days: 14)
        let guide = ChartGuide(trend: trend, archive: archive, nights: nights)
        let usual = UsualRange(trend, before: night.day, in: archive.nights)
        let selected = focus.map { Day(local: $0, zone: .gmt) } ?? night.day
        let picked = nights.first { $0.day == selected }
        let reading = picked.flatMap(trend.value)
        VStack(alignment: .leading, spacing: 12) {
            Text("14 days ending \(night.day.short)").font(.headline)
            if nights.contains(where: { trend.value($0) != nil }) {
                LabeledContent(selected.label, value: picked.map(trend.labeledValue) ?? trend.format(nil))
                if nights.contains(where: { $0.readingScope == .pdfChart && trend.value($0) != nil }) {
                    Text("Values from PDF charts are estimates.").font(.footnote).foregroundStyle(Color.detailText)
                }
                Chart {
                    if let usual { PersonalBand(usual: usual, start: night.day.advanced(-13), end: night.day) }
                    ForEach(nights) { item in
                        if let value = trend.value(item) {
                            BarMark(x: .value(String(localized: "Night"), item.day.value, unit: .day, calendar: Day.calendar),
                                    y: .value(trend.unit, value))
                                .cornerRadius(4)
                                .foregroundStyle(trend.accent.opacity(item.day == selected ? 1 : 0.82))
                                .accessibilityLabel(item.day.label).accessibilityValue(trend.labeledValue(for: item))
                        }
                    }
                    if let guide { GuideLines(guide: guide) }
                    RuleMark(x: .value(String(localized: "Selected"), selected.value)).foregroundStyle(Color.primary)
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                }
                .chartXScale(domain: night.day.advanced(-13).value.addingTimeInterval(-43200)...night.day.value.addingTimeInterval(43199))
                .chartXSelection(value: $focus)
                .inspectChart(tooltip: { _ in selected.label + " · " + (picked.map(trend.labeledValue) ?? "—") }) { focus = $0 }
                .chartYAxis { readingAxis() }
                .chartXAxis { nightAxis(from: night.day.advanced(-13), through: night.day) }
                .environment(\.timeZone, .gmt).environment(\.calendar, Day.calendar)
                .frame(height: 160)
                Text(trend == .summary(.usage) ? String(localized: "Touch a date to see therapy minutes.") : String(localized: "Touch a date to see the reading."))
                    .font(.footnote).foregroundStyle(Color.detailText).fixedSize(horizontal: false, vertical: true)
                if let usual { RangeKey(usual: usual, trend: trend) }
                if let guide { GuideCaption(guide: guide, reading: reading) }
            } else {
                Text("No readings were recorded in these two weeks.").foregroundStyle(Color.detailText)
            }
        }.panel()
    }
}

struct ScoreDetails: View {
    let night: Night
    let archive: Archive
    private var estimated: Bool { night.scoreSource == .estimated || night.scoreSource == .micro || archive.isSample }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScoreCard(night: night, sample: archive.isSample)
                Text(night.day.label).font(.headline).padding(.horizontal, 5)
                if let score = night.travelPAP?.points(minutes: night.minutes) {
                    LightTripPoints(score: score).panel()
                } else if night.scoreSource == .micro, let score = TranscendLog.Score(night), score.total == night.score {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("How the points add up").font(.title3.bold())
                        ScoreSegments(points: [score.usage, score.events, score.sessions], microScore: score.total)
                        Text(verbatim: "\(score.points)/80  →  \(score.total)/100")
                            .font(.system(.title3, design: .rounded, weight: .bold))
                        Text("The Micro estimate scales 80 points to 100. Total leak includes mask vent flow and does not affect the score.")
                            .font(.callout).foregroundStyle(Color.detailText)
                    }.panel()
                    part(.summary(.usage), score.usage, 70, String(localized: "Under one hour earns 0. After that, divide the total minutes by 6 and round to the nearest point, up to 70."))
                    part(.summary(.events), score.events, 5, String(localized: "Under 7 events per hour earns 5 points. One point comes off at each step of 7, 10, 13, 16 and 19."))
                    part(.sessions, score.sessions, 5, String(localized: "One or two sessions earn 5 points. Three earn 4, four earn 3, five earn 1 and six or more earn 0."))
                    if let leak = Trend.totalLeak.value(night) {
                        NavigationLink {
                            MetricDetails(trend: .totalLeak, night: night, archive: archive)
                        } label: {
                            LabeledContent("Total leak", value: Trend.totalLeak.format(leak)).panel()
                        }
                    }
                } else if let usage = night.usagePoints, let seal = night.sealPoints, let events = night.eventPoints,
                   let mask = night.maskPoints, let score = night.score, usage + seal + events + mask == score {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("How the points add up").font(.title3.bold()).fixedSize(horizontal: false, vertical: true)
                        ScoreSegments(points: [usage, seal, events, mask])
                            .frame(maxWidth: .infinity)
                        Text("\(usage) + \(seal) + \(events) + \(mask) = \(score)")
                            .font(.system(.title3, design: .rounded, weight: .bold))
                        Text(estimated ? String(localized: "OpenSnooze calculates this score on your device from four readings. A score in another report may differ.") : String(localized: "These points came with your imported report."))
                            .font(.callout).foregroundStyle(Color.detailText).fixedSize(horizontal: false, vertical: true)
                    }.panel()
                    part(.summary(.usage), usage, 70, String(localized: "Under one hour earns 0. After that, divide the total minutes by 6 and round to the nearest point, up to 70."))
                    part(.summary(.leak), seal, 20, String(localized: "The 95th percentile leak earns 20 points below 17 L/min. Starting at 17, each 2 L/min band costs one point, down to 0 at 55."))
                    part(.summary(.events), events, 5, String(localized: "Under 7 events per hour earns 5 points. One point comes off at each step of 7, 10, 13, 16 and 19."))
                    part(.summary(.mask), mask, 5, String(localized: "One or two pairs earn 5 points. Three earn 4, four earn 3, five earn 1 and six or more earn 0."))
                } else {
                    Text(estimated ? String(localized: "OpenSnooze calculated this score. This report doesn’t include the individual points.") : String(localized: "This report includes the score without a complete breakdown.")).panel()
                }
                Text("These points describe machine use, not sleep quality. Talk to your doctor before making medical decisions or changing therapy.")
                    .font(.footnote).foregroundStyle(Color.detailText).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 5)
            }.frame(maxWidth: 600).padding(.horizontal).frame(maxWidth: .infinity)
        }
        .fitVerticalScroll().background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(estimated ? night.scoreSource.label : String(localized: "Nightly score"))
        .navigationBarTitleDisplayMode(.inline).helpTools(.night, counting: .scoreViews)
    }

    private func part(_ trend: Trend, _ points: Int, _ maximum: Int, _ rule: String) -> some View {
        NavigationLink {
            MetricDetails(trend: trend, night: night, archive: archive)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label { Text(trend.name).fixedSize(horizontal: false, vertical: true) } icon: {
                        Image(systemName: trend.icon).foregroundStyle(trend.accent)
                    }
                    Spacer()
                    Text("\(points)/\(maximum)").monospacedDigit()
                    Image(systemName: "chevron.right").font(.subheadline).foregroundStyle(Color.detailText)
                }.font(.headline)
                GeometryReader { proxy in
                    Capsule().fill(trend.accent.opacity(0.14))
                        .overlay(alignment: .leading) {
                            Capsule().fill(trend.accent.gradient)
                                .frame(width: proxy.size.width * CGFloat(points) / CGFloat(maximum))
                        }
                }.frame(height: 9).accessibilityHidden(true)
                Text(trend.labeledValue(for: night)).fontWeight(.medium)
                if estimated {
                    Text(night.minutes == 0 ? String(localized: "No use was recorded.") : rule)
                        .font(.callout).foregroundStyle(Color.detailText).fixedSize(horizontal: false, vertical: true)
                }
            }.multilineTextAlignment(.leading).panel().contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}
