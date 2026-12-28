import CoreBluetooth
import Foundation
import Observation

@MainActor @Observable final class DreamStationReader: NSObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    struct Candidate: Identifiable {
        let id: UUID
        let label: String
        let peripheral: CBPeripheral
    }

    typealias Checkpoint = DreamStationTransfer.Checkpoint

    enum Phase { case idle, searching, choosing, connecting, reading }
    private(set) var phase = Phase.idle
    private(set) var devices = [Candidate]()
    private(set) var status = ""
    private(set) var issue: AppIssue?
    private(set) var result: Archive?
    private(set) var checkpoint: Checkpoint?

    private let service = CBUUID(string: "4553867F-F809-49F4-AEFC-E190A1F459F3")
    private let channel = CBUUID(string: "22A4E311-A097-4517-9B81-CF32AF60B982")
    private var central: CBCentralManager?
    private var selected: CBPeripheral?
    private var discovered: CBService?
    private var pipe: CBCharacteristic?
    private var reconnect: Task<Void, Never>?
    private var retries = 0
    private var deadline: Task<Void, Never>?
    @ObservationIgnored private var outbox = DreamStationTransfer.Outbox()
    @ObservationIgnored private var transfer = DreamStationTransfer()

    func stop(_ message: String = "", _ problem: AppIssue? = nil) {
        deadline?.cancel()
        reconnect?.cancel()
        reconnect = nil
        discovered = nil
        central?.delegate = nil
        if central?.isScanning == true { central?.stopScan() }
        selected?.delegate = nil
        if let selected { central?.cancelPeripheralConnection(selected) }
        central = nil
        selected = nil
        pipe = nil
        outbox = DreamStationTransfer.Outbox()
        devices = []
        retries = 0
        phase = .idle
        transfer = DreamStationTransfer()
        result = nil
        checkpoint = nil
        status = message
        issue = problem
    }

    func scan() {
        stop()
        phase = .searching
        status = String(localized: "Searching")
        central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false])
        timeout(25)
    }

    private func timeout(_ seconds: Int) {
        deadline?.cancel()
        deadline = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
            guard let self, !Task.isCancelled else { return }
            switch phase {
            case .searching: stop(String(localized: "No DreamStation 2 found. Check Airplane Mode and make sure no other app is connected."), .scan)
            case .choosing: central?.stopScan()
            case .reading: stop(String(localized: "The read took too long. Please try again."), .deviceRead)
            case .connecting: stop(String(localized: "Connection timed out. Check Bluetooth and retry."), .bluetooth)
            case .idle: break
            }
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard self.central === central else { return }
        switch central.state {
        case .unknown, .resetting: break
        case .poweredOn:
            guard phase == .searching else { return }
            for device in central.retrieveConnectedPeripherals(withServices: [service]) {
                found(device, name: device.name, advertisesService: true)
            }
            // Some machines advertise just the PR BT local name.
            central.scanForPeripherals(withServices: nil)
        case .unauthorized: stop(String(localized: "Open Settings and allow OpenSnooze to use Bluetooth."), .permission)
        case .poweredOff: stop(String(localized: "Turn on Bluetooth in Settings, then try again."), .bluetoothOff)
        default: stop(String(localized: "Bluetooth is unavailable. Try again in a moment."), .bluetooth)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard self.central === central, phase == .searching || phase == .choosing else { return }
        let ids = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []
        found(peripheral, name: advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name,
              advertisesService: ids.contains(service))
    }

    private func found(_ device: CBPeripheral, name: String?, advertisesService: Bool) {
        guard advertisesService || name?.hasPrefix("PR BT") == true,
              !devices.contains(where: { $0.id == device.identifier }) else { return }
        let label = name.flatMap { $0.isEmpty ? nil : String($0.prefix(40)) } ?? "DreamStation 2"
        devices.append(Candidate(id: device.identifier, label: label, peripheral: device))
        phase = .choosing
    }

    func read(_ device: Candidate, bookmarks: DreamStationTransfer.Bookmarks) {
        guard let central, phase == .choosing, devices.contains(where: { $0.peripheral === device.peripheral }) else { return }
        central.stopScan()
        selected = device.peripheral
        selected?.delegate = self
        phase = .connecting
        status = String(localized: "Connecting…")
        transfer = DreamStationTransfer(bookmarks: bookmarks)
        timeout(60)
        central.connect(device.peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard self.central === central, selected === peripheral, phase == .connecting,
              reconnect == nil, peripheral.state == .connected else { return }
        peripheral.discoverServices([service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard self.central === central, selected === peripheral, phase == .connecting, reconnect == nil else { return }
        stop(String(localized: "Couldn’t connect. Check for another active Bluetooth connection."), .bluetooth)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard self.central === central, selected === peripheral else { return }
        // The machine can drop the link while displaying its pairing code.
        // Rejoin this device inside the original deadline, never mid-transfer.
        guard reconnect == nil else { return }
        if phase == .connecting, retries < 2 {
            retries += 1
            discovered = nil
            pipe = nil
            reconnect = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                guard let self, !Task.isCancelled, self.central === central,
                      self.selected === peripheral, self.phase == .connecting else { return }
                self.reconnect = nil
                central.connect(peripheral)
            }
        } else { stop(String(localized: "The Bluetooth connection ended. Move closer and try again."), .disconnected) }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard selected === peripheral, phase == .connecting, reconnect == nil,
              peripheral.state == .connected, discovered == nil else { return }
        guard error == nil, let service = peripheral.services?.first(where: { $0.uuid == self.service })
        else { return failed() }
        discovered = service
        peripheral.discoverCharacteristics([channel], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard selected === peripheral, phase == .connecting, service === discovered,
              peripheral.state == .connected, pipe == nil else { return }
        guard error == nil, let pipe = service.characteristics?.first(where: { $0.uuid == channel }),
              pipe.properties.contains([.notify, .writeWithoutResponse]) else { return failed() }
        self.pipe = pipe
        // Subscribing requests system pairing. The app never sees the code.
        peripheral.setNotifyValue(true, for: pipe)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard selected === peripheral, characteristic === pipe else { return }
        guard error == nil, characteristic.isNotifying else {
            // Some systems report the failed subscription before delivering
            // the pairing disconnect. Let didDisconnect reconnect once.
            let code = (error as? CBATTError)?.code
            if phase == .connecting, retries == 0,
               peripheral.state != .connected || code == .insufficientAuthentication || code == .insufficientEncryption {
                pipe = nil
                central?.cancelPeripheralConnection(peripheral)
                return
            }
            return stop(String(localized: "Pairing failed"), .pairing)
        }
        guard phase == .connecting else { return }
        phase = .reading
        status = String(localized: "Requesting stored sessions…")
        send(transfer.firstRequest)
    }

    private func send(_ request: Data) {
        do { try outbox.enqueue(request) } catch { return failed() }
        timeout(30)
        flush()
    }

    func peripheralIsReady(toSendWriteWithoutResponse peripheral: CBPeripheral) {
        if selected === peripheral { flush() }
    }

    private func flush() {
        guard let selected, let pipe, phase == .reading, !outbox.isEmpty else { return }
        guard selected.state == .connected, pipe.isNotifying else { return failed() }
        let maximum = selected.maximumWriteValueLength(for: .withoutResponse)
        do {
            while let fragment = try outbox.next(maximum: maximum, ready: selected.canSendWriteWithoutResponse) {
                selected.writeValue(fragment, for: pipe, type: .withoutResponse)
            }
        } catch { failed() }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard selected === peripheral, characteristic === pipe, phase == .reading else { return }
        guard error == nil, peripheral.state == .connected, characteristic.isNotifying,
              outbox.isEmpty, let data = characteristic.value else { return failed() }
        do {
            let previous = (transfer.stream, transfer.count)
            if let request = try transfer.receive(data) {
                if previous != (transfer.stream, transfer.count) {
                    status = transfer.stream == 1 ? String(localized: "Session summaries · \(transfer.count)")
                                                  : String(localized: "Event records · \(transfer.count)")
                }
                send(request)
            } else if transfer.done {
                let read = try transfer.result(zone: .current)
                stop()
                checkpoint = Checkpoint(device: peripheral.identifier, bookmarks: read.bookmarks)
                result = read.archive
            } else { timeout(30) } // Valid fragment of the one outstanding reply.
        } catch let problem as DreamStationTransfer.Problem {
            switch problem {
            case .empty:
                stop(String(localized: "No completed sessions found. Try again after therapy."), .deviceRead)
            case .unsupportedHistory:
                stop(String(localized: "This DreamStation 2 didn’t offer session summaries."), .deviceRead)
            case .compliance:
                stop(String(localized: "This DreamStation 2 returned an unsupported compliance record. The read stopped."), .deviceRead)
            case .cursor, .rejected(.open, 0x10):
                stop(String(localized: "Couldn’t resume the download. Try Read all available sessions."), .deviceRead)
            case .damagedPacket:
                stop(String(localized: "A DreamStation 2 record failed verification. No nights were saved."), .deviceRead)
            case .rejected(.bookmark, _), .rejected(.endBookmark, _):
                stop(String(localized: "DreamStation 2 didn’t confirm the download. Reconnect and try again."), .deviceRead)
            default: failed()
            }
        } catch { failed() }
    }

    private func failed() {
        stop(String(localized: "Couldn’t read the session records. Keep your machine nearby and try again."), .deviceRead)
    }
}
