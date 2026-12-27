import Charts
import SwiftUI

extension View {
    @ViewBuilder func inspectChart(tooltip: @escaping (Date) -> String, select: @escaping (Date) -> Void) -> some View {
        if UIDevice.current.hasLargeDisplay {
            modifier(ChartPointer(tooltip: tooltip, select: select))
        } else { self }
    }
}

private struct ChartPointer: ViewModifier {
    let tooltip: (Date) -> String
    let select: (Date) -> Void
    @State private var pointer: CGPoint?
    func body(content: Content) -> some View {
        content.chartOverlay { proxy in
            GeometryReader { geo in
                if let plot = proxy.plotFrame {
                    let rect = geo[plot]
                    let choose: (CGPoint) -> Void = { location in
                        let x = max(0, min(rect.width, location.x - rect.minX))
                        if let date: Date = proxy.value(atX: x) { select(date) }
                    }
                    Color.clear.contentShape(Rectangle())
                        .onContinuousHover { phase in
                            guard case .active(let point) = phase, rect.contains(point) else {
                                pointer = nil
                                return
                            }
                            pointer = point
                            choose(point)
                        }
                        .simultaneousGesture(SpatialTapGesture().onEnded { choose($0.location) })
                        .simultaneousGesture(DragGesture(minimumDistance: 8).onChanged { drag in
                            if abs(drag.translation.width) >= abs(drag.translation.height) { choose(drag.location) }
                        })
                    if let pointer, let date: Date = proxy.value(atX: pointer.x - rect.minX) {
                        let width = min(200, rect.width)
                        Text(tooltip(date)).font(.caption.monospacedDigit().bold()).lineLimit(2)
                            .multilineTextAlignment(.center).padding(6).frame(width: width)
                            .background(.regularMaterial, in: .rect(cornerRadius: 9))
                            .position(x: min(rect.maxX - width / 2, max(rect.minX + width / 2, pointer.x)),
                                      y: pointer.y > rect.midY ? rect.minY + 23 : rect.maxY - 23)
                            .allowsHitTesting(false)
                    }
                }
            }
        }
    }
}

extension Trace {
    func tooltip(_ date: Date, zone: String) -> String {
        guard let point = sample(at: date) else { return clock(date, zone, seconds: true) + " · —" }
        return clock(point.time, zone, seconds: true) + " · " + graphNumber(point.value) + " " + unit.localizedLabel
    }
}

private struct WheelZoom: UIGestureRecognizerRepresentable {
    let zoom: (Double) -> Void
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.allowedScrollTypesMask = [.continuous, .discrete]
        pan.allowedTouchTypes = []
        return pan
    }
    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        guard pan.state == .changed else { return }
        let dy = Double(pan.translation(in: pan.view).y)
        pan.setTranslation(.zero, in: pan.view)
        zoom(exp(min(1, max(-1, dy / 180))))
    }
}

struct SignalExplorer: View {
    let archive: Archive
    let nights: [Night]
    @Environment(\.dismiss) private var dismiss
    @Environment(Library.self) private var library
    @Environment(\.reportBook) private var book
    @State private var clockTime = false
    @State private var viewport: ClosedRange<Double>?
    @State private var selection: ClosedRange<Double>?
    @State private var cursor: Double?
    @State private var measuring = false
    @State private var expanded: String?
    @State private var event: Inspection?
    @State private var annotation: Inspection?
    @State private var pinch: ClosedRange<Double>?

    private struct Inspection: Identifiable {
        let index: Int
        let date: Date
        var moment: Moment?
        var id: Date { date }
    }

    private let elapsed: [GraphAxis]
    private let wall: [GraphAxis]
    private var axes: [GraphAxis] { clockTime ? wall : elapsed }

