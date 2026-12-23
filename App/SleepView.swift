import SwiftUI
import HealthKit
import Charts

struct SleepLink: View {
    let night: Night
    let zone: String
    let window: SleepWindow
    @Environment(\.scenePhase) private var phase
    @State private var show = false
    @Binding var crosshair: Date?
    @Binding var focusedStage: String?
    private var currentStage: String? {
        guard let crosshair else { return nil }
        return segments.first { $0.stage != .therapy && $0.span.start <= crosshair && crosshair < $0.span.end }?.stage.localizedTitle
    }
    @State private var needsAccess = true
    @State private var readingID = UUID()
    @State private var sources: [String: [HKCategorySample]] = [:]
    @State private var chosen = ""
    @State private var loading = true
    @State private var failed = false

    private enum Stage: String, CaseIterable, Identifiable {
        case therapy = "Therapy", awake = "Awake", rem = "REM", core = "Core", deep = "Deep", unspecified = "Unspecified"
        var id: Self { self }
        var color: Color {
            switch self {
            case .therapy: .lagoon
            case .awake: .chartAmber
            case .rem: .cyan
            case .core: .blue
            case .deep: .chartIndigo
            case .unspecified: .detailText
            }
        }
        static func from(_ value: Int) -> Self? {
            switch HKCategoryValueSleepAnalysis(rawValue: value) {
            case .awake: .awake
            case .asleepREM: .rem
            case .asleepCore: .core
            case .asleepDeep: .deep
            case .asleepUnspecified: .unspecified
            default: nil
            }
        }
    }

    private struct Segment: Identifiable {
        var id: String { stage.rawValue + String(span.start.timeIntervalSinceReferenceDate) }
        let stage: Stage
        let span: DateInterval
    }

    private var segments: [Segment] {
        let samples = sources[chosen] ?? []
        return Stage.allCases.flatMap { stage in
            let intervals = stage == .therapy ? night.recordedIntervals : samples
                .filter { Stage.from($0.value) == stage }
                .map { DateInterval(start: $0.startDate, end: $0.endDate) }
            return window.merged(intervals).map { Segment(stage: stage, span: $0) }
        }
    }

