import SwiftUI
import HealthKit
import Charts

struct SleepLink: View {
    static var available: Bool { !ProcessInfo.processInfo.isMacCatalystApp && HKHealthStore.isHealthDataAvailable() }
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

    fileprivate enum Stage: String, CaseIterable, Identifiable {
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
        if Self.available {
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
            if let coverage {
                LabeledContent("Asleep outside recorded therapy", value: Measure.usage.format(coverage.outside/60))
                    .font(.subheadline.bold())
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
                else { results }
            }.navigationTitle("Sleep Stages").navigationBarTitleDisplayMode(.inline)
                .helpTools(.sleep, issue: failed ? .sleep : nil, placement: .topBarLeading)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { show = false } } }
        }.task {
            if needsAccess || sources.isEmpty { await read(request: true) }
        }
    }

    private func read(request: Bool) async {
        let id = UUID()
        let operation = DeveloperLog.shared.begin(.sleep)
        var outcome = ActivityDetail.cancelled
        var issue: AppIssue?
        defer { DeveloperLog.shared.finish(operation, outcome, issue: issue) }
        readingID = id
        let store = HKHealthStore()
        let type = HKCategoryType(.sleepAnalysis)
        loading = true
        failed = false
        defer { if readingID == id { loading = false } }
        do {
            if request {
                DeveloperLog.shared.log(.sleepAccess, .requested, operation: operation)
                ActivityHistory.shared.log(.sleep, .requested)
                try await store.requestAuthorization(toShare: [], read: [type])
            } else {
                let status = try await store.statusForAuthorizationRequest(toShare: [], read: [type])
                guard !Task.isCancelled, readingID == id else { return }
                guard status == .unnecessary else {
                    sources = [:]
                    needsAccess = true
                    outcome = .deferred
                    return
                }
            }
            let range = HKQuery.predicateForSamples(withStart: window.interval.start, end: window.interval.end)
            let query = HKSampleQueryDescriptor(predicates: [.categorySample(type: type, predicate: range)],
                                                sortDescriptors: [SortDescriptor(\.startDate)])
            let samples = try await query.result(for: store)
            guard !Task.isCancelled, readingID == id else { return }
            outcome = .succeeded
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
            outcome = .failure(error)
            issue = .sleep
            ActivityHistory.shared.log(.sleep, .failed, issue: .sleep)
        }
    }

    private var coverage: SleepCoverage? {
        let asleep = segments.filter { $0.stage != .awake && $0.stage != .therapy }.map(\.span)
        return SleepCoverage(night: night, asleep: asleep, window: window)
    }

    private var results: some View {
        let list = segments
        let traces = night.traces ?? []
        let start = (list.map(\.span.start) + traces.compactMap { $0.points.first?.time }).min() ?? window.interval.start
        let end = (list.map(\.span.end) + traces.compactMap { $0.points.last?.time }).max() ?? window.interval.end
        let domain = start...max(end, start.addingTimeInterval(60))
        return List {
            Section(night.day.label) {
                if sources.isEmpty {
                    Text(failed ? String(localized: "Unable to read Apple Health. Check access and try again.") : String(localized: "No readings are available to this app for this night. Check sleep data and access in Health on this device."))
                    if failed { ReportButton(screen: .sleep, issue: .sleep) }
                } else {
                    Picker("Source", selection: $chosen) {
                        ForEach(sources.keys.sorted(), id: \.self) { id in
                            Text(sources[id]?.first?.sourceRevision.source.name ?? id).tag(id)
                        }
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
                    .inspectChart(tooltip: { clock($0, zone, seconds: true) }) { crosshair = $0 }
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
            if let coverage {
                Section("Recorded sleep") {
                    LabeledContent("During therapy", value: Measure.usage.format(coverage.during/60))
                    LabeledContent("Before therapy", value: Measure.usage.format(coverage.before/60))
                    LabeledContent("Between sessions", value: Measure.usage.format(coverage.between/60))
                    LabeledContent("After therapy", value: Measure.usage.format(coverage.after/60))
                }
            } else if !sources.isEmpty {
                Text("A complete session timeline and recorded sleep are needed to compare time outside therapy.")
            }
            Section {
                HealthPoints(type: .heartRate, domain: domain, zone: zone, focus: $crosshair)
                HealthPoints(type: .oxygenSaturation, domain: domain, zone: zone, focus: $crosshair)
            } footer: {
                Text("Optional Apple Health samples stay on this device. Dots show individual measurements. Gaps have no readings.")
            }
            Section {
                ForEach(Stage.allCases) { stage in
                    let total = list.filter { $0.stage == stage }.reduce(0.0) { $0 + $1.span.duration }
                    if total > 0 {
                        LabeledContent(stage.localizedTitle, value: Measure.usage.format(total/60))
                    }
                }
            } footer: {
                Text("Therapy uses recorded intervals only. Sleep stages come from the selected Health source. In-bed samples are omitted because they can overlap other stages.")
            }
        }
        .fitVerticalScroll()
    }
}

private struct HealthPoints: View {
    let type: HKQuantityTypeIdentifier
    let domain: ClosedRange<Date>
    let zone: String
    @Binding var focus: Date?
    @State private var samples = [String: [HKQuantitySample]]()
    @State private var selected = ""
    @State private var names = [String: String]()
    @State private var queried = false
    @State private var loading = false
    @State private var failed = false
    @AppStorage("health.pulse") private var pulse = false
    @AppStorage("health.oxygen") private var oxygen = false

    private var enabled: Binding<Bool> { type == .heartRate ? $pulse : $oxygen }
    private var title: String { type == .heartRate ? String(localized: "Heart rate") : String(localized: "Blood oxygen") }
    private var unit: HKUnit { type == .heartRate ? HKUnit.count().unitDivided(by: .minute()) : .percent() }
    private var suffix: String { type == .heartRate ? "bpm" : "%" }
    private func value(_ sample: HKQuantitySample) -> Double {
        sample.quantity.doubleValue(for: unit) * (type == .heartRate ? 1 : 100)
    }

    var body: some View {
        Toggle(title, isOn: enabled)
            .task(id: enabled.wrappedValue ? domain : nil) {
                samples = [:]
                selected = ""
                names = [:]
                queried = false
                failed = false
                guard enabled.wrappedValue else { return }
                loading = true
                defer { if !Task.isCancelled { loading = false; queried = true } }
                let store = HKHealthStore()
                let quantity = HKQuantityType(type)
                // A completed Health query says nothing about permission or readings.
                // Do not include sample counts, values, devices, time bounds or sources.
                let operation = DeveloperLog.shared.begin(type == .heartRate ? .pulse : .oxygen)
                do {
                    try await store.requestAuthorization(toShare: [], read: [quantity])
                    DeveloperLog.shared.log(.sleepAccess, .ready, operation: operation)
                    let range = HKQuery.predicateForSamples(withStart: domain.lowerBound, end: domain.upperBound, options: .strictStartDate)
                    let query = HKSampleQueryDescriptor(predicates: [.quantitySample(type: quantity, predicate: range)],
                                                        sortDescriptors: [SortDescriptor(\.startDate)])
                    let result = try await query.result(for: store)
                    try Task.checkCancellation()
                    // Do not combine devices or count repeated imports twice.
                    samples = Dictionary(grouping: result) { $0.sourceRevision.source.bundleIdentifier }.mapValues { rows in
                        var seen = Set<Date>()
                        return rows.filter { seen.insert($0.startDate).inserted }
                    }
                    names = samples.mapValues { $0.first?.sourceRevision.source.name ?? "" }
                    selected = samples.keys.sorted().max { (samples[$0]?.count ?? 0) < (samples[$1]?.count ?? 0) } ?? ""
                    DeveloperLog.shared.finish(operation, .succeeded)
                } catch {
                    DeveloperLog.shared.finish(operation, Task.isCancelled ? .cancelled : .failure(error))
                    if !Task.isCancelled { failed = true }
                }
            }
        if enabled.wrappedValue {
            if loading { ProgressView() }
            else if let points = samples[selected], !points.isEmpty {
                Picker("Source", selection: $selected) {
                    ForEach(samples.keys.sorted(), id: \.self) { key in Text(names[key] ?? key).tag(key) }
                }
                Chart {
                    ForEach(points, id: \.uuid) { sample in
                        PointMark(x: .value("Time", sample.startDate), y: .value(suffix, value(sample)))
                            .symbolSize(12).foregroundStyle(type == .heartRate ? Color.chartRose : Color.lagoon)
                    }
                    if let focus { RuleMark(x: .value("Time", focus)).foregroundStyle(Color.primary) }
                }
                .chartXScale(domain: domain, range: .plotDimension(startPadding: 0, endPadding: 0))
                .chartXSelection(value: $focus)
                .inspectChart(tooltip: { clock($0, zone, seconds: true) }) { focus = $0 }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.hour().minute())
                }}
                .environment(\.timeZone, TimeZone(identifier: zone) ?? .gmt)
                .frame(height: 135)
                if points.count > 1 {
                    let gaps = zip(points, points.dropFirst()).map { $1.startDate.timeIntervalSince($0.startDate) }.sorted()
                    let gap = Duration.seconds(gaps[gaps.count/2]).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated))
                    LabeledContent("Median sample interval", value: gap).font(.caption)
                }
                if let focus, let closest = points.min(by: {
                    abs($0.startDate.timeIntervalSince(focus)) < abs($1.startDate.timeIntervalSince(focus))
                }), abs(closest.startDate.timeIntervalSince(focus)) <= 60 {
                    Text(clock(closest.startDate, zone) + " · " + value(closest).formatted(.number.precision(.fractionLength(0...1))) + " " + suffix)
                } else {
                    Text("\(points.count) samples · \(suffix)").font(.caption)
                }
            } else if queried {
                Text(failed ? String(localized: "Unable to read Apple Health. Check access and try again.") : String(localized: "No readings are available to this app for this night. Check sleep data and access in Health on this device."))
            }
        }
    }
}

