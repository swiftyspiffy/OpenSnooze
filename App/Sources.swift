import SwiftUI
import CoreBluetooth
import UniformTypeIdentifiers

enum Connection: String, Identifiable {
    case airSense = "AirSense 11", hms = "HMS-CPAP", micro = "Transcend Micro", alerts = "Notifications"
    case card = "SD card", cpapDash = "CpapDash"
    #if AIRMINI_ACCESSORY
    case airMiniBluetooth = "AirMini · Bluetooth"
    #endif
    case airMini = "AirMini"
    case prisma = "Löwenstein prisma"
    case travelPAP = "Luna TravelPAP"
    case dreamStation = "DreamStation 2"
    case luna = "Luna G3X", lunaBPAP = "Luna G3 BPAP"
    case home = "Smart home", status = "Connection & activity"
    var id: Self { self }
}

struct AirSenseButton: View {
    let library: Library
    var body: some View {
        Button { library.connection = .airSense } label: {
            LabeledContent {
                if library.airSense.listening {
                    if library.airSense.waitingForBluetooth { Text("Bluetooth off") }
                    else if [.connecting, .verifying].contains(library.airSense.phase) { Text("Reconnecting") }
                    else if library.airSense.phase == .reading { Text("Syncing") }
                    else if library.airSense.phase == .connected { Text("Connected") }
                    else { Text("Connecting") }
                } else if library.airSense.issue != nil {
                    Image(systemName: "exclamationmark.triangle").accessibilityLabel("Check connection")
                }
            } label: {
                Label("AirSense 11", systemImage: "antenna.radiowaves.left.and.right")
            }
        }
    }
}

struct MicroButton: View {
    let library: Library
    var body: some View {
        Button { library.connection = .micro } label: {
            LabeledContent {
                if library.microMonitor.monitored != nil {
                    if library.microMonitor.busy { Text("Syncing") }
                    else if library.microMonitor.issue != nil { Text("Check connection") }
                    else if library.microMonitor.waiting { Text("Reconnecting") }
                    else { Text("Connected") }
                }
            } label: {
                Label("Transcend Micro", systemImage: "dot.radiowaves.left.and.right")
            }
        }
    }
}

struct ConnectionButtons: View {
    let library: Library
    var body: some View {
        AirSenseButton(library: library)
        Button { library.connection = .card } label: { Label("SD card", systemImage: "sdcard") }
        AirMiniButton(library: library)
        Button { library.connection = .hms } label: { Label("HMS-CPAP", systemImage:"server.rack") }
        DreamStationButton(library: library)
        TravelPAPButton(library: library)
        PrismaButton(library: library)
        LunaButtons(library: library)
        MicroButton(library: library)
    }
}

struct ConnectionSheet: View {
    @State private var bedside = false
    let connection: Connection
    let library: Library
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Group {
                switch connection {
                case .airSense: AirSenseView(reader: library.airSense, library: library) { result in
                    library.airSenseReview = result
                    review(result.archive)
                }
                case .luna: LunaView(library: library, model: .g3x, received: review)
                case .lunaBPAP: LunaView(library: library, model: .bpap, received: review)
                case .card: CardImportView(library: library, received: review)
                case .airMini: AirMiniView(current: library.archive, initialDrop: library.screenshotDrop, received: review)
                #if AIRMINI_ACCESSORY
                case .airMiniBluetooth: AirMiniBluetoothView(zone: .current, received: review)
                #endif
                case .cpapDash, .hms: ServerView(title: connection.localizedTitle, connected: library.didConnectMachine, received: review)
                case .prisma: PrismaView(library: library, received: review)
                case .travelPAP: TravelPAPView(library: library, received: review)
                case .dreamStation: DreamStationView(library: library, received: review)
                case .micro: MicroView(library: library, received: review)
                case .alerts: AlertOptions(library: library)
                case .status: ConnectionStatus(reader: library.airSense)
                case .home: SmartHomeView(library: library)
                }
            }
            // AirSense and Connection Status already have their own Bedside presenters.
            // Other connection sheets, including HMS, only open it on an explicit tap.
            .modifier(BedsidePresenter(reader: library.airSense, presented: $bedside,
                available: connection != .airSense && connection != .status && NotificationSettings.shared.pending == .bedside,
                inConnection: true))
            .navigationTitle(connection.localizedTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement:.confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) } }
        }
    }

    private func review(_ archive: Archive) {
        var connected = connection == .micro || connection == .dreamStation || connection == .prisma ||
            connection == .travelPAP || connection == .hms || connection == .cpapDash
        #if AIRMINI_ACCESSORY
        connected = connected || archive.source == AirMiniLog.bluetoothSource
        #endif
        if connected && !archive.isSample && !archive.incomplete {
            library.didConnectMachine()
        }
        library.dashboardEntry = connection == .airMini && AirMiniDashboard.canExtend(archive)
        library.incoming = archive
        dismiss()
    }
}

