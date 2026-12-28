import SwiftUI

struct DeveloperSettings: View {
    @Environment(Library.self) private var library
    @Environment(AppSupport.self) private var support
    @State private var length = DeveloperLog.Length.short
    @State private var clearing = false
    private enum Preview: Identifiable {
        case splash, metrics
        var id: Self { self }
    }
    @State private var preview: Preview?
    @State private var reporting = false
    private let log = DeveloperLog.shared

    var body: some View {
        List {
            #if OVERNIGHT_TEST
            BatteryTestControls()
            #endif
            Section {
                TimelineView(.periodic(from: .now, by: 1)) { time in
                    recorder(at: time.date)
                }
                .listRowBackground(NightSky())
                if log.storageError {
                    Label("Some entries couldn’t be loaded or saved on this device.", systemImage: "exclamationmark.triangle")
                }
            } footer: {
                Text("Start recording, repeat the problem, then come back here. Recording stays on this device and stops automatically. It includes screens, times, connection steps, counts and errors. It leaves out readings, names, addresses and passwords.")
            }
            Section {
                NavigationLink {
                    DeveloperEntries(entries: log.recentEntries())
                } label: {
                    Label("Recent diagnostic steps", systemImage: "clock.arrow.circlepath")
                }
                if log.entries.isEmpty {
                    Button(role: .destructive) { clearing = true } label: {
                        Label("Clear developer logs", systemImage: "trash")
                    }
                }
            } footer: {
                Text("Up to 2,000 steps from the last two hours stay in memory until the app closes. Use timed recording to keep steps across launches.")
            }
            if !log.entries.isEmpty {
                Section {
                    NavigationLink {
                        DeveloperEntries(entries: log.entries)
                    } label: {
                        Label("View developer logs (\(log.entries.count))", systemImage: "list.bullet.rectangle")
                    }
                    Button { reporting = true } label: {
                        Label("Review & send developer logs", systemImage: "paperplane")
                    }
                    Button(role: .destructive) { clearing = true } label: {
                        Label("Clear developer logs", systemImage: "trash")
                    }
                } footer: {
                    Text(log.rolled
                        ? String(localized: "The oldest entries have rolled off. You can review the latest 2,000 before sending.")
                        : String(localized: "Keeps up to 2,000 steps, newest first. Nothing goes to opensnooze.app until you review and tap Send."))
                }
            }
            #if DEBUG
            Section {
                Button { preview = .splash } label: {
                    Label("Show splash screen", systemImage: "moon.stars.fill")
                }
                if let latest = WhatsNew.announcements.first, let release = WhatsNew(version: latest.id) {
                    WhatsNewButton(release: release, preview: true)
                }
                Button { preview = .metrics } label: {
                    Label("Preview sharing prompt", systemImage: "chart.bar.fill")
                }
                NavigationLink {
                    DeveloperReportCheck()
                } label: {
                    Label("Test a night across noon", systemImage: "sun.max")
                }
            } header: {
                Text("Try it out")
            } footer: {
                Text("You can review and send support requests from the splash screen. Previews leave your reports and sharing choices unchanged. Use the sample night to check scoring and try a wake-up notification.")
            }
            #endif
            if !HomeHub.shared.destinations.isEmpty {
                Section {
                    ForEach(HomeHub.shared.destinations) { destination in
                        if let settings = destination.settings {
                            NavigationLink {
                                HomeTestView(home: destination)
                            } label: {
                                Label(settings.label, systemImage: "house")
                            }
                        }
                    }
                } header: {
                    Text("Test smart home events")
                } footer: {
                    Text("Sending a test can run real automations. Review the event before sending.")
                }
            }
            Section("This device") {
                LabeledContent("OpenSnooze", value: "\(support.details.version) (\(support.details.build))")
                LabeledContent("System", value: support.details.system)
                LabeledContent("AirSense 11", value: library.airSense.waitingForNight ? String(localized: "Waiting for report") :
                    library.airSense.listening ? String(localized: "Listening") : String(localized: "Not listening"))
                LabeledContent("Nearby sync", value: library.nearby.enabled ? String(localized: "On") : String(localized: "Off"))
            }
        }
        .fitVerticalScroll()
        .navigationTitle("Troubleshooting")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Stop recording and erase developer logs from this device?",
                            isPresented: $clearing, titleVisibility: .visible) {
            Button("Stop and clear", role: .destructive) { log.clear() }
            Button("Cancel", role: .cancel) {}
        }
        .diagnosticSheet(isPresented: $reporting) {
            FeedbackView(kind: .problem, context: .init(screen: .about), support: support, developer: true)
        }
        .diagnosticCover(item: $preview) { page in
            NavigationStack {
                Group {
                    switch page {
                    case .splash:
                        Welcome(library: library, removing: .constant(false), preview: true)
                    case .metrics:
                        MetricsWelcome(preview: true)
                            .navigationTitle("Sharing prompt preview")
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { preview = nil } label: { Label("Close preview", systemImage: "xmark") }
                    }
                }
            }
            .preferredColorScheme(page == .splash ? .dark : nil)
        }
    }

    private func recorder(at now: Date) -> some View {
        let active = log.isRecording(at: now)
        return VStack(alignment: .leading, spacing: 14) {
            Label(active ? String(localized: "Recording details") : String(localized: "Detailed logging"), systemImage: active ? "record.circle.fill" : "waveform.path.ecg")
                .font(.title3.bold()).foregroundStyle(Color.seafoam)
            if active, let until = log.until {
                Text("Stops \(until.formatted(date: .abbreviated, time: .shortened))")
                    .font(.subheadline).foregroundStyle(.white)
            } else {
                Picker("Record for", selection: $length) {
                    ForEach(DeveloperLog.Length.allCases, id: \.self) { length in
                        Text(length.label).tag(length)
                    }
                }.pickerStyle(.segmented).environment(\.colorScheme, .dark)
            }
            Button {
                if active { log.stop() } else { log.start(length) }
            } label: {
                Label(active ? String(localized: "Stop recording") : String(localized: "Start recording"), systemImage: active ? "stop.fill" : "record.circle")
                    .font(.headline).frame(maxWidth: .infinity, minHeight: 32)
            }.primaryAction()
        }.padding(.vertical, 10)
    }
}

