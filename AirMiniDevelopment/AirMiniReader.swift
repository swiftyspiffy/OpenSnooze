#if AIRMINI_ACCESSORY
import Foundation
import Observation
import ExternalAccessory
import Security
import CryptoKit
import AirMiniKit

/// iOS must expose ResMed's accessory to this app. Use the
/// low-level transport so the SDK's UI, logging, defaults and stores stay unused.
@MainActor @Observable final class AirMiniReader {
    private(set) var devices: [EAAccessory] = []
    private(set) var selected: EAAccessory?
    private(set) var paired = false
    private(set) var progress: String?
    private(set) var problem: String?
    private(set) var report: Archive?
    var pin = ""

    private let service = AirMiniRequirements.rpcProtocol
    private var transport: EATransport?
    private var client: AirMiniDevice?
    private var timer: Task<Void, Never>?
    private var log = AirMiniLog()
    private var streams = AirMiniAccessory.Streams()
    private(set) var issue: AppIssue?
    private(set) var details: AirMiniAccessory.Details?
    private var generation = UUID()

    func find() {
        stop()
        ActivityHistory.shared.log(.mini, .scanning)
        _ = discovery()
        guard devices.isEmpty else { return }
        progress = String(localized: "Choose your AirMini in the Bluetooth list.", table: "AirMini")
        let id = generation
        EAAccessoryManager.shared().showBluetoothAccessoryPicker(withNameFilter: nil) { [weak self] error in
            let picked = error == nil
            Task { @MainActor in
                guard let self, self.generation == id else { return }
                // The picker can finish before iOS publishes the accessory protocol.
                var outcome = AirMiniAccessory.unavailable
                for attempt in 0...6 {
                    guard self.generation == id else { return }
                    outcome = self.discovery()
                    if !self.devices.isEmpty || !picked || attempt == 6 { break }
                    try? await Task.sleep(for: .milliseconds(400))
                }
                self.progress = nil
                if self.devices.isEmpty {
                    self.stop(outcome.message, issue: .scan, detail: outcome == .unavailable ? .unavailable :
                                outcome == .empty ? .pending : .mismatch)
                }
            }
        }
    }

    private func discovery() -> AirMiniAccessory {
        devices = []
        var outcome = AirMiniAccessory.unavailable
        for device in EAAccessoryManager.shared().connectedAccessories where device.isConnected {
            let known = device.manufacturer.localizedCaseInsensitiveContains("resmed") ||
                AirMiniGATT.label(for: device.name) != nil
            let kind = AirMiniAccessory.identify(protocols: device.protocolStrings, resMed: known)
            switch kind {
            case .rpc: devices.append(device)
            case .simplicityOnly: outcome = kind
            case .empty, .unsupported: if outcome == .unavailable { outcome = kind }
            case .unavailable: break
            }
        }
        return devices.isEmpty ? outcome : .rpc
    }

    func choose(_ accessory: EAAccessory) {
        stop()
        selected = accessory
        do { paired = try credential() != nil }
        catch { stop(String(localized: "Can’t access the pairing in Keychain. Unlock this device and try again."), issue: .key) }
    }

    private static var openFailure: String {
        String(localized: "iOS couldn’t open both AirMini streams. Close the AirMini app and try again.", table: "AirMini")
    }

