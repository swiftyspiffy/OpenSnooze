import SwiftUI

struct AirSenseView: View {
    @Environment(\.walkthrough) private var guide
    @Bindable var reader: AirSenseReader
    let library: Library
    let received: (AirSenseReport) -> Void
    @State private var choice: AirSenseReader.Machine?
    @State private var forgetting = false
    @State private var reconnectHelp = false
    @State private var bedside = false
    @State private var codeHelp = false
    @FocusState private var enteringCode: Bool

    private var live: Bool { reader.phase == .connected || reader.phase == .reading }
    private var title: String {
        switch reader.phase {
        case .idle: String(localized: "Ready to connect")
        case .scanning: String(localized: "Looking nearby…")
        case .choosing: String(localized: "Choose your AirSense")
        case .connecting: reader.waitingForBluetooth ? String(localized: "Bluetooth is off") : reader.listening ? String(localized: "Waiting for your AirSense") : String(localized: "Connecting…")
        case .code: String(localized: "Check the machine’s screen")
        case .verifying: String(localized: "Verifying connection…")
        case .connected, .reading:
            switch reader.state {
            case .running, .therapy: String(localized: "Session active")
            case .idle, .standby: String(localized: "Standby")
            case .maskFit: String(localized: "Mask fit test")
            case .testDrive: String(localized: "Test drive")
            case .unknown: String(localized: "Connected")
            }
        }
    }

    @ViewBuilder private var setup: some View {
        if let issue = reader.issue, let message = reader.message {
            ConnectionProblem(screen: .airSense, issue: issue, message: message, retry: reader.start) {
                reader.stop()
                reconnectHelp = reader.paired
            }
        } else if reader.paired {
            Section {
                Label("Your AirSense is saved", systemImage: "checkmark.circle")
                    .font(.headline)
                Text("Keep your machine plugged in and nearby. You won’t need a new code.")
                if reconnectHelp {
                    SetupPicture(kind: .phone)
                    Text("Turn on Bluetooth in Settings. Close any other app using your AirSense, then come back and tap Reconnect.")
                    Text("If you paired another app since last time, you may need to forget this pairing below and start again.")
                }
                SetupAction(title: String(localized: "Reconnect"), icon: "antenna.radiowaves.left.and.right", perform: reader.start)
                    .guideStep(guide != nil, String(localized: "First, reconnect to your machine."))
                if !reconnectHelp {
                    Button("Help reconnecting") { reconnectHelp = true }
                }
            }
        } else {
            ConnectionGuide(machine: .airSense, start: reader.start)
        }
    }

    private var codeEntry: some View {
        Section {
            Text("Enter the four digits on your AirSense").font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            SecureField("4-digit code", text: $reader.code)
                .keyboardType(.numberPad).textContentType(.oneTimeCode)
                .font(.title2.monospacedDigit()).focused($enteringCode)
                .frame(minHeight: 44)
                .onChange(of: reader.code) { _, value in
                    reader.code = String(value.filter { $0.isASCII && $0.isNumber }.prefix(4))
                }
                .onSubmit { if reader.code.count == 4 { reader.confirm() } }
            SetupAction(title: String(localized: "Connect"), icon: "checkmark.circle", perform: reader.confirm)
                .disabled(reader.code.count != 4)
            Button("Cancel", role: .cancel) { reader.stop() }
            DisclosureGroup("No code on your AirSense?", isExpanded: $codeHelp) {
                Text("On the machine’s Home screen, tap **+ More**. Under **Connectivity**, tap **myAir App**.")
                SetupPicture(kind: .more)
                Text("If you see a message about mask fitting videos, tap **OK**. If there’s still no code, cancel here and try pairing again.")
            }
            .onChange(of: codeHelp) { if codeHelp { enteringCode = false } }
        } footer: {
            Text("Include any zeros at the start. OpenSnooze doesn’t save your code.")
        }
        .onAppear { codeHelp = false; enteringCode = true }
    }

    @ViewBuilder private var connection: some View {
        if !reader.machines.isEmpty {
            Section {
                Text("Choose your AirSense").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text("Pair only if you recognize your machine.")
                ForEach(reader.machines) { machine in
                    Button { choice = machine } label: {
                        Label(machine.label, systemImage: "antenna.radiowaves.left.and.right")
                            .font(.headline).frame(minHeight: 48)
                    }
                }
                Button("Search again") { reader.stop(); reader.start() }
                Button("Back to setup") { reader.stop() }
            }
        } else {
            Section {
                if live {
                    Label(title, systemImage: "waveform").font(.title2.bold())
                } else {
                    SyncStatus(title: title, connecting: true)
                    if reader.listening {
                        Text(reader.waitingForBluetooth
                             ? String(localized: "Turn on Bluetooth in Settings. OpenSnooze will try again.")
                             : String(localized: "Keep your machine plugged in and nearby. You can tap Done while we reconnect."))
                        Button("Stop reconnecting", role: .destructive) { reader.stop() }
                    } else {
                        Text(reader.phase == .scanning
                             ? String(localized: "Keep this screen open. Tap the screen on your AirSense to wake it. You don’t need a code yet.")
                             : String(localized: "Keep this screen open and your AirSense nearby."))
                        Button("Cancel") { reader.stop() }
                    }
                }
            }
        }
    }

