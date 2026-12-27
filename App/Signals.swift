import SwiftUI
import Charts

struct Signals: View {
    let traces: [Trace]
    let zone: String
    @Binding var signal: String
    @Binding var focus: Date?
    let short: Bool
    @Environment(\.hingePartlyOpen) private var hinge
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
            if traces.count > 1 || hinge != nil, let start = traces.compactMap({ $0.points.first?.time }).min(),
               let end = traces.compactMap({ $0.points.last?.time }).max(), end > start {
                NavigationLink {
                    SignalComparison(traces: traces, zone: zone, domain: start...end, signal: $signal, focus: $focus)
                } label: {
                    Label(traces.count > 1 ? String(localized: "Compare overnight signals") : String(localized: "Overnight signals"),
                          systemImage: "chart.xyaxis.line")
                }
            }
            Picker("Signal", selection: Binding(get: { trace.name }, set: { signal = $0 })) {
                ForEach(traces) { item in Text(item.name.localizedLabel).tag(item.name) }
            }.pickerStyle(.menu).padding(.leading, ProcessInfo.processInfo.isMacCatalystApp ? 0 : -12)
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
                .inspectChart(tooltip: { trace.tooltip($0, zone: zone) }) { focus = $0 }
                .chartYAxis { readingAxis() }
                .chartXAxis { AxisMarks(values:.automatic(desiredCount: comfortable ? 2 : 4)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format:.dateTime.hour().minute()).foregroundStyle(Color.detailText)
                }}
                .environment(\.timeZone,TimeZone(identifier:zone) ?? .gmt)
                .frame(height: short ? 122 : (UIDevice.current.hasLargeDisplay ? 228 : 175))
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
    @Binding var signal: String
    @Binding var focus: Date?

    @State private var showAll = true

    private var selected: Trace? {
        traces.first { $0.name == signal && !$0.points.isEmpty } ?? traces.first { !$0.points.isEmpty }
    }

    private var scrubber: Binding<Double> {
        Binding(get: {
            min(max(0, (focus ?? domain.lowerBound).timeIntervalSince(domain.lowerBound)),
                domain.upperBound.timeIntervalSince(domain.lowerBound))
        }, set: { focus = domain.lowerBound.addingTimeInterval($0) })
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let selected {
                Picker("Signal", selection: Binding(get: { showAll ? nil : Optional(selected.name) }, set: { name in
                    showAll = name == nil
                    if let name { signal = name }
                })) {
                    Text("All").tag(String?.none)
                    ForEach(traces) { trace in
                        if !trace.points.isEmpty { Text(trace.name.localizedLabel).tag(Optional(trace.name)) }
                    }
                }.pickerStyle(.menu)
            }
            Slider(value: scrubber, in: 0...domain.upperBound.timeIntervalSince(domain.lowerBound)) {
                Text("Selected time")
            }.accessibilityValue(clock(focus ?? domain.lowerBound, zone, seconds: true))
            HStack {
                Text(clock(domain.lowerBound, zone))
                Spacer()
                Text(clock(domain.upperBound, zone))
            }.font(.caption.monospacedDigit()).foregroundStyle(Color.detailText)
            if let focus {
                AtTime(traces: traces, time: focus, zone: zone) { self.focus = nil }
            } else {
                Text("Slide across any graph to see the other readings at the same time.")
                    .font(.callout).foregroundStyle(Color.detailText)
            }
        }.padding()
    }

    var body: some View {
        GeometryReader { proxy in
            let layout = proxy.foldLayout
            let split = layout.second != nil
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !split {
                        if let focus {
                            Button(String(localized: "Clear ") + clock(focus, zone), systemImage: "xmark.circle.fill") { self.focus = nil }
                        } else { Text("Slide across any graph to see the other readings at the same time.") }
                    }
                    AlignedSignals(traces: split && !showAll ? selected.map { [$0] } ?? [] : traces,
                                   zone: zone, domain: domain,
                                   focus: Binding(get: { focus }, set: { if let date = $0 { focus = date } }),
                                   chartHeight: split && (!showAll || traces.count == 1) ? max(108, layout.first.height - 116) : nil)
                }.padding()
            }.fitVerticalScroll().inPane(layout.first)
            if let panel = layout.second {
                ScrollView { controls }.fitVerticalScroll().inPane(panel)
            }
        }.navigationTitle("Overnight signals").navigationBarTitleDisplayMode(.inline)
    }
}

struct AlignedSignals: View {
    let traces: [Trace]
    let zone: String
    let domain: ClosedRange<Date>
    @Binding var focus: Date?
    var chartHeight: CGFloat?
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
                .inspectChart(tooltip: { trace.tooltip($0, zone: zone) }) { focus = $0 }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: comfortable ? 2 : 3)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.hour().minute()).foregroundStyle(Color.detailText)
                }}
                .environment(\.timeZone, TimeZone(identifier: zone) ?? .gmt)
                .frame(height: chartHeight ?? (comfortable ? 128 : 92))
            }
        }
    }
}
