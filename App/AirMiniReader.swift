#if !targetEnvironment(macCatalyst)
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
    private var reading = false
    private var generation = UUID()

    func find() {
        stop()
        devices = connected()
        guard devices.isEmpty else { return }
        progress = String(localized: "Choose your AirMini in the Bluetooth list.")
        let id = generation
        EAAccessoryManager.shared().showBluetoothAccessoryPicker(withNameFilter: nil) { [weak self] error in
            let picked = error == nil
            Task { @MainActor in
                guard let self, self.generation == id else { return }
                // The picker can finish before iOS publishes the accessory protocol.
                for attempt in 0...6 {
                    guard self.generation == id else { return }
                    self.devices = self.connected()
                    if !self.devices.isEmpty || !picked || attempt == 6 { break }
                    try? await Task.sleep(for: .milliseconds(400))
                }
                self.progress = nil
                if self.devices.isEmpty {
                    self.problem = String(localized: "No AirMini is available to OpenSnooze. Close the AirMini app and try again, or use a Dashboard screenshot.")
                }
            }
        }
    }

    private func connected() -> [EAAccessory] {
        EAAccessoryManager.shared().connectedAccessories.filter { $0.isConnected && $0.protocolStrings.contains(service) }
    }

    func choose(_ accessory: EAAccessory) {
        stop()
        selected = accessory
        do { paired = try credential() != nil }
        catch { stop(String(localized: "Can’t access the pairing in Keychain. Unlock this device and try again.")) }
    }

    func start(zone: TimeZone) {
        guard let selected, progress == nil, selected.isConnected, selected.protocolStrings.contains(service) else {
            stop(String(localized: "The Bluetooth connection ended. Move closer and try again."))
            return
        }
        let transport = EATransport()
        let client = AirMiniDevice(transport: transport)
        self.transport = transport
        self.client = client
        let id = generation
        transport.onClose = { [weak self] in
            guard let self, self.generation == id else { return }
            self.stop(String(localized: "The Bluetooth connection ended. Move closer and try again."))
        }
        progress = String(localized: "Connecting…")
        // A newly paired accessory can be listed before EASession is ready.
        // Retry only opening the transport, never submitting the code.
        timer = Task { [weak self] in
            guard let self else { return }
            for attempt in 0...5 {
                guard self.generation == id else { return }
                if transport.open(accessory: selected, protocolString: self.service) {
                    self.authenticate(client, id: id, zone: zone)
                    return
                }
                guard selected.isConnected, attempt < 5 else { break }
                do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            }
            self.stop(String(localized: "Couldn’t connect. Wait until your session ends, close the AirMini app, and try again."))
        }
    }

    private func authenticate(_ client: AirMiniDevice, id: UUID, zone: TimeZone) {
        armTimeout()
        let reconnecting = paired
        let completion: (Result<String, Error>) -> Void = { [weak self] response in
            guard let self, self.generation == id else { return }
            guard case .success(let value) = response else {
                self.stop(reconnecting
                    ? String(localized: "The saved pairing was rejected. Select your AirMini again, forget the pairing and pair again.")
                    : String(localized: "Check the four digits on the back of your AirMini and try again."))
                return
            }
            if !reconnecting {
                do { try self.remember(value) }
                catch { self.stop(String(localized: "The pairing couldn’t be saved on this device.")); return }
            }
            self.sync(id, zone: zone)
        }
        defer { pin = "" }
        do {
            if let key = try credential(), paired {
                client.reconnect(masterPairKeyHex: key, completion)
            } else if !paired, pin.count == 4, pin.allSatisfy({ $0.isASCII && $0.isNumber }) {
                client.pair(pin: pin, completion)
            } else { stop(String(localized: "Couldn’t verify the machine. No new pairing was saved.")) }
        } catch { stop(String(localized: "Can’t access the pairing in Keychain. Unlock this device and try again.")) }
    }

    private func sync(_ id: UUID, zone: TimeZone) {
        progress = String(localized: "Reading your nights. Keep this screen open.")
        client?.onNotify = { [weak self] method, payload in
            guard let self, self.generation == id, method == "LoggedData" else { return }
            do {
                try self.log.receive(payload)
                try self.checkProgress(zone: zone)
            } catch {
                self.stop((error as? AirMiniLog.Problem)?.errorDescription ?? AirMiniLog.Problem.invalid.errorDescription)
            }
        }
        client?.getLoggedData(AirMiniLog.Channel.allCases.map(\.rawValue), fromISO: AirMiniLog.historyStart()) { [weak self] response in
            guard let self, self.generation == id else { return }
            do {
                try self.log.acceptChannels(response.get())
                self.reading = true
                try self.checkProgress(zone: zone)
            } catch {
                self.stop((error as? AirMiniLog.Problem)?.errorDescription ??
                          String(localized: "Couldn’t connect. Wait until your session ends, close the AirMini app, and try again."))
            }
        }
    }

    private func checkProgress(zone: TimeZone) throws {
        guard reading && log.finished else { armTimeout(); return }
        let result = try log.report(zone: zone)
        stop()
        report = result
    }

    private func armTimeout() {
        timer?.cancel()
        timer = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(35)) } catch { return }
            self?.stop(String(localized: "The read took too long. Please try again."))
        }
    }

    func stop(_ message: String? = nil) {
        generation = UUID()
        timer?.cancel()
        timer = nil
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
        reading = false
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
            stop(String(localized: "Couldn’t remove this saved pairing."))
            return
        }
        paired = false
    }
}
#endif
