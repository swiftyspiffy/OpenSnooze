import CoreBluetooth
import Foundation
import Observation
import Security
import UIKit

/// One local pairing, with no machine name, screen code, iCloud sync or backup.
private struct AirSensePairing: Codable {
    let peripheral: UUID
    let key: AirSenseKey
    var historyID: UUID?
    var monitor: AirSenseMonitor?
    var reportingZone: String?

    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.swiftyspiffy.OpenSnooze.AirSense11",
         kSecAttrAccount as String: "pairing"]
    }

    static func load() throws -> Self? {
        var request = query
        request[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let bytes = result as? Data,
              let saved = try? JSONDecoder().decode(Self.self, from: bytes),
              saved.key.secret.count == 32, !saved.key.clientID.isEmpty else { throw AirSenseError.storage }
        return saved
    }

    func save(new: Bool = false) throws {
        let values: [String: Any] = [
            kSecAttrAccessible as String: monitor == nil ? kSecAttrAccessibleWhenUnlockedThisDeviceOnly
                                                       : kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: try JSONEncoder().encode(self)
        ]
        let status = new ? SecItemAdd(Self.query.merging(values) { _, v in v } as CFDictionary, nil)
                         : SecItemUpdate(Self.query as CFDictionary, values as CFDictionary)
        guard status == errSecSuccess else { throw AirSenseError.storage }
    }

    static func forget() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw AirSenseError.storage }
    }
}

