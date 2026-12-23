import Foundation
import Testing
@testable import TherapyCore
#if canImport(Network) && canImport(CryptoKit)
import Network
import CryptoKit

@Test func lockedSyncRequiresAllPermissionsAndTheBoundLocalKey() {
    let key = Data(repeating: 7, count: 32)
    let digest = Data(SHA256.hash(data: key))
    func access(sync: Bool = true, background: Bool = true, lockedSync: Bool = true,
                unlocked: Bool = false, binding: Data?, credential: Data?) -> Data? {
        NearbyAccess.localKey(sync: sync, background: background, lockedSync: lockedSync,
                              unlocked: unlocked, binding: binding, credential: credential)
    }
    #expect(access(binding: digest, credential: key) == key)
    #expect(access(sync: false, binding: digest, credential: key) == nil)
    #expect(access(background: false, binding: digest, credential: key) == nil)
    #expect(access(lockedSync: false, binding: digest, credential: key) == nil)
    #expect(access(unlocked: true, binding: digest, credential: key) == nil)
    #expect(access(binding: nil, credential: key) == nil)
    #expect(access(binding: Data([1]), credential: key) == nil)
    #expect(access(binding: digest, credential: nil) == nil)
    #expect(access(binding: digest, credential: Data(repeating: 8, count: 32)) == nil)
    let invalid = Data(repeating: 7, count: 16)
    #expect(access(binding: Data(SHA256.hash(data: invalid)), credential: invalid) == nil)
}

@Test func nearbyDiscoveryFindsOnlyThePairedOppositeDevice() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let key = Data(repeating: 13, count: 32)
    let phone = NearbyDiscovery(key: key, phone: true, now: now)
    let tablet = NearbyDiscovery(key: key, phone: false, now: now)
    let other = NearbyDiscovery(key: Data(repeating: 14, count: 32), phone: true, now: now)
    #expect(phone.advertised.count == 16)
    #expect(!phone.filters.contains(phone.advertised))
    #expect(phone.filters.contains(tablet.advertised))
    #expect(tablet.filters.contains(phone.advertised))
    #expect(!tablet.filters.contains(other.advertised))
    #expect(phone.advertised != key.prefix(16))
}

@Test func nearbyDiscoveryRotatesAndCoversSleepingPeerForOneDay() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let key = Data(repeating: 7, count: 32)
    let tablet = NearbyDiscovery(key: key, phone: false, now: now)
    func phone(_ hours: Int) -> Data {
        NearbyDiscovery(key: key, phone: true, now: now.addingTimeInterval(Double(hours * 3600))).advertised
    }
    #expect(phone(0) != phone(2))
    #expect(tablet.filters.contains(phone(-1)))
    #expect(tablet.filters.contains(phone(24)))
    #expect(!tablet.filters.contains(phone(26)))
    #expect(!tablet.filters.contains(phone(-4)))
}

private let firstDay = Day("2026-12-08")!

private func machine(_ count: Int = 1, first: Day = firstDay, pairing: UUID? = nil) throws -> MachineLibrary {
    var book = MachineLibrary()
    let nights = (0..<count).map { Night(day: first.advanced($0), minutes: 370 + $0) }
    try book.add(Archive(source: "Home", created: firstDay.value, zone: "UTC", nights: nights), pairing: pairing)
    return book
}

private actor SavedCopy {
    var saved: MachineLibrary?
    func put(_ book: MachineLibrary) { saved = book }
}

/// Exercise the real TLS handshake and frame reader on a private loopback socket.
private func pair(matching: Bool) async throws -> (NearbyTransport, NearbyTransport, NWListener) {
    let key = Data(repeating: 1, count: 32)
    let params = try NearbyTransport.parameters(key: key)
    params.requiredInterfaceType = .loopback
    let listener = try NWListener(using: params)
    let (phones, incoming) = AsyncStream<NWConnection>.makeStream()
    listener.newConnectionHandler = { incoming.yield($0) }
    let (ports, ready) = AsyncThrowingStream<NWEndpoint.Port, Error>.makeStream()
    listener.stateUpdateHandler = { [weak listener] state in
        if case .ready = state, let port = listener?.port { ready.yield(port) }
        if case .failed(let error) = state { ready.finish(throwing: error) }
    }
    let queue = DispatchQueue(label: "OpenSnooze.Loopback")
    listener.start(queue: queue)
    var events = ports.makeAsyncIterator()
    let port = try #require(await events.next())
    let clientKey = matching ? key : Data(repeating: 2, count: 32)
    let tablet = NWConnection(host: "127.0.0.1", port: port, using: try NearbyTransport.parameters(key: clientKey))
    tablet.start(queue: queue)
    var requests = phones.makeAsyncIterator()
    let server = try #require(await requests.next())
    server.start(queue: queue)
    return (NearbyTransport(connection: server, phone: true), NearbyTransport(connection: tablet, phone: false), listener)
}