private struct ServerView: View {
    let title: String
    let connected: () -> Void
    let received: (Archive) -> Void
    @AppStorage("hms.address") private var saved = ""
    @AppStorage("hms.zone") private var zone = TimeZone.current.identifier
    @State private var address = ""
    @State private var limit = 30
    @State private var details = 7
    @State private var loading = false
    @State private var monitoring = false
    @State private var status: HMS.Live?
    @State private var message: String? {
        didSet { if message == nil { issue = nil } }
    }
    @State private var issue: AppIssue?
    @State private var checked: Date?
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Form {
            Section {
                TextField("https://cpap.example.com", text:$address)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                Picker("Server time zone", selection:$zone) {
                    ForEach(TimeZone.knownTimeZoneIdentifiers, id:\.self) { region in
                        Text(region.replacingOccurrences(of:"_",with:" ")).tag(region)
                    }
                }
                if !saved.isEmpty {
                    Button("Forget address", role:.destructive) { address = ""; saved = ""; message = nil }
                }
            } header: { Text(title) } footer: {
                Text("Enter the direct dashboard URL without a login or Home Assistant ingress path. Use the HTTPS address with a trusted certificate, even at home.")
            }.disabled(loading || monitoring)
            Section {
                Group {
                    Picker("Recent days", selection:$limit) {
                        ForEach([7,30,90,365],id:\.self) { Text("\($0)").tag($0) }
                    }
                    Picker("Detailed nights",selection:$details) {
                        Text("Summaries only").tag(0)
                        Text("Latest 7").tag(7)
                        Text("Latest 30").tag(30)
                        Text("Latest 90").tag(90)
                    }
                }.disabled(loading || monitoring)
                if loading {
                    SyncStatus(title: String(localized: "Fetching nights…"), source: .server)
                    Button("Cancel") { loading = false }
                } else {
                    Button { message = nil; loading = true } label: {
                        Label("Fetch & review", systemImage:"arrow.down.circle")
                    }.disabled(address.isEmpty || monitoring)
                }
            } footer: {
                Text("Detailed nights include timed events and available signals. A large import may take several minutes.")
            }
            Section {
                Toggle("Watch this session", isOn:$monitoring).disabled(loading || address.isEmpty)
                if monitoring {
                    if let status {
                        Label(status.active ? String(localized: "Session active") : String(localized: "No current session"), systemImage:status.active ? "waveform" : "moon")
                            .foregroundStyle(Color.lagoon)
                        if let h = status.hours, h >= 0 { LabeledContent("Usage",value:Measure.usage.format(h * 60)) }
                        if let p = status.pressure { LabeledContent("Pressure",value:String(localized: "\(p.formatted()) cmH₂O")) }
                        if let ahi = status.ahi { LabeledContent("AHI",value:Measure.events.format(ahi)) }
                        if let o = status.oxygen { LabeledContent("Oxygen",value:"\(o.formatted())%") }
                        if let hr = status.pulse { LabeledContent("Pulse",value:String(localized: "\(hr.formatted()) bpm")) }
                        if let checked { Text("Checked \(checked.formatted(date:.omitted,time:.standard))").font(.caption) }
                    } else if message == nil { ProgressView("Checking…") }
                    AlertToggle(event:.started)
                    AlertToggle(event:.stopped)
                }
            } header: { Text("Live status") } footer: {
                Text("Checks every 15 seconds while this screen is open and active. Alerts follow session changes reported by a live-capable server. Locking the screen pauses checks. This is not a medical alarm.")
            }
            if let message {
                Section {
                    Label(message, systemImage: "exclamationmark.triangle")
                    if let issue { ReportButton(screen: .server, issue: issue) }
                }
            }
        }
        .fitVerticalScroll()
        .helpTools(.server, issue: issue, placement: .topBarLeading)
        .scrollDismissesKeyboard(.interactively)
        .onAppear { address = saved }
        .task(id:loading) {
            guard loading else { return }
            let operation = DeveloperLog.shared.begin(.hms)
            do {
                let client = try server()
                ActivityHistory.shared.log(.server, .requested)
                let archive = try await client.load(limit:limit,detailed:min(details,limit))
                try Task.checkCancellation()
                saved = client.base.absoluteString
                ActivityHistory.shared.log(.server, .succeeded)
                DeveloperLog.shared.finish(operation, .ready, count: archive.nights.count)
                received(archive)
            } catch {
                if !Task.isCancelled { serverFailure(error) }
                DeveloperLog.shared.finish(operation, Task.isCancelled ? .cancelled : .failure(error),
                                           issue: Task.isCancelled ? nil : issue)
            }
            if !Task.isCancelled { loading = false }
        }
        .task(id:monitoring && phase == .active) {
            status = nil
            guard monitoring, phase == .active else { return }
            message = nil
            do {
                let client = try server()
                DeveloperLog.shared.log(.hmsLive, .enabled)
                ActivityHistory.shared.log(.server, .enabled)
                var changes = SessionFilter()
                while !Task.isCancelled {
                    let start = ContinuousClock.now
                    do {
                        let live = try await client.live()
                        try Task.checkCancellation()
                        saved = client.base.absoluteString
                        if live.active == true { NotificationSettings.shared.observedTherapy() }
                        if status == nil {
                            DeveloperLog.shared.log(.hmsLive, .ready, since: start)
                            connected()
                        }
                        status = live
                        message = nil
                        checked = .now
                        let end = changes.ending(at: .now)
                        if let running = changes.observe(live.active, at: .now, minimum: SessionTiming.minimum, grace: SessionTiming.grace) {
                            ActivityHistory.shared.log(running ? .started : .ended)
                            NotificationSettings.shared.session(active: running, source: HMS.source, end: end)
                            HomeHub.shared.session(active: running, key: "hms-live", end: end)
                        }
                    } catch {
                        guard !Task.isCancelled else { return }
                        changes.reset(nil, at: .now)
                        status = nil
                        serverFailure(error, live: true)
                        DeveloperLog.shared.log(.hmsLive, .failure(error), since: start, issue: issue)
                    }
                    try await Task.sleep(for:.seconds(15))
                }
            } catch {
                if !Task.isCancelled {
                    serverFailure(error, live: true)
                    DeveloperLog.shared.log(.hmsLive, .failure(error), issue: issue)
                    monitoring = false
                }
            }
        }
    }

    private func serverFailure(_ error: Error, live: Bool = false) {
        let invalid = (error as? HMS.Failure) == .address
        issue = invalid ? .address : live ? .live : .server
        ActivityHistory.shared.log(.server, issue: issue, error: error, delay: live && !invalid ? 15 : nil)
        let hint = (error as? HMS.Failure)?.errorDescription ?? String(localized: "Check the server address and your Wi-Fi connection.")
        message = live && !invalid ? String(localized: "Trying again in 15 seconds. ") + hint : hint
    }

    private func server() throws -> HMS {
        try HMS(address,zone:TimeZone(identifier:zone) ?? .current)
    }
}

