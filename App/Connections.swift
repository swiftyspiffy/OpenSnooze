import SwiftUI

extension AirSenseReader {
    var latestSync: Date? {
        let recent = ActivityHistory.shared.records.first { $0.kind == .synced || ($0.kind == .recovered && $0.detail == .saved) }
        return [recent?.date, lastSync].compactMap { $0 }.max()
    }
}

struct ConnectionStatus: View {
    @Environment(\.walkthrough) private var guide

    let reader: AirSenseReader
    private let history = ActivityHistory.shared
    @AppStorage("session.minimum") private var minimum = 0
    @AppStorage(SessionTiming.graceKey) private var grace = SessionTiming.defaultGrace
    @State private var clearing = false
    @State private var filter = ActivityRecord.Filter.all
    @State private var bedside = false

    private var status: String {
        if reader.waitingForBluetooth { return String(localized: "Bluetooth is off") }
        switch reader.phase {
        case .reading: return String(localized: "Reading nights")
        case .connected:
            if reader.clock?.pausedAt != nil { return String(localized: "Therapy paused") }
            return reader.state.active == true ? String(localized: "Session active") : String(localized: "Connected")
        case .connecting, .verifying: return reader.listening ? String(localized: "Reconnecting") : String(localized: "Connecting")
        case .idle: return String(localized: "Disconnected")
        default: return String(localized: "Setting up")
        }
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("AirSense 11", systemImage: "antenna.radiowaves.left.and.right").foregroundStyle(Color.seafoam)
                    Text(status).font(.system(.title, design: .rounded, weight: .bold))
                    if let reason = reader.message { Text(reason) }
                    else if reader.phase == .idle { Text("Open AirSense 11 to connect or resume listening.") }
                    else if reader.listening { Text("Listening for session changes") }
                }.foregroundStyle(.white).padding(.vertical, 8).listRowBackground(NightSky())
                Button("Connect or recover nights", systemImage: "arrow.triangle.2.circlepath") { reader.library?.connection = .airSense }
                    .guideStep(guide == .missing, String(localized: "If Last sync is older than the night you need, start here."))
                if let library = reader.library {
                    DisclosureGroup("Using another machine?") {
                        AirMiniButton(library: library)
                        DreamStationButton(library: library)
                        TravelPAPButton(library: library)
                        PrismaButton(library: library)
                        LunaButtons(library: library)
                        MicroButton(library: library)
                        Button("HMS-CPAP") { library.connection = .hms }
                    }
                }
                Button("Bedside mode", systemImage: "bed.double.fill") { bedside = true }
                let records = history.records
                dated(String(localized: "Last contact"), reader.lastContact ?? records.first { $0.kind == .connected }?.date)
                dated(String(localized: "Last sync"), reader.latestSync)
                let count = records.filter { $0.kind == .reconnect && Date.now.timeIntervalSince($0.date) < 86400 }.count
                LabeledContent("Reconnects in 24 hours", value: String(count))
                let waiting = HomeHub.shared.destinations.reduce(0) { $0 + $1.queued }
                LabeledContent("Waiting to send", value: String(waiting))
            }
            LiveSection(reader: reader)
            Section {
                Picker("Confirm start after", selection: $minimum) {
                    Text("Immediately").tag(0)
                    Text("30 seconds").tag(30)
                    Text("1 minute").tag(60)
                    Text("5 minutes").tag(300)
                }
                Picker("Allow a break of", selection: $grace) {
                    Text("No delay").tag(0)
                    ForEach([1, 5, 10, 15, 30], id: \.self) { Text("\($0) min").tag(60 * $0) }
                }
            } header: { Text("Session timing") } footer: {
                Text("Resume before the break ends to continue the same session. The timer skips the break. Alerts and smart home routines wait for confirmation from the machine. Locking the screen can delay confirmation or skip a routine.")
            }
            Section {
                Picker("Filter", selection: $filter) {
                    Text("All").tag(ActivityRecord.Filter.all)
                    Text("Errors").tag(ActivityRecord.Filter.errors)
                    Text("Bluetooth").tag(ActivityRecord.Filter.bluetooth)
                    Text("Bedside mode").tag(ActivityRecord.Filter.bedside)
                    Text("Sync").tag(ActivityRecord.Filter.sync)
                    Text("Smart home").tag(ActivityRecord.Filter.home)
                }
                let filtered = history.records.filter(filter.includes)
                if history.records.isEmpty { Text("Connection, session and delivery events will appear here.") }
                else if filtered.isEmpty { Text("No matching activity").foregroundStyle(Color.detailText) }
                if history.storageError { Text("Couldn’t save activity on this device.") }
                ForEach(filtered) { record in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(record.title).font(.body.weight(.medium))
                        Text([record.diagnostic.summary, record.date.formatted(date: .abbreviated, time: .standard)]
                            .filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.footnote).foregroundStyle(Color.detailText)
                    }
                }
            } header: {
                HStack {
                    Text("Recent activity")
                    Spacer()
                    Button("Clear all") { clearing = true }.disabled(history.records.isEmpty)
                }
            } footer: { Text("Only the last 2,000 events are kept on this device. No addresses or readings.") }
        }
        .fitVerticalScroll()
        .helpTools(.airSense, issue: reader.issue, placement: .topBarLeading)
        .modifier(BedsidePresenter(reader: reader, presented: $bedside, available: !clearing, inConnection: true))
        .confirmationDialog("Clear activity history?", isPresented: $clearing, titleVisibility: .visible) {
            Button("Clear activity", role: .destructive) { history.clear() }
        }
    }

    private func dated(_ title: String, _ date: Date?) -> some View {
        LabeledContent(title, value: date?.formatted(date: .abbreviated, time: .shortened) ?? "—")
    }
}