    init(archive: Archive, nights: [Night]) {
        self.archive = archive
        self.nights = nights
        elapsed = nights.map { GraphAxis($0, zone: archive.zone, clockTime: false) }
        wall = nights.map { GraphAxis($0, zone: archive.zone, clockTime: true) }
    }
    private var domain: ClosedRange<Double> {
        let bounds = axes.map(\.limits)
        return (bounds.map(\.lowerBound).min() ?? 0)...(bounds.map(\.upperBound).max() ?? 10)
    }
    private var shown: ClosedRange<Double> { viewport ?? domain }

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.width < 740
            VStack(spacing: 6) {
                controls
                if nights.count > 1 {
                    Picker("Compare nights", selection: $clockTime) {
                        Text("Elapsed time").tag(false)
                        Text("Clock time").tag(true)
                    }.pickerStyle(.segmented).frame(maxWidth: 340)
                }
                HStack(spacing: 0) {
                    Group {
                        if compact && nights.count > 1 && expanded == nil {
                            ScrollView { ForEach(nights.indices, id: \.self) { i in column(i, height: geo.size.height) } }
                        } else {
                            HStack(alignment: .top, spacing: 12) {
                                ForEach(nights.indices, id: \.self) { i in
                                    if expanded == nil || expanded?.hasPrefix("\(i):") == true {
                                        ScrollView { column(i, height: geo.size.height) }
                                    }
                                }
                            }
                        }
                    }.frame(maxWidth: .infinity)
                    .simultaneousGesture(MagnifyGesture()
                        .onChanged { value in
                            if pinch == nil { pinch = shown }
                            zoom(1 / max(0.01, value.magnification), from: pinch)
                        }
                        .onEnded { _ in pinch = nil })
                    if let event, !compact {
                        Divider()
                        inspector(event).frame(width: 263)
                    }
                }
                if let event, compact { inspector(event).frame(maxHeight: 195) }
            }.padding(10)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .onChange(of: clockTime) { reset() }
        .diagnosticSheet(item: $annotation) { item in
            BookmarkEditor(store: library.notebook, machine: (book ?? library.book).selected, day: nights[item.index].day,
                           time: item.date, zone: axes[item.index].zone)
        }
    }

    private func reset() {
        selection = nil
        cursor = nil
        viewport = nil
        event = nil
        pinch = nil
    }

    private func zoom(_ factor: Double, from range: ClosedRange<Double>? = nil) {
        let range = range ?? shown
        let center = cursor.flatMap { range.contains($0) ? $0 : nil } ?? (range.upperBound + range.lowerBound) / 2
        let length = (range.upperBound - range.lowerBound) * factor
        let fraction = (center - range.lowerBound) / (range.upperBound - range.lowerBound)
        viewport = GraphAxis.window(domain, center: center + (0.5 - fraction) * length, length: length)
    }

    private var controls: some View {
        HStack {
            ScrollView(.horizontal) {
                HStack(spacing: 18) {
                    Button("Zoom in", systemImage: "plus.magnifyingglass") { zoom(0.5) }
                    Button("Zoom out", systemImage: "minus.magnifyingglass") { zoom(2) }
                    Button("Range", systemImage: "selection.pin.in.out") {
                        measuring.toggle()
                        if !measuring { selection = nil }
                    }.labelStyle(.titleAndIcon).foregroundStyle(measuring ? Color.chartRose : Color.lagoon).accessibilityValue(measuring ? "On" : "Off")
                    if let selection {
                        Button("Zoom to selection", systemImage: "arrow.left.and.right") {
                            viewport = GraphAxis.window(domain, center: (selection.lowerBound + selection.upperBound) / 2,
                                                        length: selection.upperBound - selection.lowerBound)
                            self.selection = nil
                            measuring = false
                        }
                    }
                    Button("Reset", systemImage: "arrow.counterclockwise") { reset(); measuring = false }
                }.labelStyle(.iconOnly).padding(.horizontal).frame(minHeight: 42)
            }.scrollIndicators(.hidden)
            Button("Done") {
                if expanded != nil { expanded = nil } else { dismiss() }
            }.keyboardShortcut(.cancelAction)
        }.padding(.horizontal, 12).background(.regularMaterial, in: Capsule())
    }

    private func column(_ i: Int, height: CGFloat) -> some View {
        let night = nights[i]
        let axis = axes[i]
        let date = cursor.map(axis.date)
        let moments = night.timeline ?? []
        let traces = night.traces ?? []
        let flow = night.airflow ?? []
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(night.day.label).font(.headline)
                Spacer()
                Text(axis.zone).font(.caption).foregroundStyle(.secondary)
                if !archive.isSample {
                    Button("Add bookmark", systemImage: "bookmark") {
                        if let date { annotation = Inspection(index: i, date: date) }
                    }.disabled(date == nil || !axis.limits.contains(cursor ?? 0)).labelStyle(.iconOnly)
                }
            }
            if expanded == nil, !moments.isEmpty {
                Menu {
                    ForEach(moments.indices, id: \.self) { j in
                        let entry = moments[j]
                        Button(clock(entry.time, axis.zone, seconds: true) + "  " + entry.kind.title) { inspect(entry, i) }
                    }
                } label: { Label("Events", systemImage: "list.bullet") }
                GraphPlot(axis: axis, channel: .events(moments), shown: shown, cursor: cursor, selection: selection,
                          title: String(localized: "Events"), unit: "", height: 48, expand: nil)
                    .modifier(gestures(i, events: moments))
            }
            ForEach(traces.indices, id: \.self) { j in
                let trace = traces[j]
                graph(i, axis, key: "\(i):\(j)", channel: .trace(trace), title: trace.name.localizedLabel,
                      unit: trace.unit.localizedLabel, height: height)
            }
            if !flow.isEmpty {
                graph(i, axis, key: "\(i):flow", channel: .flow(flow), title: String(localized: "Recorded airflow"),
                      unit: "L/min", height: height)
            }
        }.padding(.horizontal, 6)
    }

    @ViewBuilder private func graph(_ i: Int, _ axis: GraphAxis, key: String, channel: GraphChannel, title: String,
                                    unit: String, height: CGFloat) -> some View {
        if expanded == nil || expanded == key {
            GraphPlot(axis: axis, channel: channel, shown: shown, cursor: cursor, selection: selection, title: title,
                      unit: unit, height: expanded == nil ? min(240, max(145, (height - 300) / 3 - 70)) : max(160, height - 235)) {
                expanded = expanded == nil ? key : nil
                event = nil
            }
            .modifier(gestures(i, events: []))
            .onPencilDoubleTap { _ in
                if let cursor, !archive.isSample, axis.limits.contains(cursor) {
                    annotation = Inspection(index: i, date: axis.date(cursor))
                }
            }
        }
    }

    private func gestures(_ i: Int, events: [Moment]) -> GraphGestures {
        GraphGestures(shown: shown, measure: measuring, move: { cursor = $0 }, range: { selection = $0 },
                      choose: { offset, tolerance in
            guard pinch == nil, !events.isEmpty else { return }
            let axis = axes[i]
            if let entry = events.min(by: { abs(axis.offset($0.time)-offset) < abs(axis.offset($1.time)-offset) }),
               abs(axis.offset(entry.time)-offset) <= tolerance { inspect(entry, i) }
        }, wheel: { zoom($0) })
    }

    private func inspect(_ moment: Moment, _ i: Int) {
        let offset = axes[i].offset(moment.time)
        event = Inspection(index: i, date: moment.time, moment: moment)
        cursor = offset
        selection = nil
        viewport = GraphAxis.window(domain, center: offset, length: 120)
    }

    private func inspector(_ item: Inspection) -> some View {
        let night = nights[item.index]
        let axis = axes[item.index]
        let x = axis.offset(item.date)
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(item.moment?.kind.title ?? "").font(.headline)
                    Spacer()
                    Button("Close", systemImage: "xmark.circle") { event = nil }.labelStyle(.iconOnly)
                }
                Text(night.day.label)
                Text(clock(item.date, axis.zone, seconds: true)).monospacedDigit()
                if let duration = item.moment?.seconds { Text("\(duration) seconds") }
                if let flows = night.airflow, flows.contains(where: { $0.start <= item.date && $0.end > item.date }) {
                    GraphPlot(axis: axis, channel: .flow(flows), shown: (x-15)...(x+15), cursor: x, selection: nil,
                              title: String(localized: "Recorded airflow"), unit: "L/min", height: 105, expand: nil)
                }
                MomentReadout(night: night, time: item.date, zone: axis.zone, stage: nil)
                if !archive.isSample {
                    Button("Add bookmark", systemImage: "bookmark") { annotation = item }
                }
            }.padding(.leading)
        }
    }
}

