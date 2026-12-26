import CryptoKit
import Network
import Observation
import Security
import UIKit

/// Only the phone creates an item. An iPad or Mac waiting for Keychain must never
/// race the phone by creating a competing key in a temporarily empty account.
@MainActor private enum PairingKey {
    static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.swiftyspiffy.OpenSnooze.Nearby",
        kSecAttrAccount as String: "pairing-v1",
        kSecAttrSynchronizable as String: true
    ]

    // Keep the original iCloud item unlocked-only on every device. This copy
    // cannot sync, migrate in a backup or be accessed before the first unlock.
    static let localQuery: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.swiftyspiffy.OpenSnooze.Nearby",
        kSecAttrAccount as String: "locked-sync-v1",
        kSecAttrSynchronizable as String: false
    ]

    static func setLocal(_ key: Data?) throws {
        guard let key else {
            let result = SecItemDelete(localQuery as CFDictionary)
            guard result == errSecSuccess || result == errSecItemNotFound else { throw NearbyFailure.unavailable }
            return
        }
        let fields: [String: Any] = [
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: key
        ]
        let result = SecItemAdd(localQuery.merging(fields) { _, v in v } as CFDictionary, nil)
        if result == errSecDuplicateItem {
            guard SecItemUpdate(localQuery as CFDictionary, fields as CFDictionary) == errSecSuccess
            else { throw NearbyFailure.unavailable }
        } else if result != errSecSuccess { throw NearbyFailure.unavailable }
    }

    static func local() -> Data? {
        var request = localQuery
        request[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    static func load(create: Bool = false) throws -> Data? {
        var request = query
        request[kSecReturnData as String] = true
        var item: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &item)
        if status == errSecItemNotFound {
            guard create else { return nil }
            var bytes = Data(count: 32)
            guard bytes.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, 32, $0.baseAddress!) }) == errSecSuccess
            else { throw NearbyFailure.unavailable }
            var contents = query
            contents[kSecValueData as String] = bytes
            contents[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlocked
            let result = SecItemAdd(contents as CFDictionary, nil)
            if result == errSecDuplicateItem { return try load() }
            guard result == errSecSuccess else { throw NearbyFailure.unavailable }
            return bytes
        }
        guard status == errSecSuccess, let key = item as? Data, key.count == 32 else { throw NearbyFailure.unavailable }
        return key
    }
}

@MainActor @Observable final class NearbySync {
    enum State: Equatable {
        case off, paused, storage, keychain, looking, connecting, exchanging, current, retrying, network, changed, tooLarge, conflict
    }

    @ObservationIgnored weak var library: Library?
    private let binding: URL
    private let receipt: URL
    @ObservationIgnored private lazy var background = NearbyBackground(self)
    @ObservationIgnored private var locking = false
    @ObservationIgnored private var pendingSince: Date?
    @ObservationIgnored private var sentRevision: UUID?
    private static let allowLocked = "nearby.locked"
    private(set) var lockedEnabled = UserDefaults.standard.bool(forKey: allowLocked)
    var protectionProblem = false
    private static let allowBackground = "nearby.background"
    private(set) var backgroundEnabled = !ProcessInfo.processInfo.isMacCatalystApp && UserDefaults.standard.bool(forKey: allowBackground)
    private static let optIn = "nearby.enabled"
    private(set) var enabled = UserDefaults.standard.bool(forKey: optIn)
    private(set) var state = State.off {
        didSet {
            guard state != oldValue else { return }
            let detail: ActivityDetail = switch state {
            case .off: .disabled
            case .paused: .deferred
            case .storage: .storage
            case .keychain: .locked
            case .looking: .scanning
            case .connecting: .connecting
            case .exchanging: .verifying
            case .current: .succeeded
            case .retrying: .pending
            case .network: .unreachable
            case .changed: .superseded
            case .tooLarge: .tooLarge
            case .conflict: .mismatch
            }
            DeveloperLog.shared.log(.nearby, detail)
        }
    }
    private(set) var lastSuccess: Date?
    let phone = UIDevice.current.userInterfaceIdiom == .phone
    @ObservationIgnored private var activeWindows = Set<UUID>()
    @ObservationIgnored private var listener: NWListener?
    @ObservationIgnored private var browser: NWBrowser?
    @ObservationIgnored private var connection: NWConnection?
    @ObservationIgnored private var worker: Task<Void, Never>?
    @ObservationIgnored private var retry: Task<Void, Never>?
    @ObservationIgnored private var attempts = 0
    @ObservationIgnored private var candidate = 0
    @ObservationIgnored private var resume = NearbyResume()