struct LiveSection: View {
    @Bindable var reader: AirSenseReader
    var body: some View {
        Section {
            Toggle("Live readings", isOn: $reader.liveEnabled)
            if reader.liveEnabled {
                Toggle("Save overnight graphs", isOn: $reader.recordGraph)
                if reader.streamFailed { Text("This AirSense didn’t accept the live request. Session alerts still work.") }
                else if let sample = reader.live {
                    TimelineView(.periodic(from: .now, by: 5)) { clock in
                        if !sample.isFresh(at: clock.date) {
                            Label("Waiting for fresh readings", systemImage: "clock")
                        } else {
                            VStack(spacing: 12) {
                                value(String(localized: "Mask pressure"), sample.pressure, "cmH₂O")
                                value(String(localized: "Leak"), sample.leak, "L/min")
                                value(String(localized: "Breathing rate"), sample.rate, "/min")
                                value(String(localized: "Tidal volume"), sample.tidal, "mL")
                                value(String(localized: "Minute ventilation"), sample.ventilation, "L/min")
                                Text("Received \(sample.date.formatted(date: .omitted, time: .standard))").font(.caption)
                            }.monospacedDigit()
                        }
                    }
                } else { Text("Readings appear during therapy.").foregroundStyle(Color.detailText) }
            }
        } header: { Text("Live AirSense data") } footer: {
            Text("For reference only. Check your machine’s report. Live readings use more battery.")
            if reader.liveEnabled {
                Text("Graphs add about one sample per minute to reports and JSON exports. Sync before closing to avoid losing samples. Smart home sharing is separate.")
            }
        }
    }
    @ViewBuilder private func value(_ title: String, _ number: Double?, _ unit: String) -> some View {
        if let number { LabeledContent(title, value: number.formatted(.number.precision(.fractionLength(0...1))) + " " + unit) }
    }
}

struct MachinePicker: View {
    let machines: [MachineProfile]
    @Binding var selection: UUID?
    let title: LocalizedStringKey

    init(machines: [MachineProfile], selection: Binding<UUID?>, title: LocalizedStringKey = "Show nights from") {
        self.machines = machines
        _selection = selection
        self.title = title
    }

    init(library: Library) {
        self.init(machines: library.book.machines, selection: Binding(get: { library.book.selected }, set: { id in
            library.change { $0.selected = id }
        }))
    }

    var body: some View {
        if machines.count > 1 {
            Picker(title, selection: $selection) {
                Text("All machines").tag(nil as UUID?)
                ForEach(machines) { MachineBadge(machine: $0).tag(Optional($0.id)) }
            }
        }
    }
}