/// Health data is queried only on request and is never written into the notebook.
struct RestReview: View {
    let store: NotebookStore
    let archive: Archive
    @State private var includeSleep = false
    @State private var loading = false
    @State private var failed = false
    @State private var sources = [String: String]()
    @State private var minutes = [String: [Day: Double]]()
    @State private var source = ""

    var body: some View {
        let data = RestComparison(book: store.book, archive: archive)
        List {
            Section {
                if data.rows.isEmpty {
                    Label("Rate your rest in a journal entry to start comparing nights.", systemImage: "book.closed")
                } else if SleepLink.available && !archive.isSample {
                    Toggle("Include Apple Health sleep", isOn: $includeSleep)
                    if includeSleep {
                        if loading { ProgressView("Reading sleep stages…") }
                        else if failed || sources.isEmpty { Text("No sleep readings available for these nights.") }
                        else {
                            Picker("Source", selection: $source) {
                                ForEach(sources.keys.sorted(), id: \.self) { key in
                                    Text(sources[key] ?? key).tag(key)
                                }
                            }
                        }
                    }
                }
            } footer: {
                Text("Compare averages by morning rating over the last 90 reporting dates. Only complete nights with a rating count. Differences don’t establish a cause.")
            }
            ForEach((1...5).reversed(), id: \.self) { rating in
                let rows = data.rows.filter { $0.rating == rating }
                if !rows.isEmpty {
                    Section {
                        RestAverages(nights: rows.map(\.night),
                                     sleep: includeSleep ? rows.compactMap { minutes[source]?[$0.id] } : [])
                        DisclosureGroup("Recorded nights") {
                            ForEach(rows) { row in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(row.id.label).font(.headline)
                                    LabeledContent("Usage", value: row.night.usageLabel)
                                    if let ahi = row.night.ahi {
                                        LabeledContent("Events per hour", value: Measure.events.format(ahi, showUnit: false))
                                    }
                                    if includeSleep, let value = minutes[source]?[row.id] {
                                        LabeledContent("Asleep", value: Measure.usage.format(value))
                                    }
                                }
                            }
                        }
                    } header: { Text("\(rating) / 5") }
                }
            }
        }
        .navigationTitle("Rest and therapy")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: includeSleep ? data.rows.map(\.id) : []) {
            minutes = [:]
            sources = [:]
            failed = false
            guard includeSleep, SleepLink.available, !archive.isSample else { return }
            await read(data.rows)
        }
    }

    private func read(_ rows: [RestComparison.Row]) async {
        let windows = rows.compactMap { $0.window?.interval }
        guard let start = windows.map(\.start).min(), let end = windows.map(\.end).max() else { return }
        loading = true
        defer { if !Task.isCancelled { loading = false } }
        let health = HKHealthStore()
        let type = HKCategoryType(.sleepAnalysis)
        do {
            try await health.requestAuthorization(toShare: [], read: [type])
            try Task.checkCancellation()
            let range = HKQuery.predicateForSamples(withStart: start, end: end)
            let query = HKSampleQueryDescriptor(predicates: [.categorySample(type: type, predicate: range)],
                                                sortDescriptors: [SortDescriptor(\.startDate)])
            let samples = try await query.result(for: health)
            try Task.checkCancellation()
            let groups = Dictionary(grouping: samples.filter { sample in
                guard let stage = SleepLink.Stage.from(sample.value) else { return false }
                return stage != .awake && sample.endDate > sample.startDate
            }) { $0.sourceRevision.source.bundleIdentifier }
            for (key, values) in groups {
                let intervals = values.map { DateInterval(start: $0.startDate, end: $0.endDate) }
                var totals = [Day: Double]()
                for row in rows { totals[row.id] = row.asleepMinutes(intervals) }
                if !totals.isEmpty {
                    sources[key] = values.first?.sourceRevision.source.name
                    minutes[key] = totals
                }
            }
            source = sources.keys.sorted().max { (minutes[$0]?.count ?? 0) < (minutes[$1]?.count ?? 0) } ?? ""
        } catch { if !Task.isCancelled { failed = true } }
    }
}