private struct MicroView: View {
    let library: Library
    let received: (Archive) -> Void
    @State private var reader = MicroReader()
    @Environment(\.scenePhase) private var phase
    var body: some View {
        @Bindable var library = library
        List {
            if let issue = reader.issue {
                ConnectionProblem(screen: .micro, issue: issue, message: reader.status, retry: reader.scan) {
                    reader.stop()
                }
            } else if !reader.devices.isEmpty {
                Section {
                    Text("Choose your Micro").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Text("Review nights before saving.")
                    if reader.devices.count > 1 {
                        Text("Match the last four characters with the serial number on your Micro.")
                    }
                    ForEach(reader.devices, id: \.identifier) { device in
                        Button { reader.read(device) } label: {
                            Label(reader.labels[device.identifier] ?? "Transcend Micro", systemImage: "arrow.down.circle")
                                .font(.headline).frame(minHeight: 48)
                        }
                    }
                    Button("Search again", action: reader.scan)
                    Button("Back to setup") { reader.stop() }
                }
            } else if reader.busy {
                Section {
                    SyncStatus(title: reader.status, source: .micro, connecting: !reader.readingRecords)
                    Text(reader.searching
                         ? String(localized: "Keep your Micro nearby. Look for a blue light above the Bluetooth button.")
                         : String(localized: "Stay close and keep this screen open. Reading completed nights can take a minute."))
                    Button("Cancel") { reader.stop() }
                }
            } else {
                ConnectionGuide(machine: .micro, start: reader.scan)
            }
            Section {
                Toggle("Reconnect automatically", isOn: $library.reconnectMicro)
                if library.reconnectMicro {
                    Toggle("Sync after therapy", isOn: $library.syncMicro)
                }
            } footer: {
                if library.syncMicro {
                    Text("Save a Bluetooth read once, then close this screen. When your last night was on this Micro, OpenSnooze can reconnect in the background and save new sessions without review. Turn off automatic reconnection to use MySleepDash.")
                } else {
                    Text("After you save a Bluetooth read, OpenSnooze remembers this Micro on this device. When your latest night is from this Micro, the app checks for completed nights while open.")
                }
                if library.machineArea != nil {
                    Text("Your home radius takes priority over the last machine used for connection shortcuts, Micro reconnection and missing reports.")
                }
            }
        }
        .fitVerticalScroll()
        .helpTools(.micro, issue: reader.issue, placement: .topBarLeading)
        .onAppear {
            if let machine = library.findMachine {
                if let known = library.microDevice(for: machine), !library.reconnectMicro {
                    reader.resume(known)
                } else { reader.scan() }
            }
        }
        .onChange(of: reader.result) {
            if let report = reader.result {
                if let machine = library.findMachine, let device = reader.resultID,
                   library.microDevice(for: machine) == device,
                   library.book.backupMatches(report).contains(where: { $0.id == machine }) {
                    library.importTarget = machine
                }
                library.microReview = reader.resultID
                received(report)
            }
        }
        .onChange(of:phase) { if phase == .background && reader.issue == nil { reader.stop() } }
        .onDisappear { reader.stop() }
    }
}

