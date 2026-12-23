#if DEBUG && AIRMINI_ACCESSORY
import SwiftUI
import ExternalAccessory

struct AirMiniBluetoothView: View {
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
                        SetupAction(title: "Read my nights", icon: "arrow.down.circle", perform: reader.start)
                        Button("Forget saved pairing", role: .destructive) { forget = true }
                    } else {
                        Text("Check the name above. Enter the four digits printed on the **back of your AirMini**.")
                        SecureField("4-digit key", text: $reader.pin)
                            .keyboardType(.numberPad).font(.title2.monospacedDigit())
                            .onChange(of: reader.pin) { _, text in
                                reader.pin = String(text.filter { $0.isNumber && $0.isASCII }.prefix(4))
                            }
                        Text("Pairing may interrupt another app’s connection. OpenSnooze won’t save the four digits.")
                        SetupAction(title: "Pair and read", icon: "link", perform: reader.start)
                            .disabled(reader.pin.count != 4)
                    }
                    Button("Choose another machine") { reader.stop() }
                } footer: {
                    Text("OpenSnooze requests only your recorded nights. It can’t change therapy settings.")
                }
            } else if !reader.devices.isEmpty {
                Section("Choose your AirMini") {
                    ForEach(reader.devices, id: \.connectionID) { accessory in
                        Button(accessory.name) { reader.choose(accessory) }
                    }
                    Button("Search again", action: reader.find)
                }
            } else {
                Section {
                    Label("Connect your AirMini", systemImage: "antenna.radiowaves.left.and.right").font(.title2.bold())
                    Text("After your session, close the AirMini app. Keep the machine plugged in and nearby.")
                    Text("Press its **Bluetooth button**. When the light flashes blue, tap below and select your AirMini.")
                    if let problem = reader.problem {
                        Text(problem)
                        ReportButton(screen: .airMini, issue: .bluetooth)
                    }
                    SetupAction(title: "Find my AirMini", icon: "magnifyingglass", perform: reader.find)
                } footer: {
                    Text("Experimental. If iOS doesn’t offer your machine, go back and choose a Dashboard screenshot.")
                }
            }
        }
        .fitVerticalScroll()
        .navigationTitle("AirMini Bluetooth")
        .helpTools(.airMini, issue: reader.problem == nil ? nil : .bluetooth)
        .onChange(of: reader.report) { if let report = reader.report { received(report) } }
        .onChange(of: scene) { if scene == .background { reader.stop() } }
        .onDisappear { reader.stop() }
        .alert("Forget your AirMini pairing?", isPresented: $forget) {
            Button("Forget", role: .destructive, action: reader.forget)
            Button("Cancel", role: .cancel) {}
        } message: { Text("This removes the local key. Your saved nights stay on this device.") }
    }
}
#endif