    func start(zone: TimeZone, checkOnly: Bool = false) {
        guard progress == nil, !checkOnly || paired else { return }
        guard let selected, selected.isConnected else {
            stop(String(localized: "The Bluetooth connection ended. Move closer and try again."), issue: .disconnected)
            return
        }
        let access = AirMiniAccessory.identify(protocols: selected.protocolStrings, resMed: true)
        guard access == .rpc else { stop(access.message, issue: .bluetooth); return }
        details = nil
        let transport = EATransport()
        let client = AirMiniDevice(transport: transport)
        self.transport = transport
        self.client = client
        let id = generation
        // A receive callback can deliver the final row and close this
        // reader synchronously. Keep the kit's client alive through feed().
        let feed = transport.onReceive
        transport.onReceive = { [weak client] bytes in
            guard let client else { return }
            withExtendedLifetime(client) { feed?(bytes) }
        }
        transport.onClose = { [weak self] in
            guard let self, self.generation == id else { return }
            if self.streams.ready {
                self.stop(String(localized: "The Bluetooth connection ended. Move closer and try again."), issue: .disconnected)
            } else { self.stop(Self.openFailure, issue: .bluetooth) }
        }
        transport.onLog = { [weak self, weak client] notice in
            guard let self, self.generation == id, let client, self.streams.opened(notice) else { return }
            self.transport?.onLog = nil
            self.authenticate(client, id: id, zone: zone, checkOnly: checkOnly)
        }
        progress = String(localized: "Connecting…")
        ActivityHistory.shared.log(.mini, .connecting)
        // Only retry creating EASession. An allocated session alone doesn't
        // mean its input and output have opened. Never resubmit a PIN.
        timer = Task { [weak self] in
            guard let self else { return }
            for attempt in 0...5 {
                guard self.generation == id else { return }
                if transport.open(accessory: selected, protocolString: self.service) {
                    if !self.streams.ready { self.armTimeout(message: Self.openFailure, issue: .bluetooth) }
                    return
                }
                guard selected.isConnected, attempt < 5 else { break }
                do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            }
            self.stop(Self.openFailure, issue: .bluetooth)
        }
    }

    private func authenticate(_ client: AirMiniDevice, id: UUID, zone: TimeZone, checkOnly: Bool) {
        progress = String(localized: "Verifying connection…")
        ActivityHistory.shared.log(.mini, .verifying)
        armTimeout(message: String(localized: "Connection timed out. Check Bluetooth and retry."), issue: .pairing)
        let reconnecting = paired
        let completion: (Result<String, Error>) -> Void = { [weak self] response in
            guard let self, self.generation == id else { return }
            guard case .success(let value) = response else {
                self.stop(reconnecting
                    ? String(localized: "The saved pairing was rejected. Select your AirMini again, forget the pairing and pair again.", table: "AirMini")
                    : String(localized: "Check the four digits on the back of your AirMini and try again.", table: "AirMini"),
                    issue: reconnecting ? .savedPairing : .code)
                return
            }
            if !reconnecting {
                do { try self.remember(value) }
                catch { self.stop(String(localized: "The pairing couldn’t be saved on this device."), issue: .key); return }
            }
            ActivityHistory.shared.log(.mini, .ready)
            if checkOnly { self.checkMachine(id) }
            else { self.sync(id, zone: zone) }
        }
        defer { pin = "" }
        do {
            if let key = try credential(), paired {
                client.reconnect(masterPairKeyHex: key, completion)
            } else if !paired, pin.count == 4, pin.allSatisfy({ $0.isASCII && $0.isNumber }) {
                client.pair(pin: pin, completion)
            } else { stop(String(localized: "Couldn’t verify the machine. No new pairing was saved."), issue: .pairing) }
        } catch { stop(String(localized: "Can’t access the pairing in Keychain. Unlock this device and try again."), issue: .key) }
    }

    // Separate from the night request. The kit returns whole profiles with
    // FGState. Never display, persist or log any profile or device identifier.
    private func checkMachine(_ id: UUID) {
        progress = String(localized: "Checking therapy status")
        armTimeout()
        client?.getVersion { [weak self] result in
            guard let self, self.generation == id else { return }
            let version = try? AirMiniAccessory.Details.software(result.get())
            self.armTimeout()
            self.client?.getSettings { [weak self] result in
                guard let self, self.generation == id else { return }
                let state = try? AirMiniAccessory.Details.status(result.get())
                self.stop()
                self.details = .init(version: version, state: state)
            }
        }
    }