@MainActor @Observable final class AirSenseReader: NSObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    struct Machine: Identifiable {
        let id: UUID
        let label: String
    }
    enum Phase { case idle, scanning, choosing, connecting, code, verifying, connected, reading }
    private(set) var phase = Phase.idle
    private(set) var paired = false
    private(set) var machines = [Machine]()
    private(set) var state = AirSenseState.unknown
    private(set) var issue: AppIssue?
    private(set) var message: String?
    private(set) var canRead = false
    private(set) var report: AirSenseReport?
    var code = ""
    private(set) var syncMessage: String?
    private(set) var waitingForBluetooth = false
    var listening: Bool { saved?.monitor != nil }
    var automatic: Bool { monitoring.automatic }
    var readingAutomatically: Bool { automaticRead != nil || recovering }
    var waitingForNight: Bool { monitoring.pending != nil }
    private(set) var lastContact: Date?
    private(set) var live: LiveReadings?
    private(set) var streamFailed = false
    private var streaming = false
    private var recovering = false
    @ObservationIgnored private var readOperation: DeveloperLog.Operation?
    @ObservationIgnored private var fragments = 0
    private var checkNeeded = true
    private var confirmation: Task<Void, Never>?
    private var announced = false
    private var refreshLink = false
    var historyID: UUID? { saved?.historyID ?? (try? AirSensePairing.load())?.historyID }
    var clock: SessionClock? { monitoring.filter?.clock }
    var bedsideSession: Date? {
        BedsideLaunch.session(monitoring.filter, connected: phase == .connected || phase == .reading,
                              active: state.active)
    }
    @ObservationIgnored var bedsideLaunch = BedsideLaunch()
    private(set) var interruptedAt: Date?
    var lastSync: Date? { monitoring.lastSync }
    var lastCheck: Date? { monitoring.lastCheck }

    /// A user-initiated check can skip the foreground throttle, but cannot
    /// interrupt a session, a post-therapy read, or an import under review.
    func checkMissingNight() -> Bool {
        guard phase == .connected, session.ready, canRead, listening, !readingAutomatically,
              !streaming, state.active == false, monitoring.needsRecovery(now: .now, requested: true),
              UIApplication.shared.isProtectedDataAvailable, library?.candidate == nil,
              library?.incoming == nil, library?.reading == false, library?.picking == false else { return false }
        checkNeeded = false
        recovering = true
        readNights()
        return true
    }
    @ObservationIgnored private var graph = AirSenseGraph()
    var recordGraph = UserDefaults.standard.bool(forKey: "airSense.graph") {
        didSet {
            UserDefaults.standard.set(recordGraph, forKey: "airSense.graph")
            if !recordGraph { graph = AirSenseGraph() }
        }
    }
    var liveEnabled = UserDefaults.standard.bool(forKey: "airSense.live") {
        didSet {
            UserDefaults.standard.set(liveEnabled, forKey: "airSense.live")
            streamFailed = false
            if !liveEnabled { live = nil; recordGraph = false }
            reconcile()
        }
    }
    private var backgrounded = true
    private var monitoring = AirSenseMonitor()
    private var continuous = false
    private var automaticRead: AirSenseMonitor.Pending?
    private var syncTimer: Task<Void, Never>?
    private var failures = 0
    private var restored: CBPeripheral?
    private var discovering = false
    private var extraTime: UIBackgroundTaskIdentifier = .invalid
    private static let restorationID = "com.swiftyspiffy.OpenSnooze.AirSense11.central"
    private static let stoppedKey = "airSense.stopPending"
    weak var library: Library?

    private let service = CBUUID(string: "FD56")
    private let tx = CBUUID(string: "A6220002-35F1-4B20-AFAE-CB089D2044AA")
    private let rx = CBUUID(string: "A6220003-35F1-4B20-AFAE-CB089D2044AA")
    private var central: CBCentralManager?
    private var peripherals = [UUID: CBPeripheral]()
    private var device: CBPeripheral?
    private var servicesPending = 0
    private var writer: CBCharacteristic?
    private var receiver: CBCharacteristic?
    private var pending = Data()
    private var writing = false
    private var saved: AirSensePairing?
    private var session = AirSenseSession()
    private var timer: Task<Void, Never>?
    private var work: Task<Void, Never>?

    func checkPairing() {
        guard phase == .idle else { return }
        do { paired = try loadPairing() != nil }
        catch { ActivityHistory.shared.log(.pairing, .storage, issue: .key); issue = .key; message = error.localizedDescription }
    }

    // An explicit disconnect takes precedence even if Keychain was locked
    // when the connection ended. Finish changing its protection on unlock.
    private func loadPairing() throws -> AirSensePairing? {
        let reset = InstallConsent.needsReset("monitor")
        guard var pairing = try AirSensePairing.load() else {
            InstallConsent.didReset("monitor")
            return nil
        }
        if reset {
            pairing.monitor = nil
            try pairing.save()
            InstallConsent.didReset("monitor")
        }
        if pairing.historyID == nil {
            pairing.historyID = UUID()
            try pairing.save()
            ActivityHistory.shared.log(.pairing, .legacy)
        }
        if UserDefaults.standard.bool(forKey: Self.stoppedKey) {
            pairing.monitor = nil
            try pairing.save()
            UserDefaults.standard.removeObject(forKey: Self.stoppedKey)
        }
        return pairing
    }

    func forget() {
        guard phase == .idle else { return }
        do {
            try AirSensePairing.forget()
            ActivityHistory.shared.log(.pairing, .removed)
            recordGraph = false
            paired = false
            issue = nil
            message = String(localized: "Removed the saved pairing from this device.")
        } catch { ActivityHistory.shared.log(.pairing, .storage, issue: .key); issue = .key; message = error.localizedDescription }
    }

    /// Invoked at launch even if SwiftUI never creates a window.
    func restoreMonitoring() {
        guard phase == .idle else { return }
        do {
            guard let pairing = try loadPairing(), let monitor = pairing.monitor else { return }
            ActivityHistory.shared.log(.monitor, .restored)
            saved = pairing
            paired = true
            monitoring = monitor
            openCentral()
        } catch { ActivityHistory.shared.log(.monitor, .storage, issue: .key) }
    }

    func start() {
        guard phase == .idle else { return }
        do {
            saved = try loadPairing()
            paired = saved != nil
        } catch { ActivityHistory.shared.log(.pairing, .storage, issue: .key); issue = .key; message = error.localizedDescription; return }
        monitoring = saved?.monitor ?? AirSenseMonitor()
        openCentral()
    }

    private func openCentral() {
        message = nil
        issue = nil
        report = nil
        syncMessage = nil
        phase = paired ? .connecting : .scanning
        ActivityHistory.shared.log(.bluetooth, paired ? .connecting : .scanning)
        central = CBCentralManager(delegate: self, queue: .main, options: [
            CBCentralManagerOptionShowPowerAlertKey: false,
            CBCentralManagerOptionRestoreIdentifierKey: Self.restorationID
        ])
        if !listening { deadline(20) }
    }

    func setListening(_ enabled: Bool) {
        guard var pairing = saved, enabled != listening else { return }
        var next = monitoring
        if !enabled { next.setAutomatic(false) }
        pairing.monitor = enabled ? next : nil
        do {
            try pairing.save()
            UserDefaults.standard.removeObject(forKey: Self.stoppedKey)
            saved = pairing
            monitoring = next
            ActivityHistory.shared.log(.monitor, enabled ? .enabled : .disabled)
            if !enabled { cancelSync() }
            syncMessage = nil
        } catch { ActivityHistory.shared.log(.monitor, .storage, issue: .key); syncMessage = error.localizedDescription }
    }

    func setAutomatic(_ enabled: Bool) {
        guard listening else { return }
        var next = monitoring
        next.setAutomatic(enabled)
        checkNeeded = enabled
        guard update(next) else { return }
        ActivityHistory.shared.log(.sync, enabled ? .enabled : .disabled)
        if !enabled { cancelSync() }
        syncMessage = nil
        reconcile()
    }

    @discardableResult
    private func update(_ next: AirSenseMonitor) -> Bool {
        guard next != monitoring else { return true }
        if var pairing = saved, listening {
            pairing.monitor = next
            do { try pairing.save() }
            catch { stop(error.localizedDescription, issue: .key); return false }
            saved = pairing
        }
        monitoring = next
        return true
    }

    func closeSheet() {
        report = nil
        if !listening, phase != .idle { stop() }
    }

    func stopAndDisableMonitoring() throws {
        // Also cover a locked or temporarily unavailable pairing at startup.
        UserDefaults.standard.set(true, forKey: Self.stoppedKey)
        stop()
        _ = try loadPairing()
    }

    func stop(_ reason: String? = nil, issue specific: AppIssue? = nil) {
        message = reason
        if reason == nil { issue = nil }
        else if let specific { issue = specific }
        else {
            switch phase {
            case .scanning, .choosing: issue = .scan
            case .code, .verifying: issue = .pairing
            case .reading: issue = .deviceRead
            default: issue = .bluetooth
            }
        }
        if let issue { ActivityHistory.shared.log(.bluetooth, .failed, issue: issue) }
        if listening {
            setListening(false)
            if listening {
                UserDefaults.standard.set(true, forKey: Self.stoppedKey)
                issue = .key
                message = syncMessage
            }
        }
        resetLink()
        interruptedAt = nil
        if central?.isScanning == true { central?.stopScan() }
        if let device, central?.state == .poweredOn { central?.cancelPeripheralConnection(device) }
        central?.delegate = nil
        central = nil
        device = nil
        restored = nil
        peripherals.removeAll()
        machines.removeAll()
        saved = nil
        monitoring = AirSenseMonitor()
        waitingForBluetooth = false
        failures = 0
        phase = .idle
    }

    /// Discard every per-link value, including the cipher and partial spool.
    /// The saved pairing and the last observed therapy state survive a drop.
    private func resetLink() {
        logRead(.interrupted)
        if listening && state.active == true && clock != nil { interruptedAt = .now }
        if announced {
            ActivityHistory.shared.log(.disconnected)
            HomeHub.shared.connected(false, key: historyID?.uuidString)
            announced = false
        }
        SessionActivity.finish()
        confirmation?.cancel()
        checkNeeded = true
        live = nil
        streaming = false
        streamFailed = false
        recovering = false
        timer?.cancel()
        work?.cancel()
        cancelSync()
        automaticRead = nil
        timer = nil
        work = nil
        device?.delegate = nil
        continuous = false
        discovering = false
        servicesPending = 0
        writer = nil
        receiver = nil
        session = AirSenseSession()
        pending = Data()
        writing = false
        code = ""
        state = .unknown
        canRead = false
    }

    private func failed(_ error: Error) {
        if phase == .reading { logRead(.failure(error)) }
        ActivityHistory.shared.log(phase == .reading ? .readFailed : .bluetooth, error: error)
        if listening, phase == .reading {
            if !readingAutomatically { syncMessage = error.localizedDescription }
            switch error {
            case AirSenseError.noHistory, AirSenseError.refused:
                session.finishUnavailableRead()
                finishReading()
                scheduleSync()
            default:
                reconnectAfterError()
            }
            return
        }
        switch error {
        case AirSenseError.code: stop(error.localizedDescription, issue: .code)
        case AirSenseError.rejected where paired: stop(error.localizedDescription, issue: .savedPairing)
        case AirSenseError.storage: stop(error.localizedDescription, issue: .key)
        default:
            if listening && phase != .reading { reconnectAfterError() }
            else { stop(error.localizedDescription) }
        }
    }

    private func deadline(_ seconds: Int = 15) {
        timer?.cancel()
        timer = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
            guard let self else { return }
            if phase == .reading { logRead(.timedOut) }
            ActivityHistory.shared.log(phase == .reading ? .sync : .bluetooth, .timedOut)
            switch phase {
            case .scanning:
                central?.stopScan()
                if machines.isEmpty {
                    stop(String(localized: "We couldn’t find your AirSense. Move closer and tap its screen. If you see a blue Bluetooth symbol, another device is connected. Close myAir or pause the other connection before trying again."))
                } else { phase = .choosing }
            case .code: stop(String(localized: "The pairing code expired. Start again for a new code."), issue: .code)
            case .reading where listening: reconnectAfterError()
            case .reading: stop(AirSenseError.lostFragment.localizedDescription)
            case .connecting, .verifying, .connected:
                if listening { reconnectAfterError() }
                else { stop(String(localized: "The AirSense didn’t respond. Check its screen, move closer and try again.")) }
            default: stop(String(localized: "The AirSense didn’t respond. Check its screen, move closer and try again."))
            }
        }
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        guard central === self.central, listening, let saved,
              let peers = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral] else { return }
        restored = peers.first { $0.identifier == saved.peripheral }
        restored?.delegate = self
        // A restored subscription can wake us on a transition. Authenticate
        // again and read current state before trusting any machine data.
        continuous = restored?.state == .connected && monitoring.canResumeEvents(now: .now)
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central === self.central else { return }
        switch central.state {
        case .poweredOn:
            ActivityHistory.shared.log(.bluetooth, .ready)
            waitingForBluetooth = false
            guard device == nil else { return }
            if let restored {
                self.restored = nil
                connect(restored)
            } else if let id = saved?.peripheral, let known = central.retrievePeripherals(withIdentifiers: [id]).first {
                connect(known)
            } else {
                central.scanForPeripherals(withServices: listening ? [service] : nil)
                if !listening { deadline(20) }
            }
        case .unknown: break
        case .unauthorized: stop(String(localized: "Open Settings and allow OpenSnooze to use Bluetooth."), issue: .permission)
        case .poweredOff where listening, .resetting where listening:
            ActivityHistory.shared.log(.bluetooth, .unavailable, issue: .bluetoothOff)
            resetLink()
            device = nil
            restored = nil
            waitingForBluetooth = true
            phase = .connecting
        case .poweredOff: stop(String(localized: "Turn on Bluetooth in Settings, then try again."), issue: .bluetoothOff)
        default: stop(String(localized: "Bluetooth is unavailable. Try again when it’s ready."))
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard central === self.central, device == nil else { return }
        let id = peripheral.identifier
        if let saved {
            if saved.peripheral == id { connect(peripheral) }
            return
        }
        let services = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? [])
            + (advertisementData[CBAdvertisementDataOverflowServiceUUIDsKey] as? [CBUUID] ?? [])
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name ?? ""
        guard phase == .scanning, peripherals[id] == nil,
              services.contains(service) || name.lowercased().hasPrefix("resmed ") else { return }
        peripherals[id] = peripheral
        let suffix = name.filter(\.isNumber).suffix(4)
        let label = suffix.count == 4 ? "ResMed ••\(suffix)" : "ResMed device \(machines.count + 1)"
        machines.append(Machine(id: id, label: label))
    }

    // Only the explicit confirmation button can initiate a new key exchange.
    func pair(_ machine: Machine) {
        guard phase == .scanning || phase == .choosing, saved == nil, let selected = peripherals[machine.id] else { return }
        connect(selected)
    }

    private func connect(_ peripheral: CBPeripheral, delay: Int = 0) {
        ActivityHistory.shared.log(.bluetooth, .connecting, delay: delay > 0 ? delay : nil)
        central?.stopScan()
        phase = .connecting
        machines.removeAll()
        peripherals.removeAll()
        device = peripheral
        peripheral.delegate = self
        if !listening { deadline(25) }
        if peripheral.state == .connected {
            discover(peripheral)
        } else if peripheral.state == .disconnected {
            central?.connect(peripheral, options: [
                CBConnectPeripheralOptionEnableAutoReconnect: listening,
                CBConnectPeripheralOptionStartDelayKey: delay
            ])
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard central === self.central, device === peripheral else { return }
        discover(peripheral)
    }

    private func discover(_ peripheral: CBPeripheral) {
        guard phase == .connecting, !discovering else { return }
        ActivityHistory.shared.log(.bluetooth, .discovering)
        // Native auto-reconnect comes straight here without calling connect().
        peripheral.delegate = self
        discovering = true
        deadline(25)
        // FD56 identifies an advertisement. Verify both FIG characteristics
        // together on the selected peripheral before enabling any messages.
        peripheral.discoverServices(nil)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard central === self.central, device === peripheral else { return }
        ActivityHistory.shared.log(.bluetooth, .failed, issue: .bluetooth)
        guard listening else { stop(String(localized: "Couldn’t connect. Check for another active Bluetooth connection.")); return }
        resetLink()
        phase = .connecting
        retryLater(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral,
                        timestamp: CFAbsoluteTime, isReconnecting: Bool, error: Error?) {
        guard central === self.central, device === peripheral else { return }
        guard listening else { stop(String(localized: "The Bluetooth connection ended. Move closer and try again."), issue: .disconnected); return }
        let wasReady = phase == .connected || phase == .reading
        if wasReady { ActivityHistory.shared.log(.reconnect, isReconnecting ? .pending : .lost) }
        resetLink()
        phase = .connecting
        guard !isReconnecting, central.state == .poweredOn else { return }
        // Initial connections can predate opt-in. Leave one open connection
        // request with iOS, even if the machine is out of range for hours.
        if wasReady { connect(peripheral) }
        else { retryLater(peripheral) }
    }

    private func retryLater(_ peripheral: CBPeripheral) {
        guard central?.state == .poweredOn else { return }
        failures = min(failures + 1, 6)
        // Core Bluetooth owns this delayed request while the app is suspended.
        connect(peripheral, delay: min(60, 1 << failures))
    }

    private func reconnectAfterError() {
        guard let device, let central else { return }
        resetLink()
        phase = .connecting
        guard central.state == .poweredOn else { return }
        if device.state == .disconnected { retryLater(device) }
        else { central.cancelPeripheralConnection(device) }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard device === peripheral, discovering, phase == .connecting else { return }
        guard error == nil, let services = peripheral.services, !services.isEmpty
        else {
            DeveloperLog.shared.log(.services, .unavailable)
            transportError(String(localized: "The AirSense Bluetooth service was unavailable.")); return
        }
        DeveloperLog.shared.log(.services, .ready, count: services.count)
        servicesPending = services.count
        for candidate in services { peripheral.discoverCharacteristics([tx, rx], for: candidate) }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard device === peripheral, writer == nil, servicesPending > 0 else { return }
        servicesPending -= 1
        guard error == nil, let chars = service.characteristics,
              let output = chars.first(where: { $0.uuid == tx && $0.properties.contains(.write) }),
              let input = chars.first(where: { $0.uuid == rx && !$0.properties.intersection([.notify, .indicate]).isEmpty })
        else {
            DeveloperLog.shared.log(.characteristics, servicesPending == 0 ? .unavailable : .deferred, count: servicesPending)
            if servicesPending == 0 { transportError(String(localized: "This device doesn’t support the expected AirSense connection.")) }
            return
        }
        DeveloperLog.shared.log(.characteristics, .ready)
        receiver = input
        writer = output
        if input.isNotifying { authenticate() }
        else { peripheral.setNotifyValue(true, for: input) }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard device === peripheral, characteristic === receiver else { return }
        DeveloperLog.shared.log(.subscribe, error == nil && characteristic.isNotifying ? .subscribed : .failed)
        guard error == nil, characteristic.isNotifying else { transportError(String(localized: "Couldn’t receive updates from your AirSense. Move closer and try again.")); return }
        authenticate()
    }

    private func authenticate() {
        guard phase == .connecting else { return }
        ActivityHistory.shared.log(.bluetooth, .subscribed)
        ActivityHistory.shared.log(.pairing, .verifying)
        phase = .verifying
        if let saved {
            do { try handle(session.reconnect(saved.key)) } catch { failed(error) }
        } else {
            work = Task { [weak self] in
                do {
                    let exchange = try await Task.detached { try AirSenseExchange() }.value
                    guard let self, !Task.isCancelled else { return }
                    try handle(session.pair(exchange))
                } catch { if !Task.isCancelled { self?.failed(error) } }
            }
        }
    }

    func confirm() {
        guard phase == .code, let challenge = session.challenge else { return }
        let entry = code
        code = ""
        phase = .verifying
        deadline()
        work = Task { [weak self] in
            do {
                let proof = try await Task.detached { try challenge.proof(for: entry) }.value
                guard let self, !Task.isCancelled else { return }
                try handle(session.confirm(proof))
            } catch { if !Task.isCancelled { self?.failed(error) } }
        }
    }

    func readNights() {
        guard phase == .connected, canRead else { return }
        phase = .reading
        fragments = 0
        readOperation = DeveloperLog.shared.begin(recovering ? .recovery : automaticRead == nil ? .manual : .automatic,
                                                 count: automaticRead?.attempts)
        ActivityHistory.shared.log(.sync, recovering ? .recovery : automaticRead != nil ? .automatic : .manual)
        do { try handle(session.readNights(automatic: automaticRead != nil)) } catch { failed(error) }
    }

    func enterBackground() {
        backgrounded = true
        guard phase != .idle else { return }
        guard listening else { stop(); return }
        if phase == .connected && session.ready { timer?.cancel() }
    }

    func resume() {
        guard backgrounded else { return }
        backgrounded = false
        refreshLink = true
        checkNeeded = true
        if UserDefaults.standard.bool(forKey: Self.stoppedKey) { checkPairing() }
        guard phase == .connected, session.ready else { return }
        do { try handle(session.refresh()) } catch { failed(error) }
    }

    private func cancelSync() {
        syncTimer?.cancel()
        syncTimer = nil
        endExtraTime()
    }

    private func endExtraTime() {
        guard extraTime != .invalid else { return }
        UIApplication.shared.endBackgroundTask(extraTime)
        extraTime = .invalid
    }

    // A pending request is durable. A timer is only a convenience while iOS
    // grants runtime. Later Bluetooth callbacks and foreground refreshes retry it.
    private func scheduleSync() {
        syncTimer?.cancel()
        guard monitoring.filter?.pending == nil, !streaming, let request = monitoring.pending,
              listening, monitoring.active == false else {
            endExtraTime()
            return
        }
        guard phase == .connected, session.ready else { return }
        let now = Date.now
        if request.summaryOnly == true,
           !NotificationSettings.shared.wantsWakeReadings || request.expired || now.timeIntervalSince(request.latest) > 7200 {
            var next = monitoring
            next.cancelPendingRead()
            _ = update(next)
            endExtraTime()
            return
        }
        guard !request.expired, now.timeIntervalSince(request.latest) <= 24 * 3600 else {
            endExtraTime()
            if syncMessage == nil { ActivityHistory.shared.log(.sync, .expired) }
            syncMessage = String(localized: "Your new night isn’t ready. Try Read last 14 days.")
            return
        }
        let delay = request.next.timeIntervalSince(now)
        if delay > 0 {
            if delay > 5 { endExtraTime() }
            syncTimer = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(min(delay, 1800))) } catch { return }
                self?.scheduleSync()
            }
            return
        }
        var next = monitoring
        guard let attempt = next.beginRead(now: now), update(next) else { return }
        if extraTime == .invalid {
            extraTime = UIApplication.shared.beginBackgroundTask(withName: "Read AirSense night") { [weak self] in
                self?.endExtraTime()
            }
        }
        syncMessage = nil
        automaticRead = attempt
        readNights()
    }

    private func finishReading() {
        recovering = false
        automaticRead = nil
        phase = .connected
        canRead = true
        scheduleCheck()
    }

    private func logRead(_ result: ActivityDetail) {
        guard let readOperation else { return }
        DeveloperLog.shared.finish(readOperation, result, count: fragments)
        self.readOperation = nil
    }

    private func receivedSummary(_ data: Data, incomplete: Bool) throws {
        guard let historyID = saved?.historyID else { throw AirSenseError.storage }
        let attempt = automaticRead
        let wasRecovery = recovering
        let operation = readOperation
        logRead(incomplete ? .partial : .ready)
        finishReading()
        let start = ContinuousClock.now
        var archive: Archive
        // Keep one reporting calendar for the paired machine, even after travel.
        let known = library?.book.machines.first { $0.pairing == historyID }?.archive.zone
        let zone = (saved?.reportingZone ?? known).flatMap(TimeZone.init(identifier:)) ?? .current
        do {
            archive = try AirSenseSummary.decode(data, zone: zone)
            if var pairing = saved, pairing.reportingZone == nil {
                pairing.reportingZone = zone.identifier
                try pairing.save()
                saved = pairing
            }
        }
        catch {
            DeveloperLog.shared.log(.decode, .failure(error), since: start, operation: operation, issue: .deviceRead)
            ActivityHistory.shared.log(.readFailed, error: error)
            if attempt == nil { syncMessage = error.localizedDescription }
            return
        }
        archive.incomplete = incomplete
        DeveloperLog.shared.log(.decode, .succeeded, count: archive.nights.count, since: start, operation: operation)
        if DeveloperLog.shared.isRecording() {
            let view = AirSenseSummary.nightly(archive)
            let joined = view.nights.filter { $0.noonAdjustment?.end != nil }
            DeveloperLog.shared.log(.project, joined.isEmpty ? .unchanged : .succeeded, count: joined.count, operation: operation)
            let rounded = joined.filter { $0.noonAdjustment?.gap != nil }.count
            if rounded > 0 { DeveloperLog.shared.log(.boundary, .succeeded, count: rounded, operation: operation) }
        }
        ActivityHistory.shared.log(.sync, incomplete ? .partial : .ready)
        if recordGraph { graph.attach(to: &archive, for: historyID) }
        if wasRecovery {
            guard automatic, state.active == false, !incomplete, let library,
                  UIApplication.shared.isProtectedDataAvailable else { ActivityHistory.shared.log(.sync, .deferred); return }
            archive.nights.removeAll {
                $0.minutes == 0 || $0.timeline?.last?.kind != .maskOff ||
                ($0.intervals.last?.end ?? .distantFuture) > Date.now.addingTimeInterval(120)
            }
            guard !archive.nights.isEmpty else { ActivityHistory.shared.log(.sync, .noHistory); return }
            var next = monitoring
            next.recovered(archive, now: .now)
            do {
                if try library.recover(.init(historyID: historyID, archive: archive)) {
                    next.lastSync = .now
                    syncMessage = String(localized: "Added missing nights.")
                    ActivityHistory.shared.log(.recovered, .saved)
                } else {
                    syncMessage = String(localized: "Your nights are up to date.")
                    ActivityHistory.shared.log(.recovered, .unchanged)
                }
                _ = update(next)
            } catch {
                ActivityHistory.shared.log(.readFailed, .failed, issue: .save)
                syncMessage = String(localized: "Couldn’t check for missed nights.")
            }
            return
        }
        if let attempt {
            var next = monitoring
            let ahead = (archive.latestForAlert?.intervals.last?.end ?? .distantPast) > attempt.latest
            guard next.accept(archive, for: attempt) else {
                let reason = next.reasonToWait(archive, for: attempt) ?? .deferred
                DeveloperLog.shared.log(ahead ? .clock : .match, reason, count: attempt.attempts, operation: operation)
                ActivityHistory.shared.log(.sync, reason, delay: max(0, Int(attempt.next.timeIntervalSinceNow.rounded())))
                return
            }
            DeveloperLog.shared.log(ahead ? .clock : .match, .succeeded, count: attempt.attempts, operation: operation)
            if attempt.summaryOnly == true {
                guard update(next) else { return }
                NotificationSettings.shared.receivedNight(archive, pairing: historyID, saved: false, observed: attempt.session)
                return
            }
            do {
                guard let library else { throw AirSenseError.storage }
                // A new reporting day can begin with a blank provisional row.
                // Keep the completed night on the dashboard and widget.
                while archive.nights.last?.availableForAlert == false { archive.nights.removeLast() }
                try library.stage(AirSenseReport(historyID: historyID, archive: archive))
                DeveloperLog.shared.log(.stage, .staged, count: archive.nights.count, since: start, operation: operation)
                next.lastSync = .now
                next.lastCheck = .now
                guard update(next) else { return }
                ActivityHistory.shared.log(.synced, .staged)
                HomeHub.shared.installed(archive, key: historyID.uuidString)
                NotificationSettings.shared.receivedNight(archive, pairing: historyID, observed: attempt.session)
                syncMessage = String(localized: "Saved your night at \(archive.created.formatted(date: .omitted, time: .shortened)).")
                library.collectNights()
            } catch {
                DeveloperLog.shared.log(.stage, .failure(error), since: start, operation: operation, issue: .save)
                NotificationSettings.shared.receivedNight(archive, pairing: historyID, saved: false, observed: attempt.session)
                ActivityHistory.shared.log(.sync, .failed, issue: .save)
                syncMessage = String(localized: "Couldn’t save the new night. Check your device’s free space.")
            }
        } else {
            if !listening { stop() }
            report = AirSenseReport(historyID: historyID, archive: archive)
        }
    }

    private func acceptStatus(_ active: Bool?) {
        let now = Date.now
        var next = monitoring
        var filter = next.filter ?? SessionFilter()
        if !continuous || next.filter == nil {
            filter.reset(continuous ? next.active : active, at: now, interruptedAt: interruptedAt)
        }
        interruptedAt = nil
        let oldPending = filter.pending
        let oldState = filter.reported
        let edge = next.observe(active, continuous: continuous, now: now)
        let end = filter.ending(at: now)
        let change = filter.observe(active, at: now, minimum: SessionTiming.minimum, grace: SessionTiming.grace)
        DeveloperLog.shared.log(.state, !continuous ? .baseline : active == nil ? .unavailable :
                                filter.pending != nil ? .pending : edge == nil ? .unchanged : .ready)
        if let change { DeveloperLog.shared.log(.transition, change ? .enabled : .disabled) }
        if listening && active == true { NotificationSettings.shared.observedTherapy(at: now) }
        if !continuous { ActivityHistory.shared.log(.status, .baseline) }
        if oldPending != filter.pending, filter.pending != nil { ActivityHistory.shared.log(.status, .pending) }
        if oldPending == false && active == true && filter.since == end.start { ActivityHistory.shared.log(.resumed) }
        if edge == false && oldState == false { next.cancelPendingRead(); ActivityHistory.shared.log(.status, .brief) }
        if listening, change == false, !next.automatic, NotificationSettings.shared.shouldRead(at: now, end: end) {
            next.requestSummary(for: end, now: now)
        }
        next.filter = filter
        guard update(next) else { return }
        continuous = true
        confirmation?.cancel()
        if let due = filter.due {
            confirmation = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(max(0, due.timeIntervalSinceNow))) } catch { return }
                guard let self, phase == .connected, session.ready else { return }
                // Verify with the machine before dispatching a delayed change.
                do { try handle(session.refresh()) } catch { failed(error) }
            }
        }
        updateSessionActivity()
        if let change {
            syncMessage = nil
            ActivityHistory.shared.log(change ? .started : .ended)
            NotificationSettings.shared.session(active: change, source: AirSenseSummary.source, end: end, pairing: historyID, now: now)
            HomeHub.shared.session(active: change, key: historyID?.uuidString, end: end)
        }
    }

    func updateSessionActivity() {
        guard state.active != nil, let filter = monitoring.filter, filter.reported == true, let clock = filter.clock else {
            SessionActivity.finish()
            return
        }
        SessionActivity.show(clock, confirmBy: filter.due)
    }

    // Use the same single-RPC lane for streams, spools and status checks.
    private func reconcile() {
        guard phase == .connected, session.ready else { return }
        let desired = liveEnabled && state.active == true
        if desired != streaming && !streamFailed {
            do { try handle(session.stream(desired)) } catch { failed(error) }
            return
        }
        if checkNeeded, !backgrounded, listening, monitoring.needsRecovery(now: .now), UIApplication.shared.isProtectedDataAvailable,
           library?.candidate == nil, library?.reading == false {
            checkNeeded = false
            recovering = true
            readNights()
            return
        }
        scheduleSync()
    }

    private func scheduleCheck() {
        timer?.cancel()
        guard !backgrounded else { return }
        timer = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(60)) } catch { return }
            guard let self, phase == .connected, session.ready else { return }
            do { try handle(session.refresh()) } catch { failed(error) }
        }
    }

    private func handle(_ action: AirSenseSession.Action) throws {
        guard let device else { return }
        switch action {
        case .write(let frame):
            canRead = false
            pending.append(frame)
            deadline()
            writeNext()
        case .enterCode:
            ActivityHistory.shared.log(.pairing, .code)
            phase = .code
            deadline(45)
        case .save(let key):
            let pairing = AirSensePairing(peripheral: device.identifier, key: key, historyID: UUID())
            try pairing.save(new: true)
            ActivityHistory.shared.log(.pairing, .saved)
            saved = pairing
            paired = true
        case .status(let status):
            state = status
            lastContact = .now
            if !announced {
                announced = true
                ActivityHistory.shared.log(.connected)
            }
            HomeHub.shared.connected(true, refresh: refreshLink, key: historyID?.uuidString)
            refreshLink = false
            if status.active != true { live = nil }
            acceptStatus(status.active)
        case .readings(let values):
            guard state.active == true, liveEnabled, streaming else { return }
            lastContact = values.date
            if live == nil { ActivityHistory.shared.log(.stream, .ready) }
            if announced { HomeHub.shared.connected(true, key: historyID?.uuidString) }
            live = values
            if recordGraph, let id = saved?.historyID { graph.record(values, for: id) }
            HomeHub.shared.live(values, key: historyID?.uuidString)
        case .stream(let enabled):
            ActivityHistory.shared.log(.stream, enabled ? .enabled : .disabled)
            streaming = enabled
        case .streamUnavailable:
            streaming = false
            streamFailed = true
            ActivityHistory.shared.log(.unavailable)
        case .ready:
            // Only a verified, user-initiated connection qualifies. Monitoring can reconnect unattended.
            if phase == .verifying && !listening { library?.didConnectMachine() }
            failures = 0
            phase = .connected
            canRead = true
            scheduleCheck()
        case .progress:
            deadline()
        case .summary(let data, let incomplete):
            try receivedSummary(data, incomplete: incomplete)
        }
    }

    // A notification may beat the final write acknowledgement. Serialize all
    // requests and use the negotiated single-packet limit even for acknowledged writes.
    private func writeNext() {
        guard !writing, !pending.isEmpty, let device, let writer else { return }
        let size = min(device.maximumWriteValueLength(for: .withResponse),
                       device.maximumWriteValueLength(for: .withoutResponse), 180, pending.count)
        guard size > 0 else { transportError(String(localized: "The Bluetooth link isn’t ready.")); return }
        let chunk = Data(pending.prefix(size))
        pending.removeFirst(size)
        writing = true
        device.writeValue(chunk, for: writer, type: .withResponse)
    }

    private func transportError(_ reason: String) {
        ActivityHistory.shared.log(.bluetooth, .interrupted)
        if listening { reconnectAfterError() }
        else { stop(reason) }
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        guard device === peripheral, characteristic === writer else { return }
        guard error == nil else { transportError(String(localized: "The AirSense couldn’t receive the request.")); return }
        writing = false
        writeNext()
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard device === peripheral, characteristic === receiver else { return }
        guard error == nil, let chunk = characteristic.value else { transportError(String(localized: "Lost a Bluetooth response. Reconnect to try again.")); return }
        if phase == .reading { fragments += 1 }
        do {
            for action in try session.receive(chunk) { try handle(action) }
            reconcile()
        } catch { failed(error) }
    }
}