private struct GraphGestures: ViewModifier {
    let shown: ClosedRange<Double>
    let measure: Bool
    let move: (Double) -> Void
    let range: (ClosedRange<Double>) -> Void
    let choose: (Double, Double) -> Void
    let wheel: (Double) -> Void

    func body(content: Content) -> some View {
        content.overlayPreferenceValue(PlotBounds.self) { anchor in
            GeometryReader { geo in
                if let anchor {
                    let rect = geo[anchor]
                    let span = shown.upperBound - shown.lowerBound
                    let at: (CGFloat) -> Double = { x in shown.lowerBound + span * min(1, max(0, x / max(1, rect.width))) }
                    Color.clear.contentShape(Rectangle())
                        .onContinuousHover { if case .active(let p) = $0 { move(at(p.x)) } }
                        .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                            let a = at(drag.startLocation.x), b = at(drag.location.x)
                            move(b)
                            if measure { range(min(a,b)...max(a,b)) }
                        })
                        .simultaneousGesture(SpatialTapGesture().onEnded { tap in
                            if !measure { choose(at(tap.location.x), 14 * span / max(1, rect.width)) }
                        })
                        .gesture(WheelZoom(zoom: wheel))
                        .frame(width: rect.width, height: rect.height).position(x: rect.midX, y: rect.midY)
                }
            }
        }
    }
}