private struct BackupExport: Transferable {
    let archive: Archive
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType:.json) { report in
            do {
                let data = try Transfer.backup(report.archive)
                await ActivityHistory.shared.log(.export, .ready)
                return data
            } catch {
                await ActivityHistory.shared.log(.export, .failed)
                throw error
            }
        }
            .suggestedFileName { report in
                guard let start = report.archive.nights.first?.day, let end = report.archive.nights.last?.day else { return "OpenSnooze.json" }
                return Transfer.filename(from: start, through: end, extension: "json")
            }
    }
}

private struct CSVExport: Transferable {
    let archive: Archive
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType:.commaSeparatedText) { report in
            let data = Transfer.csv(report.archive)
            await ActivityHistory.shared.log(.export, .ready)
            return data
        }
            .suggestedFileName { report in
                guard let start = report.archive.nights.first?.day, let end = report.archive.nights.last?.day else { return "OpenSnooze nights.csv" }
                return Transfer.filename(from: start, through: end, extension: "csv")
            }
    }
}

struct ExportSection: View {
    @Environment(Library.self) private var library
    let archive: Archive
    var body: some View {
        Section {
            let original = archive.isSample ? archive : library.book.report(joinNoon: false) ?? archive
            ShareLink(item: BackupExport(archive: original), preview: SharePreview(String(localized: "OpenSnooze backup"))) {
                Label("Selected report · JSON",systemImage:"externaldrive")
            }
            ShareLink(item:CSVExport(archive:archive), preview:SharePreview(String(localized: "Nightly summaries"))) {
                Label("Nightly summaries · CSV",systemImage:"tablecells")
            }
            if let first = archive.nights.first, let last = archive.nights.last {
                #if targetEnvironment(macCatalyst)
                DesktopExport(report: TherapyReport(archive: archive, nights: archive.nights, start: first.day, end: last.day), original: original)
                #endif
                ShareLink(item:TherapyReport(archive:archive, nights:archive.nights, start:first.day, end:last.day),
                          preview:SharePreview(String(localized: "Therapy report"))) {
                    Label("All nights · PDF",systemImage:"doc.richtext")
                }
            }
        } header: { Text("Export & share") } footer: {
            Text("Choose Save to Files to keep a copy. JSON restores the selected view, including names and available signals. Back up each machine individually to preserve its original data. CSV carries nightly totals only. All three files contain unencrypted health information.")
        }
    }
}

