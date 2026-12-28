import Charts
import SwiftUI
import UniformTypeIdentifiers

struct CardImportView: View {
    let library: Library
    let received: (Archive) -> Void
    @State var prisma = false
    @State private var model: AirSenseCard.Model?
    @State private var dropped = false
    private var busy: Bool { dropped || file != nil }
    @AppStorage("card.zone") private var zone = TimeZone.current.identifier
    @State private var through = Day(local: .now).value
    @State private var picking = false
    @State private var file: URL?
    @State private var problem: String?

    var body: some View {
        let end = Day(local: through, zone: .gmt)
        Form {
            Section("Choose a machine") {
                ForEach(AirSenseCard.Model.allCases, id: \.self) { choice in
                    Button {
                        prisma = false
                        model = choice
                        problem = nil
                    } label: {
                        HStack(spacing: 16) {
                            MachineArt(model: choice.modelType).frame(width: 78, height: 54)
                            Text(verbatim: choice.rawValue).font(.headline)
                            Spacer()
                            Image(systemName: model == choice ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(model == choice ? Color.lagoon : .secondary)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 62).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(model == choice ? .isSelected : [])
                }
                Button {
                    model = nil
                    prisma = true
                    problem = nil
                } label: {
                    HStack(spacing: 16) {
                        MachineArt(model: Prisma.modelType).frame(width: 78,height:54)
                        Text("prisma SMART · SOFT").font(.headline)
                        Spacer()
                        Image(systemName: prisma ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(prisma ? Color.lagoon : .secondary)
                    }.frame(minHeight:62).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityAddTraits(prisma ? .isSelected : [])
            }
            Section {
                Picker("Time zone", selection: $zone) {
                    ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text($0) }
                }
                DatePicker("Through", selection: $through, in: ...Day(local: .now).advanced(1).value, displayedComponents: .date)
                    .environment(\.timeZone, .gmt)
                LabeledContent("From", value: end.advanced(-6).label)
            } footer: {
                Text("Choose the time zone used by the machine. Each week is grouped by the date the session started, with a noon cutoff.")
            }
            Section {
                Button { picking = true } label: {
                    if prisma { Label("Choose file or folder", systemImage: "sdcard") }
                    else { Label("Choose folder or ZIP", systemImage: "sdcard") }
                }
                if library.cardDrop != nil || library.cardURL != nil {
                    Button("Review import", systemImage: "square.and.arrow.down") {
                        if let url = library.cardURL { file = url } else { dropped = true }
                    }.primaryAction()
                }
                if busy { ProgressView() }
                if let problem { Text(problem).foregroundStyle(.secondary) }
            } footer: {
                if prisma {
                    Text("Choose the card folder, ZIP or statistic.psstat. All summaries and the selected week of recordings are imported.")
                } else {
                    Text("Select the AirSense DATALOG folder or a ZIP containing it. Usage and event rates are calculated from recorded airflow and event files. They may differ from the machine summary.")
                }
            }
            .disabled(model == nil && !prisma)
        }
        .disabled(busy)
        .onAppear { if model == nil && !prisma { model = library.cardModel } }
        .fileImporter(isPresented: $picking, allowedContentTypes: prisma ? [.folder,.data] : [.folder,.zip]) { result in
            do { file = try result.get() } catch {
                DeveloperLog.shared.log(.sd, .failure(error))
                problem = error.localizedDescription
            }
        }
        .task(id: busy) {
            guard busy else { return }
            defer { file = nil; dropped = false }
            guard let zone = TimeZone(identifier: zone) else { return }
            let model = model
            @Sendable func load(_ url: URL) throws -> Archive {
                if let model { return try AirSenseCard.read(url, model:model, zone:zone, through:end) }
                return try PrismaCard.read(url, zone:zone, through:end)
            }
            problem = nil
            let operation = DeveloperLog.shared.begin(.sd)
            let result: Result<Archive, Error>
            if let file {
                let job = Task.detached(priority: .userInitiated) {
                    try load(file)
                }
                result = await withTaskCancellationHandler { await job.result } onCancel: { job.cancel() }
            } else if let item = library.cardDrop {
                // Provider access expires when the completion handler returns.
                result = await withCheckedContinuation { continuation in
                    item.loadInPlaceFileRepresentation(forTypeIdentifier: UTType.folder.identifier) { url, _, error in
                        continuation.resume(returning: Result {
                            guard let url else { throw error ?? AirSenseCard.Problem.empty }
                            return try load(url)
                        })
                    }
                }
            } else { return }
            guard !Task.isCancelled else { DeveloperLog.shared.finish(operation, .cancelled); return }
            switch result {
            case .success(let archive):
                DeveloperLog.shared.finish(operation, .ready, count: archive.nights.count)
                received(archive)
            case .failure(let error):
                DeveloperLog.shared.finish(operation, .failure(error))
                problem = error.localizedDescription
            }
        }
    }
}

struct BreathReview: View {
    let night: Night
    let zone: String
    let recordings: [FlowRecording]
    @Binding var focus: Date?
    let notebook: NotebookStore
    let machine: UUID?
    @State private var seconds = 30
    @State private var marking = false

    private var index: Int {
        guard let focus else { return 0 }
        return recordings.firstIndex { $0.start <= focus && focus < $0.end } ?? 0
    }

    var body: some View {
        let flow = recordings[index]
        let length = flow.end.timeIntervalSince(flow.start)
        let events = (night.timeline ?? []).filter { $0.kind.breathing && $0.time >= flow.start && $0.time < flow.end }
        let offset = min(length, max(0, (focus ?? flow.start).timeIntervalSince(flow.start)))
        let sample = min(flow.count-1, Int(offset * Double(flow.hz)))
        let date = flow.start.addingTimeInterval(Double(sample) / Double(flow.hz))
        let left = max(0, min(length-Double(seconds), offset-Double(seconds)/2))
        let first = Int(left * Double(flow.hz))
        let last = min(flow.count, first + seconds * flow.hz)
        List {
            Section {
                Picker("Session", selection: Binding(get: { index }, set: { focus = recordings[$0].start })) {
                    ForEach(recordings.indices, id: \.self) { i in
                        Text(clock(recordings[i].start, zone) + " – " + clock(recordings[i].end, zone)).tag(i)
                    }
                }
                Picker("Recorded airflow", selection: $seconds) {
                    ForEach([10, 30, 60], id: \.self) { Text("\($0) seconds").tag($0) }
                }.pickerStyle(.segmented)
                Chart {
                    ForEach(first..<last, id: \.self) { i in
                        LineMark(x: .value("Time", flow.start.addingTimeInterval(Double(i) / Double(flow.hz))),
                                 y: .value(flow.unit, flow.value(i))).lineStyle(StrokeStyle(lineWidth: 1.4))
                            .foregroundStyle(Color.lagoon)
                    }
                    ForEach(events.indices, id: \.self) { i in
                        let event = events[i]
                        if (left...left + Double(seconds)).contains(event.time.timeIntervalSince(flow.start)) {
                            RuleMark(x: .value("Time", event.time)).foregroundStyle(Color.chartRose)
                        }
                    }
                    RuleMark(x: .value("Time", date)).foregroundStyle(Color.primary)
                }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.minute().second())
                }}
                .chartXSelection(value: Binding(get: { date }, set: { if let time = $0 { focus = time } }))
                .inspectChart(tooltip: { time in
                    clock(time, zone, seconds: true) + " · " + (flow.reading(at: time).map { $0.formatted(.number.precision(.fractionLength(1))) + " " + flow.unit } ?? "—")
                }) { focus = $0 }
                .environment(\.timeZone, TimeZone(identifier: zone) ?? .gmt)
                .frame(height: 210)
                LabeledContent(clock(date, zone, seconds: true), value: flow.value(sample).formatted(.number.precision(.fractionLength(1))) + " " + flow.unit)
                    .monospacedDigit()
                HStack {
                    Button("Previous", systemImage: "backward.fill") {
                        focus = flow.start.addingTimeInterval(max(0, offset-Double(seconds)/2))
                    }.disabled(first == 0 && sample == 0)
                    Slider(value: Binding(get: { offset }, set: { focus = flow.start.addingTimeInterval($0) }),
                           in: 0...max(0.001, length - 1 / Double(flow.hz)))
                        .accessibilityLabel("Recorded airflow")
                    Button("Next", systemImage: "forward.fill") {
                        focus = flow.start.addingTimeInterval(min(length - 1 / Double(flow.hz), offset + Double(seconds)/2))
                    }.disabled(sample == flow.count - 1)
                }.labelStyle(.iconOnly).buttonStyle(.borderless)
                Button("Add bookmark", systemImage: "bookmark") { marking = true }
            } footer: {
                Text(zone + " · \(flow.hz) Hz")
            }
            Section("Breathing") {
                if night.ahi == nil && events.isEmpty && night.metrics?.contains(where: { $0.name == "Recorded event index" }) != true { Text("No event file") }
                else if events.isEmpty { Text("No matches") }
                ForEach(events.indices, id: \.self) { i in
                    let event = events[i]
                    Button { focus = event.time } label: {
                        LabeledContent(event.kind.title, value: clock(event.time, zone, seconds: true))
                    }.tint(Color.chartRose)
                }
            }
        }
        .navigationTitle("Breath by breath")
        .onAppear { DeveloperLog.shared.log(.flow, .ready) }
        .navigationBarTitleDisplayMode(.inline)
        .diagnosticSheet(isPresented: $marking) {
            BookmarkEditor(store: notebook, machine: machine, day: night.day, time: date, zone: zone)
        }
    }
}