struct MachineSection: View {
    let library: Library
    @State private var editing: MachineProfile?
    @State private var removing: MachineProfile?
    @State private var styling: MachineProfile?
    @State private var name = ""
    var body: some View {
        Section {
            MachinePicker(library: library)
            if library.book.machines.count > 1 {
                NavigationLink {
                    MachineAreaEditor(library: library)
                } label: {
                    Label("Home and travel", systemImage: "map")
                }
            }
            ForEach(library.book.machines) { machine in
                Menu {
                    Button("Show only this machine") { library.change { $0.selected = machine.id } }
                    Button("Personalize", systemImage: "paintpalette") { styling = machine }
                    Button("Rename") { name = machine.name; editing = machine }
                    Button("Remove history", role: .destructive) { removing = machine }
                } label: {
                    HStack(spacing: 12) {
                        MachineArt(model: machine.modelType).frame(width: 56)
                        VStack(alignment: .leading, spacing: 4) {
                            MachineBadge(machine: machine).font(.headline)
                            Text("\(AirSenseSummary.nightly(machine.archive).nights.count) nights · \(machine.archive.zone)").font(.footnote).foregroundStyle(Color.detailText)
                        }
                    }
                }
            }
        } header: { Text("My machines") } footer: {
            Text("All machines combines nights by date. On the same date we add separate, timed sessions and weight AHI by duration. If times overlap or are missing, we show the longer report. Choose one machine to see its original readings, equipment and scores.")
        }
        .diagnosticSheet(item: $styling) { MachineStyleEditor(library: library, draft: $0) }
        .alert("Name this machine", isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } }), presenting: editing) { machine in
            TextField("Name", text: $name)
            Button("Save") { library.change { $0.rename(machine.id, to: name) } }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Remove this history?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), presenting: removing) { machine in
            Button("Remove", role: .destructive) { library.change { $0.remove(machine.id) } }
            Button("Cancel", role: .cancel) {}
        } message: { machine in
            Text("This deletes the equipment log and saved nights for \(machine.name) and clears waiting smart home updates. Removing AirSense history stops automatic saves. Other devices keep their copies. Removing the last machine also turns off nearby sync and clears the journal, reminders and shared views.")
        }
    }
}

struct PersonalSection: View {
    let library: Library
    @AppStorage("session.activity") private var activity = false
    @AppStorage("night.shortcuts") private var shortcuts = false
    @AppStorage(WatchBridge.removalKey) private var pendingRemoval = ""
    var body: some View {
        Section {
            if let archive = library.archive {
                NavigationLink { WidgetGallery(archive: archive) } label: { Label("Widget gallery", systemImage: "square.grid.2x2") }
            }
            Toggle("Nightly score widget", isOn: Binding(get: { library.widgetShared }, set: library.shareWidget))
            Toggle("Detailed widgets", isOn: Binding(get: { library.detailedWidgets }, set: library.shareDetails))
            if UIDevice.current.userInterfaceIdiom == .phone {
                Toggle("Apple Watch", isOn: Binding(get: { library.watchShared }, set: library.shareWatch))
                if !library.watchShared && !pendingRemoval.isEmpty {
                    Text("Waiting for your Watch to confirm removal. Open OpenSnooze on your Watch when it’s nearby.")
                    Button("Retry removal") { WatchBridge.shared.retryRemoval() }
                }
            }
            Toggle("Shortcuts", isOn: $shortcuts)
            #if !targetEnvironment(macCatalyst)
            Toggle("Live Activity", isOn: $activity)
                .onChange(of: activity) {
                    if !activity { SessionActivity.finish() }
                    else { library.airSense.updateSessionActivity() }
                }
            #endif
        } header: { Text("At a glance") } footer: {
            #if targetEnvironment(macCatalyst)
            Text("Widgets can show 14 days of readings. Shortcuts can read your latest summary. Others may see these details.")
            #else
            Text("The score widget shows date, time used and score. Detailed widgets and Apple Watch use 14 days of summaries from your selected view, including AHI, leak and mask count. Shortcuts can read your latest summary. Live Activity shows elapsed AirSense time for sessions seen while the app is open. These details can be visible to others. Changes reach your watch and widgets when they refresh.")
            #endif
        }
    }
}

struct ImportOptions: View {
    @Bindable var library: Library
    let item: Archive
    @Binding var share: Bool
    let finish: () -> Void
    @State private var failed = false
    @State private var replacing = false
    @State private var plan: MachineLibrary.ImportPlan?
    @State private var prepared: Choice?

    private struct Choice: Equatable {
        let revision: UUID
        let target: UUID?
        let separate: Bool
    }

    private var choice: Choice {
        Choice(revision: library.revision, target: library.importTarget, separate: library.makeNew)
    }