@Test func nearbyAuthenticatedLoopbackExchangesOnlyReportData() async throws {
    let (phone, tablet, listener) = try await pair(matching: true)
    defer { phone.connection.cancel(); tablet.connection.cancel(); listener.cancel() }
    let a = try machine(18, pairing: UUID()), b = MachineLibrary()
    let phoneCopy = SavedCopy(), padCopy = SavedCopy()
    async let send = phone.exchange(book: a, revision: UUID()) { await phoneCopy.put($0) }
    async let receive = tablet.exchange(book: b, revision: UUID()) { await padCopy.put($0) }
    _ = try await (send, receive)
    let copy = try #require(await padCopy.saved)
    #expect(copy.current == a.current)
    #expect(copy.machines[0].pairing == nil)
    #expect(await phoneCopy.saved == a)
}

@Test func nearbyMismatchedKeysCannotCommitReports() async throws {
    let (phone, tablet, listener) = try await pair(matching: false)
    defer { phone.connection.cancel(); tablet.connection.cancel(); listener.cancel() }
    let a = try machine(), b = MachineLibrary()
    let copy = SavedCopy()
    async let send = phone.exchange(book: a, revision: UUID()) { await copy.put($0) }
    async let receive = tablet.exchange(book: b, revision: UUID()) { await copy.put($0) }
    do {
        _ = try await (send, receive)
        Issue.record("Different pairing keys must fail")
    } catch {
        #expect(await copy.saved == nil)
    }
}

private func merge(_ source: MachineLibrary, into book: MachineLibrary) throws -> MachineLibrary {
    let sender = try NearbySnapshot(source)
    return try NearbySnapshot(book).merging(sender.index, received: sender.blocks, into: book)
}

@Test func nearbyMergesBothDirectionsWithoutOverwritingPairingsOrSelection() throws {
    let pairing = UUID()
    var home = try machine(12, pairing: pairing)
    home.selected = home.machines[0].id
    let original = home
    let replica = try merge(home, into: MachineLibrary())
    #expect(replica.selected == nil)
    #expect(replica.machines[0].pairing == nil)
    #expect(try merge(replica, into: home) == original)
    var pad = replica
    pad.rename(pad.machines[0].id, to: "Bedroom")
    try pad.add(Archive(source: "Travel", created: firstDay.value, zone: "UTC",
                        nights: [Night(day: firstDay, minutes: 42)]))
    let phone = try merge(pad, into: home)
    #expect(phone.machines.count == 2)
    #expect(phone.selected == original.selected)
    #expect(phone.machines[0].name == "Bedroom")
    #expect(phone.machines[0].pairing == pairing)
    #expect(try merge(pad, into: phone) == phone)
    #expect(try merge(phone, into: pad) == pad)
    #expect(try MachineLibrary.decode(JSONEncoder().encode(phone)) == phone)
}

@Test func nearbyTransferNeverSerializesPairingOrLocalView() throws {
    let id = UUID()
    var home = try machine(1, pairing: id)
    home.selected = home.machines[0].id
    let sent = try NearbySnapshot(home)
    let header = try NearbyReport.encoder().encode(sent.index)
    for data in [header] + Array(sent.blocks.values) {
        let contents = String(decoding: data, as: UTF8.self)
        #expect(!contents.contains(id.uuidString))
        #expect(!contents.contains("pairing"))
        #expect(!contents.contains("selected"))
    }
    var sample = MachineLibrary()
    #expect(throws: (any Error).self) { try sample.add(.example()) }
}

@Test func nearbyOnlyMissingWeeksNeedToCrossTheLink() throws {
    let full = try machine(32)
    let local = try machine(31)
    let sent = try NearbySnapshot(full), have = try NearbySnapshot(local)
    let delta = sent.blocks.filter { have.blocks[$0.key] == nil }
    #expect(delta.count == 1)
    #expect(sent.blocks.count >= 5)
    #expect(throws: NearbyFailure.self) { try have.merging(sent.index, received: [:], into: local) }
    #expect(throws: NearbyFailure.self) {
        try have.merging(sent.index, received: delta.mapValues { _ in Data("[{}]".utf8) }, into: local)
    }
    #expect(throws: NearbyFailure.self) { try NearbyIndex(version: 2, reports: []).checked() }
    #expect(throws: NearbyFailure.self) { try NearbyIndex(version: 1, reports: sent.index.reports + sent.index.reports).checked() }
    #expect(try have.merging(sent.index, received: delta, into: local).machines.last?.archive.nights.count == 32)
    #expect(local.machines.count == 1)
}

@Test func nearbyNamesConvergeAndRemovedProfilesStayRemoved() throws {
    var home = try machine(10)
    var pad = try machine(10)
    let phoneID = home.machines[0].id, padID = pad.machines[0].id
    home.rename(phoneID, to: "A")
    pad.rename(padID, to: "B")
    let phoneCopy = try merge(pad, into: home)
    var padCopy = try merge(home, into: pad)
    #expect(phoneCopy.machines.count == 1)
    #expect(phoneCopy.machines[0].name == padCopy.machines[0].name)
    #expect(phoneCopy.machines[0].reportIDs == [phoneID, padID])
    #expect(try merge(phoneCopy, into: padCopy) == padCopy)
    try padCopy.add(Archive(source: "Other", created: firstDay.value, zone: "UTC",
                            nights: [Night(day: firstDay, minutes: 120)]))
    padCopy.remove(padID)
    let restored = try MachineLibrary.decode(JSONEncoder().encode(padCopy))
    #expect(try merge(phoneCopy, into: restored) == restored)
    #expect(try merge(restored, into: phoneCopy).machines.count == 2)
}

