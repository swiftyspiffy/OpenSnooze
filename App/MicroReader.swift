import CoreBluetooth
import Observation
import Foundation
import UIKit

/// Reads the two supported logs over the Micro’s Bluetooth UART service.
/// The Micro requires a fresh connection between R01 and R02.
@MainActor @Observable final class MicroReader: NSObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    private let service = CBUUID(string:"6E400001-B5A3-F393-E0A9-E50E24DCCA9E")
    private let input = CBUUID(string:"6E400002-B5A3-F393-E0A9-E50E24DCCA9E")
    private let output = CBUUID(string:"6E400003-B5A3-F393-E0A9-E50E24DCCA9E")
    private var central: CBCentralManager?
    private var selected: CBPeripheral?
    private var writer: CBCharacteristic?
    private var command = Data()
    private var reply = Data()
    private var timeout: Task<Void, Never>?
    private var silence: Task<Void, Never>?
    private var reconnect = false
    private var sent = false
    private var transfer: DeveloperLog.Operation?
    private(set) var devices: [CBPeripheral] = []
    private(set) var status = String(localized: "Power on the Micro, close MySleepDash and keep the device nearby.")
    private(set) var busy = false
    private(set) var issue: AppIssue?
    private(set) var labels: [UUID: String] = [:]
    var searching: Bool { busy && selected == nil }
    var readingRecords: Bool { writer != nil }
    private(set) var resultID: UUID?
    var result: Archive?
    private var target: UUID?

    // The optional monitor belongs to Library, independent of the setup
    // sheet and SwiftUI scene lifetime. Manual reads never use restoration.
    private weak var library: Library?
    private(set) var monitored: MicroSync.Target?
    private var restored: CBPeripheral?
    private var timing = MicroSync()
    private var retry: Task<Void, Never>?
    private var extraTime: UIBackgroundTaskIdentifier = .invalid
    private var failures = 0
    private(set) var waiting = false

    func monitor(_ next: MicroSync.Target?, library: Library) {
        guard monitored != next else { return }
        monitored = nil
        stop()
        timing = MicroSync()
        failures = 0
        guard let next else { return }
        self.library = library
        monitored = next
        target = next.device
        ActivityHistory.shared.log(.micro, .enabled)
        waitForMicro()
    }

    private func waitForMicro() {
        guard monitored != nil else { return }
        retry?.cancel()
        retry = nil
        waiting = true
        status = String(localized: "Reconnecting")
        if let central { centralManagerDidUpdateState(central) }
        else {
            central = CBCentralManager(delegate: self, queue: .main, options: [
                CBCentralManagerOptionShowPowerAlertKey: false,
                CBCentralManagerOptionRestoreIdentifierKey: "com.swiftyspiffy.OpenSnooze.micro.central"
            ])
        }
    }

    var connected: Bool { selected?.state == .connected && !waiting && !reconnect }

    func checkWhileActive(force: Bool = false) {
        guard monitored != nil, !busy else { return }
        if retry != nil { waitForMicro(); return }
        guard !waiting, let selected, selected.state == .connected,
              force || timing.shouldRead(at: .now, foreground: true) else { return }
        // The UART expects one command per connection, even when the link
        // stayed up throughout therapy.
        busy = true
        command = Data("R01\r\n".utf8)
        reconnectForCommand(selected)
    }

    private func endExtraTime() {
        guard extraTime != .invalid else { return }
        UIApplication.shared.endBackgroundTask(extraTime)
        extraTime = .invalid
    }

    private func resetTransfer() {
        timeout?.cancel()
        silence?.cancel()
        writer = nil
        sent = false
        reconnect = false
        reply = Data()
        command = Data()
        busy = false
    }

    func resume(_ id: UUID) {
        start(target: id)
    }

    func scan() {
        start(target: nil)
    }

    private func start(target: UUID?) {
        stop()
        result = nil
        resultID = nil
        self.target = target
        busy = true
        ActivityHistory.shared.log(.micro, .scanning)
        status = String(localized: "Looking for a Transcend Micro…")
        if let central { centralManagerDidUpdateState(central) }
        else { central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false]) }
    }

    func stop(_ reason: String = String(localized: "Ready to search."), issue: AppIssue? = nil) {
        if let issue { ActivityHistory.shared.log(.micro, .failed, issue: issue) }
        if let transfer {
            DeveloperLog.shared.finish(transfer, issue == nil ? .cancelled : .failed, issue: issue)
            self.transfer = nil
        }
        target = monitored?.device
        self.issue = issue
        devices = []
        labels = [:]
        retry?.cancel()
        retry = nil
        waiting = false
        restored = nil
        resetTransfer()
        endExtraTime()
        if central?.isScanning == true { central?.stopScan() }
        if let selected {
            selected.delegate = nil
            central?.cancelPeripheralConnection(selected)
        }
        selected = nil
        status = reason
        guard monitored != nil, let issue, central?.state == .poweredOn else { return }
        // A lost link during a transfer should re-arm the system connection
        // immediately. Back off repeated failures instead of spinning.
        failures += 1
        if issue == .disconnected && failures == 1 {
            waitForMicro()
        } else {
            let delay = failures == 1 ? 5 : failures < 4 ? 60 : 900
            ActivityHistory.shared.log(.micro, .deferred, delay: delay)
            retry = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(delay)) } catch { return }
                self?.waitForMicro()
            }
        }
    }

    private func deadline(_ seconds: Int, _ text: String, _ issue: AppIssue = .bluetooth) {
        timeout?.cancel()
        timeout = Task { [weak self] in
            do { try await Task.sleep(for:.seconds(seconds)) } catch { return }
            guard let self else { return }
            if searching && !devices.isEmpty {
                central?.stopScan()
                busy = false
            } else {
                DeveloperLog.shared.log(.microLink, .timedOut, operation: transfer, issue: issue)
                stop(text, issue: issue)
            }
        }
    }

    func read(_ device: CBPeripheral) {
        guard devices.contains(where: { $0 === device }), selected == nil else { return }
        guard central?.state == .poweredOn else {
            stop(String(localized: "Check that Bluetooth is on, then try again."), issue: .bluetooth)
            return
        }
        beginRead(device)
    }

    private func beginRead(_ device: CBPeripheral) {
        central?.stopScan()
        devices = []
        issue = nil
        selected = device
        command = Data("R01\r\n".utf8)
        busy = monitored == nil
        connect()
    }

    private func connect() {
        guard let selected, let central else { return }
        reconnect = false
        writer = nil
        reply = Data()
        sent = false
        selected.delegate = self
        ActivityHistory.shared.log(.micro, .connecting)
        if waiting {
            // No app timeout here. Core Bluetooth can complete this pending
            // request while the app is suspended, hours after it was issued.
            if selected.state == .connected {
                // A restored UART session may already have consumed its one
                // command. Discard any partial reply and restart on a clean link.
                waiting = false
                busy = true
                reconnectForCommand(selected)
            }
            else if selected.state != .connecting { central.connect(selected) }
            return
        }
        status = String(localized: "Connecting to Micro…")
        deadline(60,String(localized: "Connection timed out. Check Bluetooth and retry."))
        central.connect(selected)
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        guard central === self.central,
              let peers = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral] else { return }
        for peer in peers {
            if peer.identifier == monitored?.device {
                restored = peer
                peer.delegate = self
                ActivityHistory.shared.log(.micro, .restored)
            } else { central.cancelPeripheralConnection(peer) }
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central === self.central, busy || monitored != nil else { return }
        switch central.state {
        case .poweredOn:
            guard selected == nil else { return }
            if monitored != nil { waiting = true }
            if let target, let known = restored ?? central.retrievePeripherals(withIdentifiers: [target]).first {
                restored = nil
                beginRead(known)
                return
            }
            if monitored != nil {
                central.scanForPeripherals(withServices: [service])
                return
            }
            central.scanForPeripherals(withServices:nil)
            deadline(25, String(localized: "We couldn’t find your Micro. Check the blue light and move closer."), .scan)
        case .resetting where monitored != nil: stop(issue: .bluetooth)
        case .unknown,.resetting: break
        case .unauthorized: stop(String(localized: "Open Settings and allow OpenSnooze to use Bluetooth."), issue: .permission)
        case .poweredOff: stop(String(localized: "Turn on Bluetooth in Settings, then try again."), issue: .bluetoothOff)
        default: stop(String(localized: "Bluetooth is unavailable. Try again in a moment."), issue: .bluetooth)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String : Any], rssi RSSI: NSNumber) {
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name
        guard busy || waiting, selected == nil else { return }
        if let target {
            if peripheral.identifier == target { beginRead(peripheral) }
            return
        }
        guard name?.lowercased().hasPrefix("transcend_") == true,
              !devices.contains(where:{ $0.identifier == peripheral.identifier }) else { return }
        labels[peripheral.identifier] = "Micro ••" + String((name ?? "").suffix(4))
        devices.append(peripheral)
        status = String(localized: "Choose the Micro to read its stored nights.")
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard selected === peripheral, !reconnect else { return }
        if waiting {
            waiting = false
            status = String(localized: "Connected")
            ActivityHistory.shared.log(.micro, .ready)
            guard timing.shouldRead(at: .now) else { return }
            busy = true
            deadline(60, String(localized: "Connection timed out. Check Bluetooth and retry."))
        }
        guard busy else { return }
        if monitored != nil, command == Data("R01\r\n".utf8) {
            ActivityHistory.shared.log(.micro, .automatic)
        }
        if monitored != nil, extraTime == .invalid {
            extraTime = UIApplication.shared.beginBackgroundTask(withName: "Read Micro log") { [weak self] in
                self?.endExtraTime()
            }
        }
        DeveloperLog.shared.log(.microLink, .discovering)
        peripheral.discoverServices([service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        if selected === peripheral { stop(String(localized: "Couldn’t connect. Close MySleepDash and retry."), issue: .bluetooth) }
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard selected === peripheral else { return }
        if reconnect && error == nil { connect() }
        else if monitored != nil, !busy {
            ActivityHistory.shared.log(.micro, .lost)
            timing.lostLink(at: .now)
            selected = nil
            waitForMicro()
        }
        else { stop(String(localized: "The Micro disconnected before we finished reading. Move closer and try again."), issue: .disconnected) }
    }

    private func reconnectForCommand(_ device: CBPeripheral) {
        reconnect = true
        central?.cancelPeripheralConnection(device)
        deadline(8,String(localized: "Couldn’t reconnect to the Micro. Move closer and try again."))
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard selected === peripheral, busy, !reconnect else { return }
        guard error == nil, let value = peripheral.services?.first(where:{ $0.uuid == service }) else {
            stop(String(localized: "Your Micro connected, but we couldn’t find its saved nights."), issue: .bluetooth); return
        }
        DeveloperLog.shared.log(.microLink, .verifying)
        peripheral.discoverCharacteristics([input,output],for:value)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard selected === peripheral, busy, !reconnect else { return }
        guard error == nil, let list = service.characteristics,
              let write = list.first(where:{ $0.uuid == input && $0.properties.contains(.write) }),
              let notify = list.first(where:{ $0.uuid == output && $0.properties.contains(.notify) }) else {
            stop(String(localized: "This version of the Micro isn’t supported yet."), issue: .bluetooth); return
        }
        DeveloperLog.shared.log(.microLink, .ready)
        writer = write
        peripheral.setNotifyValue(true,for:notify)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard selected === peripheral, characteristic.uuid == output, !sent, let writer else { return }
        guard error == nil, characteristic.isNotifying else { stop(String(localized: "Couldn’t receive data from the Micro. Make sure MySleepDash is closed."), issue: .bluetooth); return }
        sent = true
        DeveloperLog.shared.log(.microLink, .subscribed)
        transfer = DeveloperLog.shared.begin(.microRead)
        ActivityHistory.shared.log(.micro, .requested)
        status = String(localized: "Requesting stored sessions…")
        peripheral.writeValue(command,for:writer,type:.withResponse)
        deadline(90, String(localized: "The read took too long. Please try again."), .deviceRead)
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        if selected === peripheral, error != nil { stop(String(localized: "The Micro declined the read."), issue: .deviceRead) }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard selected === peripheral, characteristic.uuid == output, sent, !reconnect else { return }
        guard error == nil, let data = characteristic.value, reply.count + data.count <= 1_000_000 else {
            stop(String(localized: "The Micro returned an incomplete log."), issue: .deviceRead); return
        }
        if reply.isEmpty { DeveloperLog.shared.log(.microRead, .ready, operation: transfer) }
        reply.append(data)
        status = String(localized: "Reading your saved nights…")
        silence?.cancel()
        silence = Task { [weak self] in
            do { try await Task.sleep(for:.seconds(2)) } catch { return }
            self?.finish()
        }
    }

    private func finish() {
        guard let selected else { return }
        if let transfer {
            DeveloperLog.shared.finish(transfer, .succeeded)
            self.transfer = nil
        }
        let operation = DeveloperLog.shared.begin(.microDecode)
        do {
            if command == Data("R01\r\n".utf8) {
                let fields = String(decoding:reply,as:UTF8.self).split(whereSeparator:\.isNewline)
                command = try TranscendLog.request(argument: fields.count >= 2 ? String(fields[1]) : "")
                DeveloperLog.shared.finish(operation, .ready)
                reconnectForCommand(selected)
            } else {
                let data = reply
                let report = try TranscendLog.archive(reply:data,zone:.current)
                DeveloperLog.shared.finish(operation, .succeeded, count: report.nights.count)
                ActivityHistory.shared.log(.micro, .succeeded)
                if let monitored, selected.identifier == monitored.device {
                    // Leave an idle link. A dropped link re-arms one pending
                    // connect, rather than polling the entire log overnight.
                    resetTransfer()
                    failures = 0
                    timing.finished(at: .now)
                    status = String(localized: "Connected")
                    library?.receivedMicro(report, from: monitored)
                    endExtraTime()
                } else {
                    resultID = selected.identifier
                    stop(String(localized: "Read complete."))
                    result = report
                }
            }
        } catch {
            DeveloperLog.shared.finish(operation, .failure(error), issue: .deviceRead)
            stop(error.localizedDescription, issue: .deviceRead)
        }
    }
}