private struct PlotBounds: PreferenceKey {
    static var defaultValue: Anchor<CGRect>? { nil }
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = nextValue() ?? value }
}

private enum GraphChannel: Sendable {
    case events([Moment]), trace(Trace), flow([FlowRecording])

    func at(_ date: Date) -> String {
        switch self {
        case .trace(let trace): return trace.sample(at: date).map { graphNumber($0.value) } ?? "—"
        case .flow(let files): return files.lazy.compactMap { $0.reading(at: date) }.first.map(graphNumber) ?? "—"
        case .events(let events):
            return events.first { abs($0.time.timeIntervalSince(date)) < 0.5 }?.kind.title ?? ""
        }
    }

    func lines(in dates: ClosedRange<Date>) -> [[Trace.Point]] {
        switch self {
        case .trace(let trace): return trace.segments
        case .flow(let files): return files.map { $0.envelope(in: dates, bins: 1200) }
        case .events: return []
        }
    }

    func stats(in dates: ClosedRange<Date>) -> SampleStats {
        var stats = SampleStats()
        switch self {
        case .trace(let trace):
            for point in trace.points where dates.contains(point.time) { stats.add(point.value) }
        case .flow(let files):
            for file in files {
                for i in file.indices(in: dates) {
                    if i.isMultiple(of: 4096), Task.isCancelled { return stats }
                    stats.add(file.value(i))
                }
            }
        case .events(let events):
            for event in events where dates.contains(event.time) { stats.add(1) }
        }
        return stats
    }
}

private func graphNumber(_ value: Double) -> String {
    value.formatted(.number.precision(.fractionLength(0...2)))
}

private struct GraphPlot: View {
    let axis: GraphAxis
    let channel: GraphChannel
    let shown: ClosedRange<Double>
    let cursor: Double?
    let selection: ClosedRange<Double>?
    let title: String
    let unit: String
    let height: CGFloat
    let expand: (() -> Void)?
    @State private var lines: [[Trace.Point]] = []
    @State private var stats: SampleStats?
    @State private var bounds: ClosedRange<Double>?