struct DeveloperEntries: View {
    let entries: [DeveloperEntry]
    var relative = false
    @State private var category = ""
    @State private var problemsOnly = false
    @State private var query = ""

    var body: some View {
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let operation = search.hasPrefix("#") ? Int(search.dropFirst()) : nil
        let filtered = entries.filter { entry in
            if problemsOnly && !entry.isProblem { return false }
            if !category.isEmpty && entry.step.category != category { return false }
            if let operation { return entry.operation == operation }
            if search.isEmpty { return true }
            let time = relative ? FeedbackDraft.elapsed(entry.at) : entry.at
            return "\(entry.step.localizedTitle) \(entry.summary) \(time)".localizedCaseInsensitiveContains(search)
        }
        List {
            Section {
                LabeledContent("Problems", value: String(entries.filter(\.isProblem).count))
                if let longest = entries.compactMap(\.elapsedMS).max() {
                    LabeledContent("Longest operation", value: String(localized: "\(longest) ms"))
                }
                Picker("Feature", selection: $category) {
                    Text("All features").tag("")
                    ForEach(Set(entries.map { $0.step.category }).sorted(), id: \.self) { Text($0).tag($0) }
                }
                Toggle("Problems only", isOn: $problemsOnly)
            } footer: {
                Text("Showing \(filtered.count) of \(entries.count) entries. Filters only change this view.")
            }
            Section(relative ? String(localized: "Newest first · elapsed time") : String(localized: "Newest first · UTC")) {
                ForEach(filtered.indices, id: \.self) { index in
                    let entry = filtered[index]
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            if entry.isProblem {
                                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color.chartAmber)
                                    .accessibilityLabel("Problem")
                            }
                            Text(entry.step.localizedTitle).font(.headline)
                        }
                        Text(entry.summary).font(.subheadline)
                        Text(relative ? FeedbackDraft.elapsed(entry.at) : entry.at).font(.footnote.monospacedDigit()).foregroundStyle(Color.detailText)
                    }.textSelection(.enabled).padding(.vertical, 3)
                }
            }
        }
        .navigationTitle("Developer logs")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: String(localized: "Find a step or error"))
    }
}

private struct DeveloperReportCheck: View {
    private let beforeMinutes = 330
    private let afterMinutes = 18
    private var totalMinutes: Int { beforeMinutes + afterMinutes }

    @State private var example: Archive?
    @State private var result: String?
    @State private var sending = false