// Micro provides completed sessions only. Release its UART between reads so
// other apps can use it, and check again when the app is back in the foreground.
struct MicroReconnect: ViewModifier {
    let library: Library
    let ready: Bool
    @Environment(\.scenePhase) private var phase
    @State private var nextCheck = Date.distantPast
    @State private var lastDevice: UUID?

    private struct Target: Equatable {
        let machine: UUID
        let device: UUID
    }

    private var target: Target? {
        guard library.reconnectMicro, !library.syncMicro, ready, phase == .active, library.saved, !library.reading, !library.picking,
              library.connection == nil, library.candidate == nil, library.incoming == nil,
              let machine = library.nightMicro, let device = library.microDevice(for: machine)
        else { return nil }
        return Target(machine: machine, device: device)
    }

    func body(content: Content) -> some View {
        let reader = library.micro
        let current = target
        return content
            .onChange(of: current) { previous, _ in
                guard previous != nil else { return }
                reader.stop()
                reader.result = nil
            }
            .onChange(of: phase) {
                if phase == .background { nextCheck = .distantPast }
            }
            .onChange(of: library.microReview) {
                // A manual read just fetched both logs. Don't immediately
                // connect again when the user dismisses import review.
                if let device = library.microReview {
                    lastDevice = device
                    nextCheck = Date.now.addingTimeInterval(900)
                }
            }
            .task(id: reader.busy ? nil : current) {
                guard let current, !reader.busy else { return }
                if lastDevice == current.device, nextCheck > .now {
                    do { try await Task.sleep(for: .seconds(nextCheck.timeIntervalSinceNow)) }
                    catch { return }
                }
                guard !Task.isCancelled, target == current, !reader.busy else { return }
                lastDevice = current.device
                nextCheck = Date.now.addingTimeInterval(120)
                reader.resume(current.device)
            }
            .task(id: library.syncMicro && phase == .active) {
                // Some Micro firmware may leave Bluetooth connected. Retain
                // the 15-minute foreground check without polling overnight.
                while library.syncMicro && phase == .active {
                    do { try await Task.sleep(for: .seconds(900)) } catch { return }
                    guard !Task.isCancelled, phase == .active else { return }
                    library.microMonitor.checkWhileActive()
                }
            }
            .onChange(of: reader.result) {
                guard let report = reader.result else { return }
                reader.result = nil
                guard let current = target, reader.resultID == current.device else { return }
                nextCheck = Date.now.addingTimeInterval(900)
                // Preserve import review (including the sharing choice) and
                // avoid presenting it again when the log has not changed.
                if let changed = try? library.book.microChanges(report, for: current.machine) {
                    guard changed else {
                        library.microCheck = Library.MicroCheck(machine: current.machine, result: .unchanged)
                        return
                    }
                    library.importTarget = current.machine
                }
                library.microReview = current.device
                library.candidate = report
            }
            .onDisappear { reader.stop() }
    }
}
