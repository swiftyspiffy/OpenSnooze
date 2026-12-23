import SwiftUI
import Charts

struct Signals: View {
    let traces: [Trace]
    let zone: String
    @Binding var signal: String
    @Binding var focus: Date?
    let short: Bool
    @AppStorage("comfortable") private var comfortable = false
    @Environment(\.strongContrast) private var strong

    var body: some View {
        let index = traces.firstIndex { $0.name == signal } ?? 0
        let trace = traces[index]
        VStack(alignment:.leading,spacing:14) {
            HStack {
                Text("Overnight signals").font(.headline)
                Spacer()
                Text("\(index+1) / \(traces.count)").font(.caption.monospacedDigit()).foregroundStyle(Color.detailText)
            }
            if traces.count > 1, let start = traces.compactMap({ $0.points.first?.time }).min(),
               let end = traces.compactMap({ $0.points.last?.time }).max(), end > start {
                NavigationLink {
                    SignalComparison(traces: traces, zone: zone, domain: start...end)
                } label: { Label("Compare overnight signals", systemImage: "chart.xyaxis.line") }
            }
            Picker("Signal", selection: Binding(get: { trace.name }, set: { signal = $0 })) {
                ForEach(traces) { item in Text(item.name.localizedLabel).tag(item.name) }
            }.pickerStyle(.menu).padding(.leading,-12)
            let nearest = focus.flatMap(trace.sample)
            let displayed = focus == nil ? trace.average : nearest?.value
            HStack(alignment:.firstTextBaseline) {
                Text(number(displayed))
                    .font(.system(.title,design:.rounded,weight:.semibold)).monospacedDigit()
                Text(trace.unit.localizedLabel).font(.subheadline).foregroundStyle(Color.detailText)
                Spacer()
                Text(focus.map { clock($0,zone) } ?? String(localized: "Sample mean")).font(.subheadline).foregroundStyle(Color.detailText)
            }
            if let first = trace.points.first, let last = trace.points.last {
                let groups = trace.segments
                Chart {
                    ForEach(groups.indices,id:\.self) { group in
                        let samples = groups[group]
                        ForEach(samples.indices,id:\.self) { i in
                            if samples.count == 1 {
                                PointMark(x:.value(String(localized: "Time"),samples[i].time),y:.value(trace.name.localizedLabel,samples[i].value))
                                    .foregroundStyle(Color.lagoon)
                            } else {
                                LineMark(x:.value(String(localized: "Time"),samples[i].time),y:.value(trace.name.localizedLabel,samples[i].value),
                                         series:.value(String(localized: "Run"),group))
                                    .foregroundStyle(Color.lagoon).lineStyle(StrokeStyle(lineWidth: strong ? 3.5 : 2,lineJoin:.round))
                            }
                        }
                    }
                    if let focus, focus >= first.time && focus <= last.time {
                        RuleMark(x:.value(String(localized: "Selected"),focus)).foregroundStyle(Color.chartRose).lineStyle(StrokeStyle(dash:[3,3]))
                    }
                    if let nearest {
                        PointMark(x:.value(String(localized: "Time"),nearest.time),y:.value(trace.name.localizedLabel,nearest.value))
                            .foregroundStyle(Color.chartIndigo).symbolSize(64)
                    }
                }
                .chartXScale(domain:first.time...max(first.time.addingTimeInterval(60),last.time))
                .chartYScale(domain:.automatic(includesZero:false))
                .chartXSelection(value: Binding(get: { focus }, set: { if let date = $0 { focus = date } }))
                .chartYAxis { readingAxis() }
                .chartXAxis { AxisMarks(values:.automatic(desiredCount: comfortable ? 2 : 4)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format:.dateTime.hour().minute()).foregroundStyle(Color.detailText)
                }}
                .environment(\.timeZone,TimeZone(identifier:zone) ?? .gmt)
                .frame(height: short ? 122 : (UIDevice.current.userInterfaceIdiom == .pad ? 228 : 175))
                .accessibilityLabel(trace.name.localizedLabel + String(localized: " in ") + trace.unit.localizedLabel)
                HStack {
                    Text(String(localized: "Low  ") + number(trace.points.map(\.value).min()))
                    Spacer()
                    Text(String(localized: "High  ") + number(trace.points.map(\.value).max()))
                }.font(.subheadline.weight(.medium).monospacedDigit())
                if focus != nil {
                    HStack {
                        Text(nearest == nil ? String(localized: "No nearby sample") : String(localized: "Selected time"))
                        Spacer()
                        Button("Clear") { focus = nil }.frame(minHeight: 40)
                    }.font(.subheadline)
                } else {
                    Text("Touch the chart to compare signals at that time. Times in \(zone).")
                        .font(.caption).foregroundStyle(Color.detailText)
                }
            }
        }.panel()
    }

    private func number(_ n: Double?) -> String {
        n?.formatted(.number.precision(.fractionLength(0...2))) ?? "—"
    }
}

