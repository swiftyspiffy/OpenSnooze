import BackgroundTasks
import CoreBluetooth
import UIKit

/// One short background exchange at a time. A foreground window can take
/// over the connection at any point, without racing an old expiration callback.
@MainActor final class NearbyBackground {
    private static let identifier = "com.swiftyspiffy.OpenSnooze.nearby-refresh"
    private weak var sync: NearbySync?
    private var refresh: BGAppRefreshTask?
    private var execution: UIBackgroundTaskIdentifier = .invalid
    private var timeout: Task<Void, Never>?
    private var token: UUID?
    var running: Bool { token != nil }
    let discovery = NearbyBluetooth()

    init(_ sync: NearbySync) {
        self.sync = sync
        discovery.found = { [weak sync] in sync?.requestBackgroundSync() }
    }

    func register() {
        #if !targetEnvironment(macCatalyst)
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.identifier, using: .main) { [weak self] task in
            MainActor.assumeIsolated {
                guard let self, let refresh = task as? BGAppRefreshTask else {
                    task.setTaskCompleted(success: false)
                    return
                }
                self.schedule()
                guard let sync = self.sync, sync.canStartBackground, !self.running else {
                    refresh.setTaskCompleted(success: true)
                    return
                }
                self.begin(refresh)
                sync.startIfIdle()
            }
        }
        if sync?.backgroundEnabled == true {
            discovery.restore()
            schedule()
        }
        #endif
    }

    func schedule() {
        guard sync?.backgroundEnabled == true else { return }
        let request = BGAppRefreshTaskRequest(identifier: Self.identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60)
        do { try BGTaskScheduler.shared.submit(request) }
        catch { ActivityHistory.shared.log(.history, .deferred) }
    }

    func disable() {
        #if !targetEnvironment(macCatalyst)
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.identifier)
        #endif
        discovery.disable()
        finish()
    }

    func begin(_ task: BGAppRefreshTask? = nil) {
        guard !running else { return }
        let id = UUID()
        let expire: @Sendable () -> Void = { [weak self] in
            Task { @MainActor in
                guard let self, self.token == id else { return }
                self.sync?.endBackground(expired: true)
            }
        }
        if let task {
            refresh = task
            task.expirationHandler = expire
        } else {
            execution = UIApplication.shared.beginBackgroundTask(withName: String(localized: "Sync nearby reports"), expirationHandler: expire)
            guard execution != .invalid else { return }
        }
        token = id
        ActivityHistory.shared.log(.history, task == nil ? .automatic : .scheduled)
        timeout = Task {
            do { try await Task.sleep(for: .seconds(18)) } catch { return }
            expire()
        }
    }

    func finish(expired: Bool = false) {
        guard running else { return }
        if expired { ActivityHistory.shared.log(.history, .timedOut) }
        token = nil
        timeout?.cancel()
        timeout = nil
        refresh?.expirationHandler = nil
        refresh?.setTaskCompleted(success: !expired)
        refresh = nil
        if execution != .invalid {
            UIApplication.shared.endBackgroundTask(execution)
            execution = .invalid
        }
    }
}

/// While one app is in front, advertise a rotating hint for the other
/// device's filtered background scan. No reports or device names go over BLE.
@MainActor final class NearbyBluetooth: NSObject, @preconcurrency CBCentralManagerDelegate,
                                      @preconcurrency CBPeripheralManagerDelegate {
    private var central: CBCentralManager?
    private var peripheral: CBPeripheralManager?
    private var service: CBUUID?
    private var filters = [CBUUID]()
    private var advertisingTimeout: Task<Void, Never>?
    var found: (() -> Void)?

    func restore() {
        guard central == nil, CBManager.authorization == .allowedAlways else { return }
        openCentral()
    }

    private func openCentral() {
        central = CBCentralManager(delegate: self, queue: .main, options: [
            CBCentralManagerOptionRestoreIdentifierKey: "com.swiftyspiffy.OpenSnooze.nearby-scan",
            CBCentralManagerOptionShowPowerAlertKey: false
        ])
    }

    func update(_ hints: NearbyDiscovery, foreground: Bool) {
        if central == nil {
            guard foreground || CBManager.authorization == .allowedAlways else { return }
            openCentral()
        }
        if foreground {
            filters = []
            if central?.isScanning == true { central?.stopScan() }
            let next = CBUUID(data: hints.advertised)
            guard next != service else { return }
            stopAdvertising()
            service = next
            if peripheral == nil {
                peripheral = CBPeripheralManager(delegate: self, queue: .main,
                    options: [CBPeripheralManagerOptionShowPowerAlertKey: false])
            }
            advertiseIfReady()
            advertisingTimeout = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(60)) } catch { return }
                self?.stopAdvertising()
            }
        } else {
            stopAdvertising()
            let next = hints.filters.map { CBUUID(data: $0) }
            guard filters != next || central?.isScanning != true else { return }
            filters = next
            scanIfReady()
        }
    }

    func stopAdvertising() {
        advertisingTimeout?.cancel()
        advertisingTimeout = nil
        if peripheral?.state == .poweredOn { peripheral?.stopAdvertising() }
        service = nil
    }

    func disable() {
        stopAdvertising()
        filters = []
        if central?.isScanning == true { central?.stopScan() }
        central = nil
        peripheral = nil
    }

    private func advertiseIfReady() {
        guard let service, let peripheral, peripheral.state == .poweredOn, !peripheral.isAdvertising else { return }
        peripheral.startAdvertising([CBAdvertisementDataServiceUUIDsKey: [service]])
    }

    private func scanIfReady() {
        guard let central, central.state == .poweredOn, !filters.isEmpty else { return }
        central.scanForPeripherals(withServices: filters)
    }

    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) { advertiseIfReady() }

    func centralManagerDidUpdateState(_ central: CBCentralManager) { scanIfReady() }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        guard central === self.central, filters.isEmpty, service == nil else { return }
        filters = dict[CBCentralManagerRestoredStateScanServicesKey] as? [CBUUID] ?? []
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard central === self.central, !filters.isEmpty else { return }
        let offered = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? [])
            + (advertisementData[CBAdvertisementDataOverflowServiceUUIDsKey] as? [CBUUID] ?? [])
        if offered.contains(where: filters.contains) { found?() }
    }
}