    var body: some View {
        if HKHealthStore.isHealthDataAvailable() {
            Button { show = true } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Sleep Stages").font(.headline)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Color.lagoon)
                    }
                    Label {
                        Text("Apple Health").foregroundStyle(Color.detailText)
                    } icon: { Image(systemName: "heart.fill").foregroundStyle(Color.chartRose) }
                    .font(.subheadline)
                    if loading {
                        ProgressView("Reading sleep stages…")
                    } else if !sources.isEmpty {
                        preview
                    } else {
                        Text(needsAccess ? String(localized: "Tap to connect and see when you were asleep or awake.") : String(localized: "No stages available for this night. Tap for details."))
                            .font(.callout).foregroundStyle(Color.detailText)
                    }
                }.panel().contentShape(Rectangle())
            }
            .buttonStyle(.plain).multilineTextAlignment(.leading)
            .accessibilityHint("Compare sleep stages with therapy times.")
            .diagnosticSheet(isPresented: $show) { details }
            .onChange(of: currentStage, initial: true) { focusedStage = currentStage }
            .task(id: phase) {
                if phase == .active && !show { await read(request: false) }
            }
        }
    }

    @ViewBuilder private var preview: some View {
        let sleep = segments.filter { $0.stage != .therapy }
        let asleep = window.merged(sleep.filter { $0.stage != .awake }.map(\.span))
        let duration = asleep.reduce(0) { $0 + $1.duration }
        if duration > 0 {
            Text(Measure.usage.format(duration / 60) + String(localized: " asleep"))
                .font(.system(.title2, design: .rounded, weight: .bold))
        }
        if let start = sleep.map(\.span.start).min(), let end = sleep.map(\.span.end).max() {
            GeometryReader { proxy in
                let scale = proxy.size.width / end.timeIntervalSince(start)
                ZStack(alignment: .leading) {
                    Color.secondary.opacity(0.1)
                    ForEach(sleep) { part in
                        Rectangle().fill(part.stage.color)
                            .frame(width: part.span.duration * scale)
                            .offset(x: part.span.start.timeIntervalSince(start) * scale)
                    }
                    if let crosshair, crosshair >= start, crosshair <= end {
                        Capsule().fill(Color.primary).frame(width: 3).offset(x: crosshair.timeIntervalSince(start) * scale)
                    }
                }
            }
            .frame(height: 20).clipShape(.rect(cornerRadius: 6)).accessibilityHidden(true)
            HStack {
                Text(clock(start, zone))
                Spacer()
                Text(clock(end, zone))
            }.font(.caption.monospacedDigit()).foregroundStyle(Color.detailText)
            if let crosshair {
                Text(clock(crosshair, zone) + " · " + (currentStage ?? String(localized: "No stage recorded"))).font(.headline)
            }
            let stages = Stage.allCases.filter { stage in sleep.contains { $0.stage == stage } }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 95), alignment: .leading)], alignment: .leading, spacing: 8) {
                ForEach(stages) { stage in
                    let seconds = sleep.filter { $0.stage == stage }.reduce(0) { $0 + $1.span.duration }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Circle().fill(stage.color).frame(width: 9, height: 9)
                            Text(stage.localizedTitle).foregroundStyle(Color.detailText)
                        }
                        Text(Measure.usage.format(seconds / 60)).fontWeight(.semibold)
                    }.font(.subheadline)
                }
            }
        }
    }

    private var details: some View {
        NavigationStack {
            Group {
                if loading { ProgressView("Reading sleep stages…") }
                else if sources.isEmpty {
                    ContentUnavailableView {
                        Label("No sleep stages", systemImage: "bed.double")
                    } description: {
                        Text(failed ? String(localized: "Unable to read Apple Health. Check access and try again.") : String(localized: "No readings are available to this app for this night. Check sleep data and access in Health."))
                    } actions: {
                        if failed { ReportButton(screen: .sleep, issue: .sleep) }
                    }
                } else {
                    results
                }
            }.navigationTitle("Sleep Stages").navigationBarTitleDisplayMode(.inline)
                .helpTools(.sleep, issue: failed ? .sleep : nil, placement: .topBarLeading)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { show = false } } }
        }.task {
            if needsAccess || sources.isEmpty { await read(request: true) }
        }
    }

    private func read(request: Bool) async {
        let id = UUID()
        readingID = id
        let store = HKHealthStore()
        let type = HKCategoryType(.sleepAnalysis)
        loading = true
        failed = false
        defer { if readingID == id { loading = false } }
        do {
            if request {
                ActivityHistory.shared.log(.sleep, .requested)
                try await store.requestAuthorization(toShare: [], read: [type])
            } else {
                let status = try await store.statusForAuthorizationRequest(toShare: [], read: [type])
                guard !Task.isCancelled, readingID == id else { return }
                guard status == .unnecessary else {
                    sources = [:]
                    needsAccess = true
                    return
                }
            }
            let range = HKQuery.predicateForSamples(withStart: window.interval.start, end: window.interval.end)
            let query = HKSampleQueryDescriptor(predicates: [.categorySample(type: type, predicate: range)],
                                                sortDescriptors: [SortDescriptor(\.startDate)])
            let samples = try await query.result(for: store)
            guard !Task.isCancelled, readingID == id else { return }
            ActivityHistory.shared.log(.sleep, .succeeded)
            needsAccess = false
            sources = Dictionary(grouping: samples.filter {
                Stage.from($0.value) != nil && $0.endDate > $0.startDate &&
                $0.startDate < window.interval.end && $0.endDate > window.interval.start
            }) { $0.sourceRevision.source.bundleIdentifier }
            if sources[chosen] == nil {
                let coverage = sources.mapValues { samples in
                    let intervals = samples.filter { Stage.from($0.value) != .awake }
                        .map { DateInterval(start: $0.startDate, end: $0.endDate) }
                    return window.merged(intervals).reduce(0) { $0 + $1.duration }
                }
                chosen = coverage.keys.sorted().max { (coverage[$0] ?? 0) < (coverage[$1] ?? 0) } ?? ""
            }
        } catch {
            guard !Task.isCancelled, readingID == id else { return }
            sources = [:]
            failed = true
            ActivityHistory.shared.log(.sleep, .failed, issue: .sleep)
        }
    }

    private var results: some View {
        let list = segments
        let traces = night.traces ?? []
        let start = (list.map(\.span.start) + traces.compactMap { $0.points.first?.time }).min() ?? window.interval.start
        let end = (list.map(\.span.end) + traces.compactMap { $0.points.last?.time }).max() ?? window.interval.end
        let domain = start...max(end, start.addingTimeInterval(60))
        return List {
            Section(night.day.label) {
                Picker("Source", selection: $chosen) {
                    ForEach(sources.keys.sorted(), id: \.self) { id in
                        Text(sources[id]?.first?.sourceRevision.source.name ?? id).tag(id)
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    let cursor = Binding<Date?>(get: { crosshair }, set: { if let date = $0 { crosshair = date } })
                    if let crosshair {
                        let names = list.filter { $0.span.start <= crosshair && crosshair < $0.span.end }.map(\.stage.localizedTitle)
                        Button(clock(crosshair, zone) + " · " + (names.isEmpty ? String(localized: "No stage") : names.joined(separator: " · ")), systemImage: "xmark.circle.fill") {
                            self.crosshair = nil
                        }.font(.headline)
                    } else { Text("Slide across a graph to compare times.").font(.subheadline) }
                    Chart {
                        ForEach(list) { item in
                            RectangleMark(xStart: .value(String(localized: "Start"), item.span.start), xEnd: .value(String(localized: "End"), item.span.end),
                                          y: .value(String(localized: "Stage"), item.stage.localizedTitle), height: 16)
                                .foregroundStyle(item.stage.color).cornerRadius(3)
                        }
                        if let crosshair { RuleMark(x: .value(String(localized: "Time"), crosshair)).foregroundStyle(Color.primary) }
                    }
                    .chartXScale(domain: domain, range: .plotDimension(startPadding: 0, endPadding: 0))
                    .chartYAxis(.hidden)
                    .chartXSelection(value: cursor)
                    .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.hour().minute()).foregroundStyle(Color.detailText)
                    }}
                    .environment(\.timeZone, TimeZone(identifier: zone) ?? .gmt)
                    .frame(height: 165)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), alignment: .leading)]) {
                        ForEach(Stage.allCases.filter { stage in list.contains { $0.stage == stage } }) { stage in
                            Label(stage.localizedTitle, systemImage: "circle.fill").foregroundStyle(stage.color).font(.caption.bold())
                        }
                    }
                    if let crosshair { MomentReadout(night: night, time: crosshair, zone: zone, stage: nil, showSignals: false) }
                    AlignedSignals(traces: traces, zone: zone, domain: domain, focus: cursor)
                }.padding(.vertical, 6)
            }
            Section {
                ForEach(Stage.allCases) { stage in
                    let total = list.filter { $0.stage == stage }.reduce(0.0) { $0 + $1.span.duration }
                    if total > 0 {
                        LabeledContent(stage.localizedTitle, value: Measure.usage.format(total/60))
                    }
                }
            } footer: {
                Text("Noon to noon in \(zone). Therapy uses recorded intervals only. Sleep stages come from the selected Health source. In-bed samples are omitted because they can overlap other stages.")
            }
        }
        .fitVerticalScroll()
    }
}