    private func sync(_ id: UUID, zone: TimeZone) {
        progress = String(localized: "Reading your nights. Keep this screen open.")
        log = AirMiniLog()
        armTimeout(until: log.deadline)
        client?.onNotify = { [weak self] method, payload in
            guard let self, self.generation == id, method == "LoggedData" else { return }
            do {
                if try self.log.receive(payload) { try self.checkProgress(zone: zone) }
            } catch { self.failRead(error) }
        }
        // libairmini owns the RPC id and only calls this completion for its
        // matching response. A retry always uses a new connection generation.
        client?.getLoggedData(AirMiniLog.Channel.allCases.map(\.rawValue), fromISO: AirMiniLog.historyStart()) { [weak self] response in
            guard let self, self.generation == id else { return }
            do {
                try self.log.acceptChannels(response.get())
                try self.checkProgress(zone: zone)
            } catch { self.failRead(error) }
        }
    }

    private func failRead(_ error: Error) {
        let problem = error as? AirMiniLog.Problem ?? .invalid
        stop(problem.errorDescription, issue: .deviceRead)
    }

    private func checkProgress(zone: TimeZone) throws {
        guard log.finished else { armTimeout(until: log.deadline); return }
        let result = try log.report(zone: zone)
        stop()
        report = result
    }

    private func armTimeout(until deadline: ContinuousClock.Instant = .now.advanced(by: .seconds(35)),
                            message: String? = AirMiniLog.Problem.timeout.errorDescription, issue: AppIssue = .deviceRead) {
        timer?.cancel()
        let id = generation
        timer = Task { [weak self] in
            do { try await Task.sleep(until: deadline, clock: .continuous) } catch { return }
            guard let self, self.generation == id, !Task.isCancelled else { return }
            self.stop(message, issue: issue, detail: .timedOut)
        }
    }

    func stop(_ message: String? = nil, issue: AppIssue? = nil, detail: ActivityDetail = .failed) {
        if let issue, progress != nil || self.issue != issue {
            ActivityHistory.shared.log(.mini, detail, issue: issue)
        }
        self.issue = issue
        generation = UUID()
        timer?.cancel()
        timer = nil
        client?.onNotify = nil
        transport?.onLog = nil
        transport?.onClose = nil
        transport?.onReceive = nil
        transport?.close()
        client = nil
        transport = nil
        devices = []
        selected = nil
        paired = false
        progress = nil
        report = nil
        pin = ""
        streams = AirMiniAccessory.Streams()
        details = nil
        log = AirMiniLog()
        problem = message
    }

    // Keep the credential on this device, separate from AirSense 11 and all exports.
    private var query: [String: Any]? {
        guard let serial = selected?.serialNumber, !serial.isEmpty else { return nil }
        let account = Data(SHA256.hash(data: Data(serial.utf8))).base64EncodedString()
        return [kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: "com.swiftyspiffy.OpenSnooze.AirMini",
                kSecAttrAccount as String: account]
    }

    private func credential() throws -> String? {
        guard var item = query else { return nil }
        item[kSecReturnData as String] = true
        var value: CFTypeRef?
        let status = SecItemCopyMatching(item as CFDictionary, &value)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = value as? Data,
              let key = String(data: data, encoding: .ascii), key.count == 64, key.allSatisfy(\.isHexDigit)
        else { throw AirMiniLog.Problem.invalid }
        return key
    }

    private func remember(_ response: String) throws {
        guard var item = query else { return } // No stable identifier. Don't persist a key.
        struct Pairing: Decodable { let masterPairKey: String }
        let key = try JSONDecoder().decode(Pairing.self, from: Data(response.utf8)).masterPairKey
        guard key.count == 64, key.allSatisfy(\.isHexDigit) else { throw AirMiniLog.Problem.invalid }
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        item[kSecValueData as String] = Data(key.utf8)
        guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw AirMiniLog.Problem.invalid }
    }

    func forget() {
        guard let query, SecItemDelete(query as CFDictionary) == errSecSuccess else {
            stop(String(localized: "Couldn’t remove this saved pairing."), issue: .key)
            return
        }
        paired = false
    }
}
#endif