    private func label(_ x: Double) -> String { clock(axis.date(x), axis.zone, seconds: true) }
    private var dates: ClosedRange<Date> { axis.date(shown.lowerBound)...axis.date(shown.upperBound) }
    private var selected: ClosedRange<Date>? { selection.map { axis.date($0.lowerBound)...axis.date($0.upperBound) } }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(title).font(.subheadline.bold())
                Spacer()
                if let cursor, shown.contains(cursor) {
                    Text(label(cursor) + "  " + channel.at(axis.date(cursor))).foregroundStyle(Color.lagoon)
                }
                Text(unit).foregroundStyle(.secondary)
                if let expand {
                    Button("Full screen", systemImage: "arrow.up.left.and.arrow.down.right", action: expand).labelStyle(.iconOnly)
                }
            }
            plot.frame(height: height).clipped().anchorPreference(key: PlotBounds.self, value: .bounds) { $0 }
            HStack {
                Text(label(shown.lowerBound))
                Spacer()
                if let bounds { Text(graphNumber(bounds.lowerBound) + " – " + graphNumber(bounds.upperBound) + " " + unit) }
                Spacer()
                Text(label(shown.upperBound))
            }.foregroundStyle(.secondary)
            if let selection {
                HStack {
                    Text(label(selection.lowerBound) + " – " + label(selection.upperBound))
                    Spacer()
                    if let stats {
                        Text(verbatim: "n = \(stats.count)")
                        if let mean = stats.average, !unit.isEmpty {
                            Text("Sample mean")
                            Text(graphNumber(mean) + "  [\(graphNumber(stats.low))…\(graphNumber(stats.high))]")
                        }
                    }
                }.foregroundStyle(Color.lagoon)
            }
        }
        .font(.caption.monospacedDigit()).padding(10).background(.background, in: .rect(cornerRadius: 14))
        .task(id: dates) {
            let range = dates
            let job = Task.detached(priority: .userInitiated) { [channel] in channel.lines(in: range) }
            let result = await withTaskCancellationHandler { await job.value } onCancel: { job.cancel() }
            guard !Task.isCancelled else { return }
            lines = result
            let values = result.flatMap { $0.filter { range.contains($0.time) }.map(\.value) }
            if let low = values.min(), let high = values.max() { bounds = low...high } else { bounds = nil }
        }
        .task(id: selected) {
            stats = nil
            guard let range = selected else { return }
            do { try await Task.sleep(for: .milliseconds(90)) } catch { return }
            let job = Task.detached(priority: .userInitiated) { [channel] in channel.stats(in: range) }
            let result = await withTaskCancellationHandler { await job.value } onCancel: { job.cancel() }
            if !Task.isCancelled { stats = result }
        }
    }

    private var plot: some View {
        Canvas { context, size in
            func x(_ offset: Double) -> CGFloat { (offset - shown.lowerBound) / (shown.upperBound - shown.lowerBound) * size.width }
            func vertical(_ offset: Double, _ color: Color, _ width: CGFloat) {
                let rect = CGRect(x: x(offset) - width / 2, y: 0, width: width, height: size.height)
                context.fill(Path(rect), with: .color(color))
            }
            for i in 0...4 {
                vertical(shown.lowerBound + (shown.upperBound - shown.lowerBound) * Double(i) / 4, .secondary.opacity(0.25), 1)
            }
            if let selection {
                let rect = CGRect(x: x(selection.lowerBound), y: 0, width: x(selection.upperBound)-x(selection.lowerBound), height: size.height)
                context.fill(Path(rect), with: .color(Color.lagoon.opacity(0.2)))
            }
            if case .events(let events) = channel {
                for event in events { vertical(axis.offset(event.time), event.kind.breathing ? .chartRose : .lagoon, 3) }
            }
            guard let bounds else {
                if let cursor { vertical(cursor, .primary, 1.5) }
                return
            }
            for line in lines {
                var path = Path()
                for (i, point) in line.enumerated() {
                    let scale = bounds.upperBound - bounds.lowerBound
                    let fraction = scale == 0 ? 0.5 : (point.value - bounds.lowerBound) / scale
                    let p = CGPoint(x: x(axis.offset(point.time)), y: 4 + (1 - fraction) * (size.height - 8))
                    if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                    if line.count == 1 {
                        context.fill(Path(ellipseIn: CGRect(x: p.x-2, y: p.y-2, width: 4, height: 4)), with: .color(.lagoon))
                    }
                }
                context.stroke(path, with: .color(.lagoon), lineWidth: 1.5)
            }
            if let cursor { vertical(cursor, .primary, 1.5) }
        }.background(Color.secondary.opacity(0.04))
    }
}