    var body: some View {
        if item.isSample {
            Button("Preview sample") {
                library.support.count(.samplesOpened)
                library.archive = item
                finish()
                library.candidate = nil
            }.disabled(library.saved)
        } else {
            let matches = library.matches
            let needsChoice = !library.makeNew && matches.count > 1 && !matches.contains { $0.id == library.importTarget }
            Section {
                if !matches.isEmpty && library.newPairing == nil {
                    Toggle("Save as a different machine", isOn: $library.makeNew)
                }
                if !library.makeNew && matches.count > 1 {
                    Picker("Add to", selection: $library.importTarget) {
                        Text("Choose a machine").tag(UUID?.none)
                        ForEach(matches) { Text($0.name).tag(Optional($0.id)) }
                    }
                }
                if !needsChoice {
                    if prepared != choice {
                        ProgressView().task(id: choice) { await prepare(choice) }
                    } else if let plan {
                        LabeledContent("Machine", value: plan.machine.name)
                        LabeledContent("New nights", value: "\(plan.added)")
                        LabeledContent("Updated nights", value: "\(plan.updated)")
                        LabeledContent("Unchanged nights", value: "\(plan.unchanged)")
                        if plan.updated + plan.added == 0 {
                            Label("No changes to saved nights", systemImage: "checkmark.circle")
                        }
                        ForEach(plan.replacements) { prior in
                            if let next = item.nights.first(where: { $0.day == prior.day }) {
                                Label(prior.day.label, systemImage: "exclamationmark.triangle")
                                Text("\(prior.usageLabel) → \(next.usageLabel)").monospacedDigit()
                            }
                        }
                    } else {
                        if item.airSenseCard != nil && !matches.isEmpty && !library.makeNew {
                            Text("This card history could not be merged. Save as a different machine to keep each backup under 128 MB.")
                        } else { Text("We couldn’t prepare this report.") }
                    }
                }
            }
            if let plan, prepared == choice, !needsChoice {
                if !historical { sharingOptions }
                Section {
                    Button("Save nights") {
                        if plan.replacing != nil { replacing = true }
                        else { save(plan) }
                    }
                    .confirmationDialog("Replace the listed nights?", isPresented: $replacing, titleVisibility: .visible) {
                        Button("Replace", role: .destructive) { save(plan) }
                    }
                    .alert("Could not save the report. Check the device’s free space and try again.", isPresented: $failed) {
                        Button("Retry") { save(plan) }
                        Button("Cancel", role: .cancel) {}
                    }
                } footer: {
                    if item.source == MyAirAccount.source {
                        Text("Adds your myAir history alongside your other machines. Each date counts once in All machines.")
                    } else {
                        Text("Your current machine selection will stay the same.")
                    }
                }
            }
        }
    }

    private func prepare(_ selected: Choice) async {
        let book = library.book, pairing = library.newPairing, dashboard = library.dashboardEntry, report = item
        let operation = DeveloperLog.shared.begin(.review, count: report.nights.count)
        let preview = await Task.detached(priority: .userInitiated) {
            try? book.preview(report, pairing: pairing, target: selected.target,
                              newProfile: selected.separate, dashboard: dashboard, reviewedBatch: dashboard && report.nights.count > 1)
        }.value
        guard !Task.isCancelled, choice == selected else {
            DeveloperLog.shared.finish(operation, Task.isCancelled ? .cancelled : .superseded)
            return
        }
        if let preview {
            DeveloperLog.shared.log(.added, .ready, count: preview.added, operation: operation)
            DeveloperLog.shared.log(.changed, .ready, count: preview.updated, operation: operation)
            DeveloperLog.shared.log(.retained, .unchanged, count: preview.unchanged, operation: operation)
        }
        DeveloperLog.shared.finish(operation, preview?.detail ?? .invalidReport)
        plan = preview
        prepared = selected
    }

    private func save(_ plan: MachineLibrary.ImportPlan) {
        guard let prepared, prepared == choice else { return }
        if library.install(plan, revision: prepared.revision, shareWithHome: !historical && share) { finish() }
        else { failed = true }
    }

    private var historical: Bool {
        item.source == Prisma.source || item.airSenseCard != nil || item.lunaModel != nil || item.source == TravelPAP.source || (library.dashboardEntry && item.nights.count > 1)
    }

    @ViewBuilder private var sharingOptions: some View {
        if HomeHub.shared.nightly.contains(where: { settings in
            HomeEvent(archive: item, fields: settings.fields)?.routed(settings, key: library.importKey)?.summary.isEmpty == false
        }) {
            Section {
                Toggle("Send this night to my smart home", isOn: $share)
                ForEach(HomeHub.shared.nightly, id: \.channel) { settings in
                    if let event = HomeEvent(archive: item, fields: settings.fields)?.routed(settings, key: library.importKey), !event.summary.isEmpty {
                        let host = (try? settings.destination().host) ?? settings.route.localizedTitle
                        Text([settings.label, host, event.date].compactMap { $0 }.joined(separator: " · ") + "\n" + event.summary.joined(separator: " · "))
                            .font(.footnote)
                    }
                }
            }
        }
    }
}
