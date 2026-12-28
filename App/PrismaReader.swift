import Foundation
import CoreBluetooth
import CryptoKit
import Observation
import Security

/// Keep the peripheral and application key together, local to this installation.
private struct PrismaPair: Codable {
    let peripheral: UUID
    let machine: String
    let key: Data

    private static var query: [String:Any] {
        [kSecClass as String:kSecClassGenericPassword,
         kSecAttrService as String:"com.swiftyspiffy.OpenSnooze.prisma",
         kSecAttrAccount as String:"reader-v1", kSecAttrSynchronizable as String:false]
    }
    static func load() -> Self? {
        var request = query
        request[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }
    func save() throws {
        let values: [String:Any] = [kSecValueData as String:try JSONEncoder().encode(self),
            kSecAttrAccessible as String:kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        let status = SecItemUpdate(Self.query as CFDictionary, values as CFDictionary)
        if status == errSecSuccess { return }
        guard status == errSecItemNotFound,
              SecItemAdd(Self.query.merging(values) { _,v in v } as CFDictionary, nil) == errSecSuccess else {
            throw AirSenseError.storage
        }
    }
    static func forget() throws {
        let result = SecItemDelete(query as CFDictionary)
        guard result == errSecSuccess || result == errSecItemNotFound else { throw AirSenseError.storage }
    }
}

@MainActor @Observable final class PrismaReader: NSObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    struct Candidate: Identifiable {
        let peripheral: CBPeripheral
        let label: String
        var id: UUID { peripheral.identifier }
    }
    enum State { case off, scanning, connecting, code, connected, reading, retry }
    private(set) var state = State.off
    private(set) var candidates = [Candidate]()
    private(set) var issue: String?
    private(set) var live = PrismaSession.Live()
    private(set) var active: Bool?
    private(set) var today: Int?
    private(set) var locked = false
    private(set) var name: String?
    private(set) var report: Archive?
    private(set) var pairedID: String?
    weak var library: Library?

    var automatic = UserDefaults.standard.bool(forKey:"prisma.automatic") {
        didSet {
            UserDefaults.standard.set(automatic, forKey:"prisma.automatic")
            if automatic { resume() }
            else {
                deferred = nil
                if state == .retry { stop() }
            }
        }
    }
    private let service = CBUUID(string:"FEFB")
    private let ids = (1...4).map { CBUUID(string:"0000000\($0)-0000-1000-8000-008025000000") }
    private var central: CBCentralManager?
    private var peripheral: CBPeripheral?
    private var dataOut: CBCharacteristic?
    private var grantsOut: CBCharacteristic?
    private var subscribed = Set<CBUUID>()
    @ObservationIgnored private var session: PrismaSession?
    private var deadline: Task<Void,Never>?
    private var retry: Task<Void,Never>?
    private var saved: PrismaPair?
    private var deferred: Archive?
    private var manual = false
    private var zone = TimeZone.current
    private var lastCounterRead = Date.distantPast

    override init() {
        super.init()
        pairedID = PrismaPair.load()?.machine
    }

    func forget() throws {
        try PrismaPair.forget()
        automatic = false
        pairedID = nil
        deferred = nil
        stop()
        report = nil
    }

    func close() {
        manual = false
        report = nil
        if !automatic || (state != .connected && state != .reading && state != .retry && issue == nil) { stop(); resume() }
    }

    func stop() {
        deadline?.cancel()
        retry?.cancel()
        peripheral?.delegate = nil
        central?.delegate = nil
        if central?.isScanning == true { central?.stopScan() }
        if let peripheral { central?.cancelPeripheralConnection(peripheral) }
        central = nil
        peripheral = nil
        session = nil
        dataOut = nil
        grantsOut = nil
        subscribed.removeAll()
        candidates = []
        live = .init()
        active = nil
        locked = false
        today = nil
        state = .off
        issue = nil
        name = nil
        saved = nil
    }

    func resume() {
        if automatic, let deferred, library?.savePrisma(deferred) == true { self.deferred = nil }
        guard state == .off, automatic, issue == nil else { return }
        if pairedID == nil { pairedID = PrismaPair.load()?.machine }
        guard pairedID != nil else { return }
        start(savedPair: true, automatic: true)
    }

    func start(savedPair: Bool, automatic: Bool = false) {
        stop()
        manual = !automatic
        report = nil
        if !automatic && !savedPair { deferred = nil }
        if savedPair {
            guard let pair = PrismaPair.load() else { fail(Prisma.Problem.pairing); return }
            saved = pair
        }
        state = savedPair ? .connecting : .scanning
        central = CBCentralManager(delegate:self, queue:.main)
        timeout(35)
    }

    func refresh() {
        manual = true
        if state != .connected { start(savedPair:true); return }
        do { try session?.refresh(); try update() } catch { fail(error) }
    }

    func confirm(_ code: String) {
        do {
            try session?.confirm(code)
            state = .connecting
            timeout(20)
            flush()
        } catch { fail(error) }
    }

    private func fail(_ error: Error = Prisma.Problem.transport) {
        let failure = error as? Prisma.Problem
        let retryable = automatic && saved != nil && (failure == .transport || failure == .rejected)
        stop()
        issue = error.localizedDescription
        if retryable {
            state = .retry
            retry = Task { [weak self] in
                try? await Task.sleep(for:.seconds(failure == .rejected ? 60 : 15))
                guard !Task.isCancelled, let self, self.automatic else { return }
                self.start(savedPair:true, automatic:true)
            }
        }
    }

    private func timeout(_ seconds: Int) {
        deadline?.cancel()
        deadline = Task { [weak self] in
            try? await Task.sleep(for:.seconds(seconds))
            guard !Task.isCancelled, let self else { return }
            if state == .scanning && !candidates.isEmpty { central?.stopScan(); return }
            fail()
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central === self.central else { return }
        switch central.state {
        case .poweredOn:
            if let saved, let item = central.retrievePeripherals(withIdentifiers:[saved.peripheral]).first {
                connect(item)
            } else { central.scanForPeripherals(withServices:nil) }
        case .unknown, .resetting: break
        default:
            fail()
            issue = String(localized:"Bluetooth off")
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover item: CBPeripheral,
                        advertisementData ad: [String:Any], rssi RSSI: NSNumber) {
        guard central === self.central, peripheral == nil else { return }
        if let saved {
            if item.identifier == saved.peripheral { connect(item) }
            return
        }
        let name = (ad[CBAdvertisementDataLocalNameKey] as? String ?? item.name ?? "").lowercased()
        guard name.hasPrefix("prisma"), name.contains("smart") || name.contains("soft"),
              !candidates.contains(where: { $0.id == item.identifier }) else { return }
        let model = name.contains("smart") ? "prisma SMART" : "prisma SOFT"
        let suffix = name.filter(\.isNumber).suffix(4)
        candidates.append(Candidate(peripheral:item,label:suffix.isEmpty ? model : model + " · ••" + suffix))
    }

    func connect(_ item: CBPeripheral) {
        guard let central, peripheral == nil else { return }
        central.stopScan()
        candidates = []
        peripheral = item
        state = .connecting
        timeout(25)
        central.connect(item)
    }

    func centralManager(_ central: CBCentralManager, didConnect item: CBPeripheral) {
        guard central === self.central, item === peripheral else { return }
        item.delegate = self
        item.discoverServices([service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect item: CBPeripheral, error: Error?) {
        if central === self.central, item === peripheral { fail() }
    }
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral item: CBPeripheral, error: Error?) {
        if central === self.central, item === peripheral { fail() }
    }

    func peripheral(_ item: CBPeripheral, didDiscoverServices error: Error?) {
        guard item === peripheral else { return }
        guard error == nil, let found = item.services?.first(where:{ $0.uuid == service }) else { fail(); return }
        item.discoverCharacteristics(ids, for:found)
    }

    func peripheral(_ item: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard item === peripheral else { return }
        let channels = ids.compactMap { id in service.characteristics?.first { $0.uuid == id } }
        guard error == nil, channels.count == 4, channels[0].properties.contains(.writeWithoutResponse),
              channels[2].properties.contains(.write) || channels[2].properties.contains(.writeWithoutResponse),
              [1,3].allSatisfy({ !channels[$0].properties.intersection([.notify,.indicate]).isEmpty }) else {
            fail(Prisma.Problem.device); return
        }
        dataOut = channels[0]
        grantsOut = channels[2]
        do {
            let key = try saved.map { try P256.Signing.PrivateKey(rawRepresentation:$0.key) } ?? .init()
            let profile = saved.flatMap { library?.prismaProfile($0.machine) }
            zone = profile.flatMap { TimeZone(identifier:$0.archive.zone) } ?? .current
            session = PrismaSession(key:key,expectedID:saved?.machine,since:profile?.archive.nights.last?.day)
            for i in [1,3] { item.setNotifyValue(true,for:channels[i]) }
        } catch { fail(Prisma.Problem.pairing) }
    }

    func peripheral(_ item: CBPeripheral, didUpdateNotificationStateFor channel: CBCharacteristic, error: Error?) {
        guard item === peripheral else { return }
        guard error == nil, channel.isNotifying else { fail(); return }
        subscribed.insert(channel.uuid)
        flush()
    }
    func peripheral(_ item: CBPeripheral, didWriteValueFor channel: CBCharacteristic, error: Error?) {
        if item === peripheral, error != nil { fail() }
    }
    func peripheralIsReady(toSendWriteWithoutResponse item: CBPeripheral) {
        if item === peripheral { flush() }
    }

    private func flush() {
        guard subscribed.count == 2, let peripheral, let dataOut, let grantsOut else { return }
        let response = grantsOut.properties.contains(.write)
        if response || peripheral.canSendWriteWithoutResponse, let grant = session?.grant() {
            peripheral.writeValue(grant,for:grantsOut,type:response ? .withResponse : .withoutResponse)
        }
        let limit = peripheral.maximumWriteValueLength(for:.withoutResponse)
        while peripheral.canSendWriteWithoutResponse, let part = session?.packet(limit:limit) {
            peripheral.writeValue(part,for:dataOut,type:.withoutResponse)
        }
    }

    func peripheral(_ item: CBPeripheral, didUpdateValueFor channel: CBCharacteristic, error: Error?) {
        guard item === peripheral else { return }
        guard error == nil, let bytes = channel.value else { fail(); return }
        do {
            if channel.uuid == ids[3] { try session?.acceptCredits(bytes); flush(); return }
            guard channel.uuid == ids[1] else { return }
            try session?.receive(bytes,zone:zone)
            try update()
        } catch { fail(error) }
    }

    private func update() throws {
        flush()
        guard let session, let peripheral else { return }
        if session.phase == .code {
            if state != .code { state = .code; timeout(60) }
            return
        }
        guard session.phase == .ready, let device = session.device, let id = device.id else { return }
        if saved == nil {
            if pairedID != id { automatic = false }
            let pair = PrismaPair(peripheral:peripheral.identifier,machine:id,key:session.key.rawRepresentation)
            try pair.save()
            saved = pair
            pairedID = id
        }
        name = device.name
        if session.download != nil {
            if state != .reading { timeout(60) }
            state = .reading
        } else {
            if session.therapy != nil && session.locked != nil { deadline?.cancel() }
            state = .connected
        }
        locked = session.locked == true
        let now = Date.now
        if active != true { lastCounterRead = now }
        active = session.therapy.map { $0 == .therapy }
        if active == true, now.timeIntervalSince(lastCounterRead) >= 60 {
            try self.session?.pollDuration()
            lastCounterRead = now
            flush()
        }
        live = session.live
        today = session.today
        if var received = self.session?.takeReport() {
            if let profile = library?.prismaProfile(id) { received.zone = profile.archive.zone }
            if manual || !automatic {
                report = received
            } else if library?.savePrisma(received) == true {
                deferred = nil
                self.session?.since = received.nights.last?.day
            } else {
                // The app may be locked or reviewing a different import. Never
                // advance the cursor until the profile actually accepts the data.
                deferred = received
            }
            manual = false
        }
    }
}
