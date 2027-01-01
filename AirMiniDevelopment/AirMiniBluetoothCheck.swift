#if AIRMINI_ACCESSORY
import CoreBluetooth
import SwiftUI

/// Test what Core Bluetooth exposes independently of the External Accessory reader.
/// No access to saved pairings, therapy commands, notifications or characteristic values.
@MainActor @Observable private final class AirMiniDiscovery: NSObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    struct Candidate: Identifiable {
        let id: UUID
        let label: String
        var sources: Set<AirMiniGATT.Source>
    }

    enum Phase { case idle, searching, choosing, checking, done }
    private(set) var phase = Phase.idle
    private(set) var candidates = [Candidate]()
    private(set) var result: AirMiniGATT?
    private(set) var problem: String?
    private var central: CBCentralManager?
    private var found = [UUID: CBPeripheral]()
    private var selected: CBPeripheral?
    private var sources = Set<AirMiniGATT.Source>()
    private var services = [AirMiniGATT.Service]()
    private var pending = [ObjectIdentifier: CBUUID]()
    private var timeout: Task<Void, Never>?

    func search() {
        reset()
        phase = .searching
        central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false])
        deadline()
    }

    private func deadline() {
        timeout?.cancel()
        timeout = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(25)) } catch { return }
            guard let self else { return }
            if phase == .searching && !candidates.isEmpty {
                stopSearch()
                phase = .choosing
            } else if phase == .searching {
                reset(String(localized: "No matching machine appeared. Check that Bluetooth is on and the AirMini light is flashing blue. If it already shows as connected in Settings, leave it connected and try again.", table: "AirMini"))
            } else if phase == .checking {
                if !pending.isEmpty { finish() }
                else { reset(String(localized: "Your machine didn’t respond in time. Move closer and try again.")) }
            }
        }
    }

    private func stopSearch() {
        guard let central, central.state == .poweredOn else { return }
        if central.isScanning { central.stopScan() }
        central.registerForConnectionEvents(options: nil)
    }

    func reset(_ message: String? = nil) {
        timeout?.cancel()
        timeout = nil
        stopSearch()
        selected?.delegate = nil
        if let selected, central?.state == .poweredOn { central?.cancelPeripheralConnection(selected) }
        central?.delegate = nil
        central = nil
        selected = nil
        found.removeAll()
        candidates.removeAll()
        sources.removeAll()
        services.removeAll()
        pending.removeAll()
        result = nil
        problem = message
        phase = .idle
    }

    func centralManagerDidUpdateState(_ manager: CBCentralManager) {
        guard manager === central else { return }
        switch manager.state {
        case .poweredOn:
            guard phase == .searching, !manager.isScanning else { return }
            // iOS can surface GATT over an existing Classic connection too.
            // Four event filters maximum. FD56 is assigned to ResMed. 1A700001
            // is an unverified catalog hint. Neither establishes the model.
            let filters = ["1801", "180A", "FD56", "1A700001-0000-1000-8000-00805F9B34FB"].map(CBUUID.init(string:))
            manager.registerForConnectionEvents(options: [.serviceUUIDs: filters])
            let connected = manager.retrieveConnectedPeripherals(withServices: filters + [CBUUID(string: "1800"), CBUUID(string: "180F")])
            for device in connected { consider(device, source: .connected) }
            // A BLE advertisement may omit every service UUID.
            manager.scanForPeripherals(withServices: nil)
            deadline()
        case .unauthorized: reset(String(localized: "Allow OpenSnooze to use Bluetooth in Settings, then try again."))
        case .poweredOff: reset(String(localized: "Turn on Bluetooth in Settings, then try again."))
        case .unknown: break
        default: reset(String(localized: "Bluetooth is unavailable. Please try again later."))
        }
    }

    private func consider(_ peripheral: CBPeripheral, name: String? = nil, source: AirMiniGATT.Source) {
        guard phase == .searching,
              let label = AirMiniGATT.label(for: name) ?? AirMiniGATT.label(for: peripheral.name) else { return }
        let id = peripheral.identifier
        found[id] = peripheral
        if let i = candidates.firstIndex(where: { $0.id == id }) {
            candidates[i].sources.insert(source)
        } else {
            candidates.append(Candidate(id: id, label: label, sources: [source]))
        }
    }

    func centralManager(_ manager: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard manager === central else { return }
        consider(peripheral, name: advertisementData[CBAdvertisementDataLocalNameKey] as? String, source: .advertisement)
    }

    func centralManager(_ manager: CBCentralManager, connectionEventDidOccur event: CBConnectionEvent, for peripheral: CBPeripheral) {
        guard manager === central, event == .peerConnected else { return }
        consider(peripheral, source: .connected)
    }

    func inspect(_ id: UUID) {
        guard phase == .searching || phase == .choosing, let central, central.state == .poweredOn,
              let match = candidates.first(where: { $0.id == id }), let device = found[id] else { return }
        phase = .checking
        stopSearch()
        sources = match.sources
        candidates.removeAll()
        found.removeAll()
        selected = device
        device.delegate = self
        central.connect(device)
        deadline()
    }

    func centralManager(_ manager: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard manager === central, selected === peripheral else { return }
        peripheral.discoverServices(nil)
    }

    func centralManager(_ manager: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard manager === central, selected === peripheral else { return }
        reset(String(localized: "Couldn’t connect. Wait until your session ends, close the AirMini app, and try again.", table: "AirMini"))
    }

    func centralManager(_ manager: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard manager === central, selected === peripheral else { return }
        reset(String(localized: "The connection ended before the check finished. Move closer and try again."))
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard peripheral === selected else { return }
        guard error == nil, let visible = peripheral.services else {
            reset(String(localized: "Your machine connected, but iOS couldn’t list its Bluetooth services."))
            return
        }
        if visible.isEmpty { finish(); return }
        for service in visible {
            pending[ObjectIdentifier(service)] = service.uuid
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard peripheral === selected, let uuid = pending.removeValue(forKey: ObjectIdentifier(service)) else { return }
        let attributes = service.characteristics?.map { AirMiniGATT.Attribute(uuid: $0.uuid, properties: $0.properties) }
        services.append(.init(uuid: uuid, attributes: error == nil ? attributes : nil))
        if pending.isEmpty { finish() }
    }

    private func finish() {
        let missing = pending.values.map { AirMiniGATT.Service(uuid: $0, attributes: nil) }
        let report = AirMiniGATT(sources: sources, services: services + missing)
        reset()
        result = report
        phase = .done
    }
}