    init(directory: URL) {
        binding = directory.appending(path: "nearby.binding")
        receipt = directory.appending(path: "nearby.receipt")
    }

    private func writeBinding(_ data: Data) throws {
        try LocalFile.prepare(binding.deletingLastPathComponent())
        try data.write(to: binding, options: LocalFile.options())
    }

    private var unlocked: Bool { !locking && UIApplication.shared.isProtectedDataAvailable }

    private func lockedKey() -> Data? {
        guard lockedEnabled, !unlocked else { return nil }
        return NearbyAccess.localKey(sync: enabled, background: backgroundEnabled, lockedSync: lockedEnabled,
                                     unlocked: unlocked, binding: try? Data(contentsOf: binding),
                                     credential: PairingKey.local())
    }

    private func transferKey(create: Bool = false) throws -> Data? {
        if unlocked { return try PairingKey.load(create: create) }
        return lockedKey()
    }

    var canReadReports: Bool { unlocked || lockedKey() != nil }
    private var available: Bool { enabled && canReadReports }

    // A restored preference alone must never reduce file protection.
    var useLockedStorage: Bool {
        guard enabled, backgroundEnabled, lockedEnabled, let key = PairingKey.local(),
              let saved = try? Data(contentsOf: binding) else { return false }
        return saved == Data(SHA256.hash(data: key))
    }

    var reportOptions: Data.WritingOptions {
        LocalFile.options(useLockedStorage ? .completeFileProtectionUntilFirstUserAuthentication : .completeFileProtection)
    }

    @discardableResult
    func setLockedEnabled(_ value: Bool) -> Bool {
        guard value != lockedEnabled else { return true }
        do {
            guard let library else { throw NearbyFailure.unavailable }
            if value {
                guard enabled, backgroundEnabled, unlocked, !activeWindows.isEmpty, lastSuccess != nil,
                      let key = try PairingKey.load(), try Data(contentsOf: binding) == Data(SHA256.hash(data: key))
                else { throw NearbyFailure.keyChanged }
                try PairingKey.setLocal(key)
                do { try library.changeReportProtection(allowLocked: true, extra: [binding, receipt]) }
                catch { try? PairingKey.setLocal(nil); throw error }
            } else {
                try library.changeReportProtection(allowLocked: false, extra: [binding, receipt])
                try PairingKey.setLocal(nil)
            }
            lockedEnabled = value
            UserDefaults.standard.set(value, forKey: Self.allowLocked)
            ActivityHistory.shared.log(.history, value ? .enabled : .disabled)
            if !value && !unlocked { endBackground() }
            return true
        } catch {
            ActivityHistory.shared.log(.history, .storage, issue: .save)
            protectionProblem = true
            return false
        }
    }

    private func validateLocalKey() {
        guard lockedEnabled, unlocked else { return }
        guard useLockedStorage, let key = try? PairingKey.load(), PairingKey.local() == key else {
            stop()
            background.finish()
            background.discovery.disable()
            setLockedEnabled(false)
            return
        }
    }

    private var ready: Bool {
        available && (!activeWindows.isEmpty || (backgroundEnabled && background.running))
    }

    var canStartBackground: Bool {
        available && backgroundEnabled && activeWindows.isEmpty && library?.canSyncNearby == true
    }

    func registerBackgroundRefresh() {
        validateLocalKey()
        background.register()
    }

    func setBackgroundEnabled(_ value: Bool) {
        guard !value || (!ProcessInfo.processInfo.isMacCatalystApp && available && lastSuccess != nil && !activeWindows.isEmpty) else { return }
        if !value && !setLockedEnabled(false) { return }
        backgroundEnabled = value
        UserDefaults.standard.set(value, forKey: Self.allowBackground)
        if value {
            background.schedule()
            updateDiscovery()
        } else {
            pendingSince = nil
            background.disable()
            if activeWindows.isEmpty { stop() }
        }
    }