@Test func nearbyKeepsExplicitlySeparateHistories() throws {
    var phone = try machine()
    let report = phone.machines[0].archive
    try phone.add(report, newProfile: true)
    let tablet = try merge(phone, into: MachineLibrary())
    #expect(tablet.machines.count == 2)
    #expect(try merge(tablet, into: phone) == phone)
}

@Test func nearbyCompletedNightAndMatchingGraphsSurviveConflictingEdits() throws {
    let start = firstDay.value
    let timeline: [Moment] = [.init(kind: .maskOn, time: start),
                              .init(kind: .maskOff, time: start.addingTimeInterval(3600))]
    let trace = Trace(name: "Pressure", unit: "cmH₂O", points: [.init(time: start, value: 7)])
    let a = Archive(source: AirSenseSummary.source, created: start, zone: "UTC",
                    nights: [Night(day: firstDay, minutes: 60, timeline: timeline, provisional: false)])
    let b = Archive(source: AirSenseSummary.source, created: start.addingTimeInterval(60), zone: "UTC",
                    nights: [Night(day: firstDay, minutes: 10, timeline: timeline, traces: [trace], provisional: true),
                             Night(day: firstDay.advanced(1), minutes: 410)])
    let both = try NearbyReport.merge(a, b)
    let reversed = try NearbyReport.merge(b, a)
    #expect(both == reversed)
    #expect(both.nights.count == 2)
    #expect(both.nights[0].minutes == 60)
    #expect(both.nights[0].traces == [trace])
    #expect(try NearbyReport.merge(both, b) == both)
}

@Test func nearbyLostReceiptAndRetryAreSafe() async throws {
    let (phone, tablet, listener) = try await pair(matching: true)
    defer { phone.connection.cancel(); tablet.connection.cancel(); listener.cancel() }
    let a = try machine(8), b = MachineLibrary()
    let copy = SavedCopy()
    async let send = phone.exchange(book: a, revision: UUID()) { _ in
        phone.connection.forceCancel()
        throw NearbyFailure.busy
    }
    async let receive = tablet.exchange(book: b, revision: UUID()) { await copy.put($0) }
    do {
        _ = try await (send, receive)
        Issue.record("A broken connection cannot acknowledge a save")
    } catch {
        let afterDrop = await copy.saved ?? b
        let retried = try merge(a, into: afterDrop)
        #expect(retried.machines.count == 1)
        #expect(retried.current == a.current)
        #expect(try merge(a, into: retried) == retried)
    }
}

@Test func nearbyReconnectCanFinishWithOnlyVerifiedBlocksAndNoDuplicateCommit() async throws {
    let (phone, tablet, listener) = try await pair(matching: true)
    defer { phone.connection.cancel(); tablet.connection.cancel(); listener.cancel() }
    let history = try machine(35)
    let snapshot = try NearbySnapshot(history)
    let (digest, bytes) = try #require(snapshot.blocks.first)
    await #expect(throws: NearbyFailure.self) {
        try await tablet.resume.keep(bytes + Data([0]), digest: digest)
    }
    #expect(await tablet.resume.snapshot().isEmpty)
    for (hash, data) in snapshot.blocks { try await tablet.resume.keep(data, digest: hash) }
    #expect(await tablet.resume.snapshot().count == snapshot.blocks.count)
    let copy = SavedCopy(), a = UUID(), b = UUID()
    async let p = phone.exchange(book: history, revision: a) { _ in }
    async let t = tablet.exchange(book: MachineLibrary(), revision: b) { await copy.put($0) }
    let (pr, tr) = try await (p, t)
    #expect(await copy.saved == history)
    #expect(await tablet.resume.snapshot().isEmpty)
    async let checkP = phone.exchange(book: history, revision: a, previous: pr) { _ in
        Issue.record("Idle connection should not commit again")
    }
    async let checkT = tablet.exchange(book: history, revision: b, previous: tr) { _ in
        Issue.record("Idle connection should not commit again")
    }
    _ = try await (checkP, checkT)
}

@Test func nearbyRejectsInvalidOrOversizedMetadataAndSourceChange() throws {
    let original = try machine()
    let wire = try NearbySnapshot(original)
    var report = wire.index.reports[0]
    report.metadata.isSample = true
    #expect(throws: NearbyFailure.self) {
        try NearbyIndex(version: 1, reports: [report]).checked()
    }
    report.metadata.isSample = false
    report.metadata.source = "Other"
    #expect(throws: NearbyFailure.self) {
        try wire.merging(NearbyIndex(version: 1, reports: [report]), received: [:], into: original)
    }
    let excess = NearbyIndex(version: 1, reports: [], cached: Array(repeating: Data(count: 32), count: 4097))
    #expect(throws: NearbyFailure.self) { try excess.checked() }
}
#endif
