#if DEBUG && AIRMINI_ACCESSORY
import Foundation
import Observation
import ExternalAccessory
import Security
import CryptoKit
import AirMiniKit

/// Development only. iOS must expose ResMed's accessory to this app. Use the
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
        progress = "Choose your AirMini in the Bluetooth list."
        let id = generation
        EAAccessoryManager.shared().showBluetoothAccessoryPicker(withNameFilter: nil) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.generation == id else { return }
                self.devices = self.connected()
                self.progress = nil
                if self.devices.isEmpty {
                    self.problem = "No AirMini is available to OpenSnooze. Close the AirMini app and try again, or use a Dashboard screenshot."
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
        catch { stop("Unlock this device and try again to check your saved pairing.") }
    }

    func start() {
        guard let selected, progress == nil, selected.isConnected, selected.protocolStrings.contains(service) else {
            stop("Your AirMini disconnected. Find it again.")
            return
        }
        let transport = EATransport()
        let client = AirMiniDevice(transport: transport)
        self.transport = transport
        self.client = client
        let id = generation
        transport.onClose = { [weak self] in
            guard let self, self.generation == id else { return }
            self.stop("The connection closed. Move closer and try again.")
        }
        guard transport.open(accessory: selected, protocolString: service) else {
            stop("iOS couldn’t open the AirMini connection. Close its other app and try again.")
            return
        }
        progress = "Connecting to AirMini…"
        armTimeout()
        let reconnecting = paired
        let completion: (Result<String, Error>) -> Void = { [weak self] response in
            guard let self, self.generation == id else { return }
            guard case .success(let value) = response else {
                self.stop(reconnecting ? "Check your AirMini. If the saved pairing changed, forget it here and pair again." : "Check the four digits on the back of your AirMini and try again.")
                return
            }
            if !reconnecting {
                do { try self.remember(value) }
                catch { self.stop("The pairing couldn’t be saved on this device."); return }
            }
            self.sync(id)
        }
        defer { pin = "" }
        do {
            if let key = try credential(), paired {
                client.reconnect(masterPairKeyHex: key, completion)
            } else if !paired, pin.count == 4, pin.allSatisfy({ $0.isASCII && $0.isNumber }) {
                client.pair(pin: pin, completion)
            } else { stop("Choose the machine again to check its pairing.") }
        } catch { stop("The saved pairing is unavailable. Unlock this device and try again.") }
    }

    private func sync(_ id: UUID) {
        progress = "Reading up to 30 days. Keep this screen open."
        client?.onNotify = { [weak self] method, payload in
            guard let self, self.generation == id, method == "LoggedData" else { return }
            do {
                try self.log.receive(payload)
                try self.checkProgress()
            } catch { self.stop("Couldn’t read these nights. Nothing was imported.") }
        }
        client?.getLoggedData(AirMiniLog.Channel.allCases.map(\.rawValue), fromISO: AirMiniLog.historyStart()) { [weak self] response in
            guard let self, self.generation == id else { return }
            do {
                try self.log.acceptChannels(response.get())
                self.reading = true
                try self.checkProgress()
            } catch { self.stop("AirMini couldn’t start the read. Try after your session ends.") }
        }
    }

    private func checkProgress() throws {
        guard reading && log.finished else { armTimeout(); return }
        let result = try log.report(zone: .current)
        stop()
        report = result
    }

    private func armTimeout() {
        timer?.cancel()
        timer = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(35)) } catch { return }
            self?.stop("The AirMini stopped responding. No partial data was saved.")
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
            stop("Couldn’t remove this saved pairing.")
            return
        }
        paired = false
    }
}
#endif