    func protectionChanged(available: Bool) {
        locking = !available
        if available {
            validateLocalKey()
            defer { pendingSince = nil }
            if !activeWindows.isEmpty {
                if backgroundEnabled { updateDiscovery() }
                startIfIdle()
            } else if let found = pendingSince, Date.now.timeIntervalSince(found) < 60 {
                requestBackgroundSync()
            }
        } else if let key = lockedKey() {
            // Keep an authorized transfer alive through screen lock. Also arm
            // the filtered scan if UIKit's scene callback hasn't run yet.
            background.discovery.update(NearbyDiscovery(key: key, phone: phone), foreground: false)
        } else {
            background.discovery.stopAdvertising()
            stop()
            background.finish()
            state = enabled ? .paused : .off
        }
    }

    func localReportChanged() {
        guard backgroundEnabled else { return }
        if activeWindows.isEmpty { requestBackgroundSync() }
        else if connection == nil { updateDiscovery() }
    }

    func requestBackgroundSync() {
        guard backgroundEnabled else { return }
        guard available else { pendingSince = .now; return }
        guard canStartBackground, !background.running else { return }
        DeveloperLog.shared.log(.nearbyBackground, .requested)
        background.begin()
        if background.running { startIfIdle() }
    }

    func endBackground(expired: Bool = false) {
        if activeWindows.isEmpty {
            stop()
            state = enabled ? .paused : .off
        }
        if background.running { DeveloperLog.shared.log(.nearbyBackground, expired ? .expired : .disabled) }
        background.finish(expired: expired)
    }

    func startIfIdle() {
        if !ready { stop(); state = enabled ? .paused : .off }
        else if listener == nil && browser == nil && worker == nil && retry == nil { start() }
    }

    private func updateDiscovery() {
        guard available, backgroundEnabled, let key = try? transferKey(),
              let saved = try? Data(contentsOf: binding), saved == Data(SHA256.hash(data: key)) else {
            background.discovery.disable()
            return
        }
        background.discovery.update(NearbyDiscovery(key: key, phone: phone), foreground: !activeWindows.isEmpty)
    }

    func window(_ id: UUID, active: Bool) {
        let wasEmpty = activeWindows.isEmpty
        if active { activeWindows.insert(id) } else { activeWindows.remove(id) }
        if wasEmpty != activeWindows.isEmpty {
            validateLocalKey()
            if active {
                background.finish()
            } else if canStartBackground, connection != nil,
                      state == .connecting || state == .exchanging || sentRevision != library?.revision {
                background.begin()
            }
            if backgroundEnabled && available { updateDiscovery() }
        }
        startIfIdle()
    }

    func setEnabled(_ value: Bool) {
        guard setLockedEnabled(false) else { return }
        stop()
        setBackgroundEnabled(false)
        try? FileManager.default.removeItem(at: receipt)
        if value {
            // Restoring UserDefaults alone must never opt another device in.
            do { try writeBinding(Data([1])) }
            catch { state = .storage; return }
        } else {
            try? FileManager.default.removeItem(at: binding)
        }
        enabled = value
        UserDefaults.standard.set(value, forKey: Self.optIn)
        lastSuccess = nil
        attempts = 0
        ActivityHistory.shared.log(.history, value ? .enabled : .disabled)
        if value { start() } else { state = .off }
    }

    func syncNow() {
        stop()
        if backgroundEnabled { updateDiscovery() }
        attempts = 0
        start()
    }

    private func stop(keepBlocks: Bool = false) {
        if !keepBlocks { resume = NearbyResume() }
        retry?.cancel()
        retry = nil
        worker?.cancel()
        worker = nil
        connection?.forceCancel()
        connection = nil
        sentRevision = nil
        listener?.cancel()
        listener = nil
        browser?.cancel()
        browser = nil
    }

