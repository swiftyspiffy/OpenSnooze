import Foundation
import Security
import MQTT
import UIKit

@MainActor @Observable final class HomeHub {
    static let shared = HomeHub()
    private(set) var destinations = [HomeSharing]()
    private(set) var loadFailed = false
    var problem: Bool { loadFailed || destinations.contains { $0.problem != nil } }
    var nightly: [HomeSettings] { destinations.compactMap { $0.settings }.filter { $0.sendNights } }

    private var observedLink: Bool?
    private var linkKey: String?

    init() { reload() }

    private(set) var paused = false

    func stopSharing() throws {
        let disabled = try Self.pauseAll()
        cancel()
        destinations = disabled.map(make)
        loadFailed = false
        paused = !disabled.isEmpty
    }

    private static func pauseAll() throws -> [HomeSettings] {
        var entries = try HomeKeychain.load()
        for index in entries.indices { entries[index].disableSharing() }
        if !entries.isEmpty { try HomeKeychain.save(entries) }
        return entries
    }

    func reload() {
        do {
            if InstallConsent.needsReset("home") {
                try stopSharing()
                InstallConsent.didReset("home")
            } else {
                destinations = try HomeKeychain.load().map(make)
            }
            loadFailed = false
            if let observedLink { connected(observedLink, key: linkKey) }
        } catch { loadFailed = true; ActivityHistory.shared.log(.home, .storage) }
    }

    private func make(_ settings: HomeSettings) -> HomeSharing {
        let file = URL.applicationSupportDirectory.appending(path: "Therapy/queue-" + settings.channel + ".json")
        return HomeSharing(load: { settings }, persist: { updated in
            var all = try HomeKeychain.load()
            all.removeAll { $0.channel == settings.channel }
            if let updated {
                try updated.validateUnique(in: all)
                all.append(updated)
            }
            try HomeKeychain.save(all)
        }, file: file, transmit: Self.transfer)
    }

    func add(_ settings: HomeSettings) throws {
        _ = try settings.destination()
        var all = try HomeKeychain.load()
        try settings.validateUnique(in: all)
        all.append(settings)
        try HomeKeychain.save(all)
        let destination = make(settings)
        destinations.append(destination)
        if let observedLink { destination.connection(observedLink, key: linkKey) }
        ActivityHistory.shared.log(.home, .saved, route: settings.route, destination: settings.channel)
    }

    func remove(_ home: HomeSharing) {
        if home.save(nil) { destinations.removeAll { $0 === home } }
    }

    func resume() {
        if loadFailed { reload() }
        for destination in destinations { destination.resume() }
    }
    func cancel() { for destination in destinations { destination.cancel() } }
    func installed(_ archive: Archive, key: String?) { for destination in destinations { destination.installed(archive, key: key) } }
    func session(active: Bool, key: String?, end: SessionEnd) {
        for destination in destinations { destination.session(active: active, key: key, end: end) }
    }
    func connected(_ value: Bool, refresh: Bool = false, key: String?) {
        linkKey = key
        observedLink = value
        for home in destinations { home.connection(value, refresh: refresh, key: key) }
    }
    func live(_ reading: LiveReadings, key: String?) { for destination in destinations { destination.live(reading, key: key) } }

    nonisolated static func transfer(_ settings: HomeSettings, _ message: HomeMessage) async throws {
        try Task.checkCancellation()
        let transfer = Task {
            if settings.route == .mqtt {
                try await HomeMQTT.publish(message, settings: settings)
            } else if case .event(let event) = message {
                try await event.post(to: settings)
            } else {
                throw HomeProblem.broker
            }
        }
        let time = await DeliveryTime(transfer)
        do {
            try await withTaskCancellationHandler { try await transfer.value } onCancel: { transfer.cancel() }
            await time.end()
        } catch {
            await time.end()
            throw error
        }
    }
}

@MainActor private final class DeliveryTime {
    private var id: UIBackgroundTaskIdentifier = .invalid

    init(_ transfer: Task<Void, Error>) {
        id = UIApplication.shared.beginBackgroundTask(withName: "Send smart home update") { [weak self] in
            ActivityHistory.shared.log(.failed, .expired)
            transfer.cancel()
            self?.end()
        }
    }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}

private enum HomeKeychain {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.swiftyspiffy.OpenSnooze.SmartHome",
         kSecAttrAccount as String: "destination"]
    }

    static func load() throws -> [HomeSettings] {
        var request = query
        request[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess, let bytes = result as? Data else { throw HomeProblem.storage }
        if let list = try? JSONDecoder().decode([HomeSettings].self, from: bytes) { return list }
        return [try JSONDecoder().decode(HomeSettings.self, from: bytes)]
    }

    static func save(_ settings: [HomeSettings]) throws {
        guard !settings.isEmpty else {
            let status = SecItemDelete(query as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else { throw HomeProblem.storage }
            return
        }
        let data = try JSONEncoder().encode(settings)
        let update = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if status == errSecSuccess { return }
        guard status == errSecItemNotFound else { throw HomeProblem.storage }
        var request = query
        request[kSecValueData as String] = data
        // A monitored Bluetooth session can end while the screen is locked.
        request[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        guard SecItemAdd(request as CFDictionary, nil) == errSecSuccess else { throw HomeProblem.storage }
    }
}

private enum HomeMQTT {
    private static let disableLogging: Void = { MQTT.Logger.level = .off }()

    static func publish(_ message: HomeMessage, settings: HomeSettings) async throws {
        let url = try settings.destination()
        guard let host = url.host, url.scheme?.lowercased() == "mqtts",
              let port = UInt16(exactly: url.port ?? 8883), port > 0
        else { throw HomeProblem.broker }
        let publication = try message.publication(for: settings)
        let endpoint = Endpoint.tls(host: host, port: port, tls: TLSOptions(minVersion: .v1_2))
        let user = settings.username.isEmpty ? nil : settings.username
        let pass = settings.password.isEmpty ? nil : settings.password
        _ = disableLogging
        let client = MQTTClient.V3(endpoint)
        client.config.connectTimeout = 8
        client.config.publishTimeout = 5
        client.config.pingEnabled = false
        let deadline = Task {
            do { try await Task.sleep(for: .seconds(15)) } catch { return }
            client.close()
        }
        defer {
            deadline.cancel()
            client.close()
        }
        try await withTaskCancellationHandler {
            try Task.checkCancellation()
            _ = try await client.open(Identity(username: user, password: pass)).wait()
            try Task.checkCancellation()
            try await client.publish(to: publication.topic, payload: publication.body, qos: .atLeastOnce,
                                     retain: publication.retain).wait()
        } onCancel: { client.close() }
    }
}