    var body: some View {
        List {
            Section {
                LabeledContent("Before noon", value: Measure.usage.format(Double(beforeMinutes)))
                LabeledContent("After noon", value: String(localized: "\(afterMinutes) min"))
                Button { check() } label: { Label("Run report check", systemImage: "play.circle") }
            } header: {
                Text("Sample AirSense reports")
            } footer: {
                Text("Two example records should become one night with \(Measure.usage.format(Double(totalMinutes))) of therapy and one mask use. Nothing is saved to your history.")
            }
            if let example, let night = example.latestForAlert {
                let passed = isExpected(example)
                Section {
                    Label(passed ? String(localized: "Report check passed") : String(localized: "Check the result"), systemImage: passed ? "checkmark.circle.fill" : "exclamationmark.triangle")
                        .foregroundStyle(passed ? Color.lagoon : Color.chartAmber)
                    LabeledContent("Usage", value: Measure.usage.format(Double(night.minutes)))
                    NavigationLink { ScoreDetails(night: night, archive: example) } label: {
                        LabeledContent(ScoreSource.estimated.label, value: night.score.map { "\($0)/100" } ?? String(localized: "Unavailable"))
                    }
                }
                Section {
                    Button {
                        sending = true
                        Task {
                            var rule = AlertRule(.summary)
                            rule.timing = .ended
                            rule.fields.insert(.score)
                            let sent = await NotificationSettings.shared.test(rule.text(nights: [night]), sound: false, example: true)
                            result = sent ? String(localized: "Example scheduled. Check Notification Center.") : String(localized: "Couldn’t schedule the example. Check notification permissions.")
                            sending = false
                        }
                    } label: {
                        Label("Send example notification", systemImage: "bell")
                    }.disabled(sending)
                    if let result { Text(result) }
                } footer: {
                    Text("Sends one silent test to this device using only the sample readings.")
                }
            }
        }
        .navigationTitle("Test a night across noon").navigationBarTitleDisplayMode(.inline)
    }

    private func isExpected(_ report: Archive) -> Bool {
        guard report.nights.count == 1, let night = report.nights.first else { return false }
        return night.minutes == totalMinutes && night.pairs == 1 && night.score == 88
    }

    private func check() {
        let start = ContinuousClock.now
        let day = Day(local: .now, zone: .gmt).advanced(-1)
        let noon = day.value
        let before = Night(day: day.advanced(-1), minutes: beforeMinutes, ahi: 2, leak: 7.2, pairs: 1,
                           timeline: [.init(kind: .maskOn, time: noon.addingTimeInterval(-Double(beforeMinutes + 1) * 60)),
                                      .init(kind: .maskOff, time: noon.addingTimeInterval(-60))])
        let after = Night(day: day, minutes: afterMinutes, ahi: 8, leak: 7.2, pairs: 1,
                          timeline: [.init(kind: .maskOn, time: noon), .init(kind: .maskOff, time: noon.addingTimeInterval(Double(afterMinutes) * 60))])
        let report = AirSenseSummary.nightly(Archive(source: AirSenseSummary.source, created: .now, zone: "GMT", nights: [before, after]))
        example = report
        result = nil
        DeveloperLog.shared.log(.selfTest, isExpected(report) ? .succeeded : .failed,
                                count: report.nights.count, since: start)
    }
}

extension View {
    func diagnosticSheet<Content: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil,
                                        @ViewBuilder content: @escaping () -> Content) -> some View {
        sheet(isPresented: isPresented, onDismiss: onDismiss) { content().recordingNotice() }
    }

    func diagnosticSheet<Item: Identifiable, Content: View>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil,
                                                           @ViewBuilder content: @escaping (Item) -> Content) -> some View {
        sheet(item: item, onDismiss: onDismiss) { content($0).recordingNotice() }
    }

    func diagnosticCover<Content: View>(isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) -> some View {
        fullScreenCover(isPresented: isPresented) { content().recordingNotice() }
    }

    func diagnosticCover<Item: Identifiable, Content: View>(item: Binding<Item?>, @ViewBuilder content: @escaping (Item) -> Content) -> some View {
        fullScreenCover(item: item) { content($0).recordingNotice() }
    }

    func recordingNotice() -> some View {
        safeAreaInset(edge: .top, spacing: 0) { RecordingNotice() }
    }
}

private struct RecordingNotice: View {
    private let log = DeveloperLog.shared

    var body: some View {
        if let until = log.until, log.isRecording() {
            HStack(spacing: 10) {
                Image(systemName: "record.circle.fill").foregroundStyle(Color.chartRose)
                Text("Diagnostic log").font(.subheadline.bold())
                Text(timerInterval: min(Date.now, until)...until, countsDown: true)
                    .monospacedDigit().font(.caption).lineLimit(1)
                Button("Stop") { log.stop() }
                    .buttonStyle(.bordered).frame(minHeight: 44)
                    .accessibilityLabel("Stop recording diagnostics")
            }
            .padding(.horizontal).background(.regularMaterial)
            .task(id: until) {
                try? await Task.sleep(for: .seconds(max(0, until.timeIntervalSinceNow)))
                if !Task.isCancelled, log.until == until, !log.isRecording() { log.stop() }
            }
        }
    }
}