    private func schedule(_ reason: State) {
        stop(keepBlocks: ready && !activeWindows.isEmpty && (reason == .retrying || reason == .network))
        guard ready else { return }
        // A peer with a brief background grant normally leaves after one receipt.
        state = state == .current && reason == .retrying ? .looking : reason
        if reason == .changed || reason == .keychain {
            background.discovery.disable()
            validateLocalKey()
        }
        if activeWindows.isEmpty {
            background.finish()
            return
        }
        guard reason != .changed && reason != .tooLarge && reason != .conflict else { return }
        let delay = min(30, 2 << min(attempts, 4))
        attempts += 1
        retry = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            self?.retry = nil
            self?.start()
        }
    }

    private func start() {
        guard ready else { state = enabled ? .paused : .off; return }
        DeveloperLog.shared.log(.nearbyBrowse, .scanning)
        do {
            guard FileManager.default.fileExists(atPath: binding.path) else { setEnabled(false); return }
            let saved = try Data(contentsOf: binding)
            let first = saved == Data([1])
            // A background wake must never enroll a new account or create keys.
            if first && activeWindows.isEmpty { endBackground(); return }
            guard let key = try transferKey(create: phone && first) else {
                schedule(.keychain)
                return
            }
            let hash = Data(SHA256.hash(data: key))
            if first { try writeBinding(hash) }
            else if hash != saved { schedule(.changed); return }
            if lastSuccess == nil, let data = try? Data(contentsOf: receipt) {
                lastSuccess = try? JSONDecoder().decode(Date.self, from: data)
            }
            if activeWindows.isEmpty && backgroundEnabled {
                background.discovery.update(NearbyDiscovery(key: key, phone: phone), foreground: false)
            }
            state = .looking
            if phone { try advertise(key) } else { browse(key) }
        } catch NearbyFailure.unavailable { schedule(.keychain) }
        catch is CocoaError { schedule(.storage) }
        catch { schedule(.retrying) }
    }

    private func advertise(_ key: Data) throws {
        let host = try NWListener(using: NearbyTransport.parameters(key: key))
        host.service = .init(name: UUID().uuidString, type: NearbyTransport.service)
        host.newConnectionHandler = { [weak self, weak host] incoming in
            Task { @MainActor in
                guard let self, let host, host === self.listener, self.ready, self.connection == nil
                else { incoming.cancel(); return }
                self.begin(incoming, key: key)
            }
        }
        host.stateUpdateHandler = { [weak self, weak host] status in
            Task { @MainActor in
                guard let self, let host, host === self.listener, self.connection == nil else { return }
                switch status {
                case .waiting, .failed: self.schedule(.network)
                case .ready: self.state = .looking
                default: break
                }
            }
        }
        listener = host
        host.start(queue: .main)
    }

    private func browse(_ key: Data) {
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true
        parameters.prohibitedInterfaceTypes = [.cellular]
        let search = NWBrowser(for: .bonjour(type: NearbyTransport.service, domain: nil), using: parameters)
        search.stateUpdateHandler = { [weak self, weak search] status in
            Task { @MainActor in
                guard let self, let search, search === self.browser, self.connection == nil else { return }
                switch status {
                case .waiting, .failed: self.schedule(.network)
                case .ready: self.state = .looking
                default: break
                }
            }
        }
        search.browseResultsChangedHandler = { [weak self, weak search] entries, _ in
            Task { @MainActor in
                guard let self, self.ready, let search, search === self.browser,
                      self.connection == nil, !entries.isEmpty else { return }
                let endpoints = entries.map(\.endpoint).sorted { $0.debugDescription < $1.debugDescription }
                let endpoint = endpoints[self.candidate % endpoints.count]
                self.candidate += 1
                do {
                    let link = NWConnection(to: endpoint, using: try NearbyTransport.parameters(key: key))
                    self.begin(link, key: key)
                } catch { self.schedule(.retrying) }
            }
        }
        browser = search
        search.start(queue: .main)
    }

    private func begin(_ link: NWConnection, key: Data) {
        state = .connecting
        connection = link
        link.stateUpdateHandler = { [weak self, weak link] status in
            Task { @MainActor in
                guard let self, let link, self.connection === link else { return }
                switch status {
                case .ready:
                    DeveloperLog.shared.log(.nearbyConnect, .ready)
                    self.connected(link, key: key)
                case .waiting, .failed, .cancelled:
                    DeveloperLog.shared.log(.nearbyConnect, .interrupted)
                    self.schedule(.retrying)
                default: break
                }
            }
        }
        link.start(queue: .main)
        worker = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(15)) } catch { return }
            if let self, self.connection === link, self.state == .connecting { self.schedule(.retrying) }
        }
    }

    private func connected(_ link: NWConnection, key: Data) {
        worker?.cancel()
        worker = Task { [weak self] in
            guard let self, let library else { return }
            let channel = NearbyTransport(connection: link, phone: phone, resume: resume)
            var previous: NearbyTransport.Revisions?
            var exchange: DeveloperLog.Operation?
            do {
                while !Task.isCancelled && connection === link && ready {
                    guard try transferKey() == key else { throw NearbyFailure.keyChanged }
                    guard library.canSyncNearby else { throw NearbyFailure.busy }
                    let revision = library.revision
                    if previous?.local != revision {
                        state = .exchanging
                        exchange = DeveloperLog.shared.begin(.nearbyTurn)
                    }
                    let result = try await channel.exchange(book: library.book, revision: revision, previous: previous) {
                        [weak self] merged in
                        guard let self else { throw CancellationError() }
                        try await self.save(merged, link: link, key: key, revision: revision)
                    }
                    if let operation = exchange {
                        DeveloperLog.shared.finish(operation, Task.isCancelled ? .cancelled : .succeeded)
                        exchange = nil
                    } else if previous != result {
                        DeveloperLog.shared.log(.nearbyTurn, .succeeded)
                    }
                    guard !Task.isCancelled, connection === link else { return }
                    if previous != result {
                        // Only a confirmed initial exchange in the setup screen qualifies.
                        library.support.didSyncNearby(first: lastSuccess == nil,
                                                      inSetup: library.showingNearby && !activeWindows.isEmpty,
                                                      hasSavedReports: library.saved && library.archive?.isSample == false)
                        let stamp = Date.now
                        lastSuccess = stamp
                        try? JSONEncoder().encode(stamp).write(to: receipt, options: reportOptions)
                    }
                    sentRevision = revision
                    background.discovery.stopAdvertising()
                    if activeWindows.isEmpty {
                        ActivityHistory.shared.log(.history, .succeeded)
                        // Close gracefully after the mutual receipt so it reaches the foreground peer.
                        connection = nil
                        link.cancel()
                        endBackground()
                        return
                    }
                    previous = result
                    state = .current
                    attempts = 0
                    // Confirm a just-merged revision promptly. Idle links exchange only two tokens.
                    try await Task.sleep(for: .seconds(library.revision == revision ? 12 : 1))
                }
            } catch {
                let reason: ActivityDetail = Task.isCancelled ? .cancelled : .failure(error)
                if let exchange { DeveloperLog.shared.finish(exchange, reason) }
                else { DeveloperLog.shared.log(.nearbyTurn, reason) }
                guard connection === link, !Task.isCancelled else { return }
                switch error {
                case NearbyFailure.keyChanged: schedule(.changed)
                case NearbyFailure.tooLarge: schedule(.tooLarge)
                case NearbyFailure.invalid, NearbyFailure.conflict, NearbyFailure.incompatible,
                     is DecodingError, is Transfer.Problem: schedule(.conflict)
                case NearbyFailure.busy: schedule(.paused)
                case is CocoaError: schedule(.storage)
                default: schedule(.retrying)
                }
            }
        }
    }

    private func save(_ book: MachineLibrary, link: NWConnection, key: Data, revision: UUID) throws {
        let start = ContinuousClock.now
        var installed = false
        defer { DeveloperLog.shared.log(.merge, installed ? .saved : .failed, count: book.machines.count, since: start) }
        guard ready, connection === link, let library, try transferKey() == key else { throw NearbyFailure.keyChanged }
        try library.installNearby(book, basedOn: revision)
        installed = true
    }
}