struct AirMiniBluetoothCheck: View {
    @State private var discovery = AirMiniDiscovery()
    @State private var choice: AirMiniDiscovery.Candidate?
    @Environment(\.scenePhase) private var scene

    var body: some View {
        Form {
            switch discovery.phase {
            case .idle:
                Section {
                    Label(String(localized: "Check your AirMini", table: "AirMini"), systemImage: "antenna.radiowaves.left.and.right")
                        .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Text("This optional check looks for a way to read nights directly. It won’t import nights or change settings.")
                    Text("After your session, keep your AirMini plugged in and nearby. If it’s already connected in Bluetooth settings, leave it connected.", tableName: "AirMini")
                    Text("Otherwise, press the **Bluetooth button** on the machine. Look for a flashing blue light.")
                    if let problem = discovery.problem {
                        Text(problem)
                        ReportButton(screen: .airMini, issue: .bluetooth)
                    }
                    SetupAction(title: String(localized: "Find my AirMini", table: "AirMini"), icon: "magnifyingglass", perform: discovery.search)
                } footer: {
                    Text("You don’t need to forget your existing pairing. If asked to pair, tap Cancel.")
                }
            case .searching, .choosing, .checking:
                Section {
                    if discovery.phase != .choosing {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text(discovery.phase == .checking ? String(localized: "Checking Bluetooth services…", table: "AirMini") : String(localized: "Looking for your AirMini…", table: "AirMini"))
                        }
                    }
                    if !discovery.candidates.isEmpty {
                        Text("Choose your AirMini. Other ResMed machines can appear here too.", tableName: "AirMini")
                        ForEach(discovery.candidates) { item in
                            Button { choice = item } label: {
                                Label(item.label, systemImage: "magnifyingglass").font(.headline).frame(minHeight: 44)
                            }
                        }
                    }
                    Button("Cancel", role: .cancel) { discovery.reset() }
                }
            case .done:
                if let result = discovery.result {
                    Section {
                        Text(result.incomplete ? String(localized: "Check partly complete") : String(localized: "Check complete"))
                            .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        if result.possibleChannel {
                            Text("A service lists options for two-way communication. We still need to verify whether it provides sleep data.")
                        } else {
                            Text("We couldn’t confirm a direct connection for sleep data. You can still import a Dashboard screenshot.")
                        }
                        Text("OpenSnooze closed its connection without reading sleep data.")
                        Button("Check again", action: discovery.search)
                    }
                    Section {
                        DisclosureGroup("View technical details") {
                            Text(verbatim: result.details).font(.footnote.monospaced()).textSelection(.enabled)
                        }
                        ShareLink(item: result.details) { Label("Share check results", systemImage: "square.and.arrow.up") }
                    } footer: {
                        Text("Only Bluetooth service details are included. No machine name, serial number, or sleep data is shared.")
                    }
                }
            }
        }
        .fitVerticalScroll()
        .navigationTitle(String(localized: "Bluetooth check", table: "AirMini")).navigationBarTitleDisplayMode(.inline)
        .helpTools(.airMini, issue: discovery.problem == nil ? nil : .bluetooth)
        .alert(Text("Is this your AirMini?", tableName: "AirMini"), isPresented: Binding(
            get: { choice != nil }, set: { if !$0 { choice = nil } }
        ), presenting: choice) { item in
            Button(String(localized: "Check this machine", table: "AirMini")) { discovery.inspect(item.id) }
            Button("Cancel", role: .cancel) {}
        } message: { item in
            Text("\(item.label)\n\nMatch any digits to the end of the serial number on your AirMini. If you’re unsure, tap Cancel.", tableName: "AirMini")
        }
        .onDisappear { discovery.reset() }
        .onChange(of: scene) {
            if scene == .background && discovery.phase != .done {
                choice = nil
                discovery.reset()
            }
        }
    }
}
#endif