    private var monitoring: some View {
        Section {
            Toggle(isOn: Binding(get: { reader.listening }, set: reader.setListening)) {
                Label("Keep connected", systemImage: "antenna.radiowaves.left.and.right")
            }
            .disabled(reader.phase != .connected)
            .guideStep(guide == .airSense && !reader.listening, String(localized: "Turn this on to listen while your phone is locked."))
            if reader.listening {
                Toggle(isOn: Binding(get: { reader.automatic }, set: reader.setAutomatic)) {
                    Label("Save nights automatically", systemImage: "moon.stars")
                }
                .guideStep(guide == .airSense && !reader.automatic, String(localized: "Next, turn on automatic saves."))
                if guide == .airSense && reader.automatic {
                    Label("You’re set. Tap Done and check Last sync after your next session.", systemImage: "checkmark.circle.fill")
                }
                if reader.automatic {
                    if reader.readingAutomatically {
                        SyncStatus(title: String(localized: "Checking for new nights…"))
                    } else if reader.waitingForNight && reader.syncMessage == nil {
                        Label("Waiting for your new results", systemImage: "clock")
                    }
                }
            }
            if let message = reader.syncMessage {
                Text(message).font(.subheadline)
            }
        } header: {
            Text("Overnight")
        } footer: {
            if reader.listening {
                Text("OpenSnooze reconnects nearby, even when locked. Reopen after force quitting.")
                if reader.automatic {
                    Text("Checks the last 3 days after therapy and 14 days on reopening.")
                    if !HomeHub.shared.nightly.isEmpty {
                        Text("Each automatic save sends the readings you chose to your selected destinations. Change this in Smart home.")
                    }
                }
            } else {
                Text("Turn this on to listen while your screen is locked and reconnect automatically. OpenSnooze can use the saved pairing while locked after your first unlock.")
            }
        }
    }

    var body: some View {
        Form {
            switch reader.phase {
            case .idle: setup
            case .code: codeEntry
            default: connection
            }
            if live {
                monitoring
                LiveSection(reader: reader)
                Section {
                    AlertToggle(event: .started)
                    AlertToggle(event: .stopped)
                } header: { Text("Session alerts") } footer: {
                    Text("Delivery isn’t guaranteed. These alerts aren’t medical alarms.")
                }
                Section {
                    if reader.phase == .reading && !reader.readingAutomatically {
                        SyncStatus(title: String(localized: "Reading your nights. Keep this screen open."))
                    } else {
                        SetupAction(title: String(localized: "Read last 14 days"), icon: "arrow.down.circle", perform: reader.readNights)
                            .disabled(!reader.canRead)
                            .guideStep(guide == .missing, String(localized: "With therapy stopped, read your nights and check the dates before saving."))
                    }
                } header: { Text("Nightly summaries") } footer: {
                    Text("Check the dates before saving a manual report. Times use \(TimeZone.current.identifier).")
                }
                Section { Button(reader.listening ? String(localized: "Disconnect and stop listening") : String(localized: "Disconnect"), role: .destructive) { reader.stop() } }
            }
            if reader.paired && reader.phase == .idle {
                Section {
                    Button("Forget pairing", role: .destructive) { forgetting = true }
                } footer: {
                    Text("This device remembers your AirSense. Forget it only if you need to pair again or switch machines.")
                }
            }
        }
        .fitVerticalScroll()
        .helpTools(.airSense, issue: reader.issue, placement: .topBarLeading)
        .onAppear {
            reader.checkPairing()
            guard let id = library.findMachine else { return }
            library.findMachine = nil
            // Never reconnect a different saved AirSense on behalf of this profile.
            guard let machine = library.book.machines.first(where: { $0.id == id }),
                  machine.archive.source == AirSenseSummary.source,
                  !reader.paired || machine.pairing == reader.historyID else { return }
            reader.start()
        }
        .modifier(BedsidePresenter(reader: reader, presented: $bedside,
                                   available: reader.report == nil &&
                                       (reader.phase == .connected || NotificationSettings.shared.pending == .bedside),
                                   inConnection: true))
        .onDisappear { if !bedside { reader.closeSheet() } }
        .onChange(of: reader.phase) { if reader.phase == .idle { choice = nil } }
        .onChange(of: reader.report) { if let report = reader.report { received(report) } }
        .alert("Replace the Bluetooth pairing?", isPresented: Binding(
            get: { choice != nil }, set: { if !$0 { choice = nil } }
        ), presenting: choice) { machine in
            Button("Pair with \(machine.label)", role: .destructive) { reader.pair(machine) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("Your AirSense may forget myAir or Home Assistant. Bluetooth automations on that connection may stop. To restore it, you’ll need to pair that app again.")
        }
        .alert("Forget this pairing?", isPresented: $forgetting) {
            Button("Forget", role: .destructive) { reconnectHelp = false; reader.forget() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the local key. Your saved report stays here. Other apps won’t reconnect automatically.")
        }
    }
}
