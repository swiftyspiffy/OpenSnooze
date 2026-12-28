import CoreBluetooth
import Foundation
import Observation

@MainActor @Observable final class TravelPAPReader: NSObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    struct Candidate: Identifiable {
        let label: String
        let peripheral: CBPeripheral
        var id: UUID { peripheral.identifier }
    }

    typealias Checkpoint = TravelPAPTransfer.Checkpoint

    enum Phase { case idle, searching, choosing, connecting, reading }
    private(set) var phase = Phase.idle
    private(set) var devices = [Candidate]()
    private(set) var status = ""
    private(set) var issue: AppIssue?
    private(set) var result: Archive?
    private(set) var checkpoint: Checkpoint?
    private(set) var count = 0

    private let services = [CBUUID(string: "FFF0"), CBUUID(string: "FE60")]
    private var central: CBCentralManager?
    private var selected: CBPeripheral?
    private var candidates = [CBService]()
    private var input: CBCharacteristic?
    private var output: CBCharacteristic?
    private var writing = false
    private var next: TravelPAPTransfer.Query?
    private var deadline: Task<Void, Never>?
    private var heartbeat: Task<Void, Never>?
    private var zone = TimeZone.current
    @ObservationIgnored private var transfer = TravelPAPTransfer()

    func stop(_ message: String = "", _ issue: AppIssue? = nil) {
        deadline?.cancel()
        heartbeat?.cancel()
        selected?.delegate = nil
        central?.delegate = nil
        if central?.isScanning == true { central?.stopScan() }
        if let selected { central?.cancelPeripheralConnection(selected) }
        central = nil
        selected = nil
        devices = []
        candidates = []
        input = nil
        output = nil
        next = nil
        writing = false
        count = 0
        transfer = TravelPAPTransfer()
        phase = .idle
        status = message
        self.issue = issue
        result = nil
        checkpoint = nil
    }

    func scan() {
        stop()
        phase = .searching
        status = String(localized: "Searching")
        central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false])
        timeout(30)
    }

    private func timeout(_ seconds: Int) {
        deadline?.cancel()
        deadline = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
            guard let self, !Task.isCancelled else { return }
            switch phase {
            case .idle: break
            case .choosing: central?.stopScan()
            case .searching, .connecting:
                stop(String(localized: "Close LightTrip and press the Bluetooth button again. Search while the blue light flashes."), .scan)
            case .reading: stop(String(localized: "The read took too long. Please try again."), .deviceRead)
            }
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard self.central === central else { return }
        switch central.state {
        case .unknown: break
        case .poweredOn:
            if phase == .searching { central.scanForPeripherals(withServices: nil) }
        case .unauthorized: stop(String(localized: "Open Settings and allow OpenSnooze to use Bluetooth."), .permission)
        case .poweredOff: stop(String(localized: "Turn on Bluetooth in Settings, then try again."), .bluetoothOff)
        default: stop(String(localized: "Bluetooth is unavailable. Try again in a moment."), .bluetooth)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard self.central === central, phase == .searching || phase == .choosing,
              !devices.contains(where: { $0.id == peripheral.identifier }),
              (advertisementData[CBAdvertisementDataIsConnectable] as? Bool) != false else { return }
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let manufacturer = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data
        guard let label = TravelPAPTransfer.candidate(name, manufacturer: manufacturer)
            ?? TravelPAPTransfer.candidate(peripheral.name, manufacturer: manufacturer) else { return }
        devices.append(Candidate(label: label, peripheral: peripheral))
        phase = .choosing
    }

    func read(_ device: Candidate, saved: UInt32, zone: TimeZone) {
        guard let central, phase == .choosing, devices.contains(where: { $0.peripheral === device.peripheral }) else { return }
        central.stopScan()
        self.zone = zone
        transfer = TravelPAPTransfer(saved: saved)
        selected = device.peripheral
        selected?.delegate = self
        phase = .connecting
        status = String(localized: "Connecting…")
        timeout(30)
        central.connect(device.peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard self.central === central, selected === peripheral, phase == .connecting else { return }
        peripheral.discoverServices(services)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard self.central === central, selected === peripheral else { return }
        stop(String(localized: "Couldn’t connect. Check for another active Bluetooth connection."), .bluetooth)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard self.central === central, selected === peripheral else { return }
        stop(String(localized: "The Bluetooth connection ended. Move closer and try again."), .disconnected)
    }

    private func unsupported() {
        stop(String(localized: "Unsupported Bluetooth service or firmware. Check that you selected a Luna TravelPAP LT2000."), .deviceRead)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard peripheral === selected, phase == .connecting else { return }
        candidates = services.compactMap { id in peripheral.services?.first { $0.uuid == id } }
        guard error == nil, let first = candidates.first else { return unsupported() }
        peripheral.discoverCharacteristics(nil, for: first)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard peripheral === selected, phase == .connecting, service === candidates.first else { return }
        let split = service.uuid == services[0]
        let rx = CBUUID(string: split ? "FFF1" : "FE64")
        let tx = CBUUID(string: split ? "FFF2" : "FE64")
        let chars = service.characteristics ?? []
        guard error == nil, let writer = chars.first(where: { $0.uuid == tx && $0.properties.contains(.write) }),
              let reader = chars.first(where: { $0.uuid == rx && !$0.properties.intersection([.notify, .indicate]).isEmpty }),
              peripheral.maximumWriteValueLength(for: .withResponse) >= 12 else {
            candidates.removeFirst()
            guard let other = candidates.first else { return unsupported() }
            return peripheral.discoverCharacteristics(nil, for: other)
        }
        input = reader
        output = writer
        peripheral.setNotifyValue(true, for: reader)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === selected, characteristic === input else { return }
        guard error == nil, characteristic.isNotifying else { return unsupported() }
        guard phase == .connecting else { return }
        phase = .reading
        status = String(localized: "Checking TravelPAP…")
        timeout(15)
        send(.identity)
    }

    // A reply can arrive before CoreBluetooth acknowledges its write.
    private func send(_ query: TravelPAPTransfer.Query) {
        guard let selected, let output, input?.isNotifying == true else { return unsupported() }
        if writing {
            guard next == nil else { return failed() }
            next = query
            return
        }
        writing = true
        selected.writeValue(query.packet, for: output, type: .withResponse)
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === selected, characteristic === output else { return }
        guard error == nil else { return failed() }
        writing = false
        if let next {
            self.next = nil
            send(next)
        }
    }

    private func keepAlive() {
        heartbeat = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(5)) } catch { return }
                guard let self, !Task.isCancelled, phase == .reading else { return }
                if !writing { send(.heartbeat) }
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === selected, characteristic === input, phase == .reading else { return }
        guard error == nil, let data = characteristic.value else { return failed() }
        do {
            let frames = transfer.historyFrames
            let query = try transfer.receive(data)
            if transfer.complete, let maximum = transfer.maximum {
                let archive = try transfer.report(zone: zone)
                stop()
                checkpoint = Checkpoint(device: peripheral.identifier, maximum: maximum)
                result = archive
                return
            }
            if let query {
                if case .history = query {
                    status = String(localized: "Reading nights")
                    keepAlive()
                }
                send(query)
            }
            // Heartbeat acknowledgements cannot keep a stalled download alive.
            if query != nil || frames != transfer.historyFrames {
                count = transfer.count
                timeout(30)
            }
        } catch TravelPAP.Problem.busy {
            stop(String(localized: "Wait for therapy or the mask test to finish, then try again."), .deviceRead)
        } catch TravelPAP.Problem.incompatible {
            unsupported()
        } catch TravelPAP.Problem.empty {
            stop(String(localized: "No recorded nights"), .deviceRead)
        } catch TravelPAP.Problem.order {
            stop(String(localized: "Couldn’t resume the download. Try Read all available nights."), .deviceRead)
        } catch { failed() }
    }

    private func failed() {
        stop(String(localized: "Couldn’t verify the TravelPAP report. Move closer and try again."), .deviceRead)
    }
}
