#if AIRMINI_ACCESSORY
import SwiftUI
import ExternalAccessory

struct AirMiniBluetoothView: View {
    let zone: TimeZone
    let received: (Archive) -> Void
    @State private var reader = AirMiniReader()
    @State private var forget = false
    @Environment(\.scenePhase) private var scene

    var body: some View {
        Form {
            if let progress = reader.progress {
                Section {
                    HStack { ProgressView(); Text(progress) }
                    Button("Cancel", role: .cancel) { reader.stop() }
                }
            } else if let selected = reader.selected {
                Section {
                    Label(selected.name, systemImage: "checkmark.circle")
                    if reader.paired {
                        SetupAction(title: String(localized: "Read"), icon: "arrow.down.circle") { reader.start(zone: zone) }
                        Button(String(localized: "Check machine status", table: "AirMini")) { reader.start(zone: zone, checkOnly: true) }
                        Text("Optional. Reads the version and settings to show the current state. Nothing is saved.")
                            .font(.footnote).foregroundStyle(Color.detailText)
                        Button("Forget pairing", role: .destructive) { forget = true }
                    } else {
                        Text("Enter the four digits printed on the back of your AirMini.", tableName: "AirMini")
                        SecureField("4-digit code", text: $reader.pin)
                            .keyboardType(.numberPad).font(.title2.monospacedDigit())
                            .onChange(of: reader.pin) { _, text in
                                reader.pin = String(text.filter { $0.isNumber && $0.isASCII }.prefix(4))
                            }
                        Text("Pairing may disconnect another app. OpenSnooze saves a pairing key on this device when possible and never saves the four digits.")
                        SetupAction(title: String(localized: "Pair and read"), icon: "link") { reader.start(zone: zone) }
                            .disabled(reader.pin.count != 4)
                    }
                    Button("Search again", action: reader.find)
                }
            } else if !reader.devices.isEmpty {
                Section("Choose a machine") {
                    Text("Choose your AirMini. Other ResMed machines can appear here too.", tableName: "AirMini")
                    ForEach(reader.devices, id: \.connectionID) { accessory in
                        Button(accessory.name) { reader.choose(accessory) }
                    }
                    Button("Search again", action: reader.find)
                }
            } else {
                if let details = reader.details {
                    Section(String(localized: "Check machine status", table: "AirMini")) {
                        LabeledContent("Status", value: details.state?.title ?? String(localized: "Unavailable"))
                        LabeledContent("Version", value: details.version ?? String(localized: "Unavailable"))
                    }
                }
                if reader.problem == nil && reader.details == nil {
                    ConnectionGuide(machine: .airMini, start: reader.find)
                } else {
                    Section {
                        Text("After your session, close the AirMini app. Keep the machine plugged in and nearby.", tableName: "AirMini")
                        Text("Press the Bluetooth button on your AirMini. When the light flashes blue, tap Find my AirMini.", tableName: "AirMini")
                        if let problem = reader.problem {
                            Text(problem)
                            ReportButton(screen: .airMini, issue: reader.issue ?? .bluetooth)
                        }
                        SetupAction(title: String(localized: "Find my AirMini", table: "AirMini"), icon: "magnifyingglass", perform: reader.find)
                    } footer: {
                        Text("Pair only if you recognize your machine.")
                    }
                }
                if reader.problem != nil {
                    NavigationLink {
                        AirMiniBluetoothCheck()
                    } label: {
                        Label(String(localized: "Check Bluetooth compatibility", table: "AirMini"), systemImage: "antenna.radiowaves.left.and.right")
                    }
                }
            }
        }
        .fitVerticalScroll()
        .navigationTitle(Text("AirMini · Bluetooth", tableName: "AirMini"))
        .helpTools(.airMini, issue: reader.issue)
        .onChange(of: reader.report) { if let report = reader.report { received(report) } }
        .onChange(of: scene) { if scene == .background { reader.stop() } }
        // Keep the link in the stack while the compatibility check is open.
        .onDisappear { reader.stop(reader.problem, issue: reader.issue) }
        .alert("Forget this pairing?", isPresented: $forget) {
            Button("Forget", role: .destructive, action: reader.forget)
            Button("Cancel", role: .cancel) {}
        } message: { Text("This removes the local key. Your saved nights stay on this device.") }
    }
}
#endif