private struct SignalComparison: View {
    let traces: [Trace]
    let zone: String
    let domain: ClosedRange<Date>
    @State private var focus: Date?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let focus {
                    Button(String(localized: "Clear ") + clock(focus, zone), systemImage: "xmark.circle.fill") { self.focus = nil }
                } else { Text("Slide across any graph to see the other readings at the same time.") }
                AlignedSignals(traces: traces, zone: zone, domain: domain,
                               focus: Binding(get: { focus }, set: { if let date = $0 { focus = date } }))
            }.padding()
        }.fitVerticalScroll().navigationTitle("Overnight signals")
    }
}

struct AlignedSignals: View {
    let traces: [Trace]
    let zone: String
    let domain: ClosedRange<Date>
    @Binding var focus: Date?
    @AppStorage("comfortable") private var comfortable = false
    @Environment(\.strongContrast) private var strong

    var body: some View {
        ForEach(traces) { trace in
            if !trace.points.isEmpty {
                let value = focus == nil ? trace.average : focus.flatMap(trace.sample)?.value
                let text = value?.formatted(.number.precision(.fractionLength(0...2))) ?? "—"
                LabeledContent(trace.name.localizedLabel, value: "\(text) \(trace.unit.localizedLabel)").font(.subheadline.bold()).monospacedDigit()
                Text(focus.map { clock($0, zone) } ?? String(localized: "Sample mean")).font(.caption).foregroundStyle(Color.detailText)
                let runs = trace.segments
                Chart {
                    ForEach(runs.indices, id: \.self) { i in
                        let points = runs[i]
                        ForEach(points.indices, id: \.self) { j in
                            if points.count == 1 {
                                PointMark(x: .value(String(localized: "Time"), points[j].time), y: .value(trace.name.localizedLabel, points[j].value))
                                    .foregroundStyle(Color.lagoon)
                            } else {
                                LineMark(x: .value(String(localized: "Time"), points[j].time), y: .value(trace.name.localizedLabel, points[j].value),
                                         series: .value(String(localized: "Interval"), i))
                                    .foregroundStyle(Color.lagoon).lineStyle(StrokeStyle(lineWidth: strong ? 3.5 : 2))
                            }
                        }
                    }
                    if let focus { RuleMark(x: .value(String(localized: "Selected"), focus)).foregroundStyle(Color.primary) }
                }
                .chartXScale(domain: domain, range: .plotDimension(startPadding: 0, endPadding: 0))
                .chartYScale(domain: .automatic(includesZero: false))
                .chartYAxis(.hidden)
                .chartXSelection(value: $focus)
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: comfortable ? 2 : 3)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.hour().minute()).foregroundStyle(Color.detailText)
                }}
                .environment(\.timeZone, TimeZone(identifier: zone) ?? .gmt)
                .frame(height: comfortable ? 128 : 92)
            }
        }
    }
}
