import Foundation
import Testing
@testable import TherapyCore

// All fixtures are synthetic. The server and ciphertext vectors were generated
// with SrpServer and SessionCipher from hass-resmed-airsense (01dae572).
@Test func airSenseFrameReassemblyAndChecksums() throws {
    let bytes = Data([0xbe,0xba,0xfe,0xca,0x92,3,2,0,0x43,0xbf,0xa6,0xa3,0xb0,0x70,0x86,0x84,0x7b,0x7d])
    #expect(try AirSenseFrame(kind: .device, payload: Data("{}".utf8)).encoded() == bytes)
    for split in 0..<bytes.count {
        var decoder = AirSenseFrame.Decoder()
        #expect(try decoder.receive(bytes.prefix(split)).isEmpty)
        let both = try decoder.receive(bytes.dropFirst(split) + bytes)
        #expect(both.map(\.payload) == [Data("{}".utf8), Data("{}".utf8)])
    }
    for index in [0, 4, 12, 16] {
        var decoder = AirSenseFrame.Decoder()
        var bad = bytes
        bad[index] ^= 1
        #expect(throws: AirSenseError.self) { try decoder.receive(bad) }
    }
}

private func number(_ n: Int) -> Data {
    var value = n
    var bytes = Data()
    while value > 127 {
        bytes.append(UInt8(value & 127) | 128)
        value >>= 7
    }
    bytes.append(UInt8(value))
    return bytes
}
private func field(_ id: Int, _ value: Int) -> Data { number(id << 3) + number(value) }
private func field(_ id: Int, _ data: Data) -> Data { number(id << 3 | 2) + number(data.count) + data }
private let noon = 1_735_761_600_000 // 2025-01-01 20:00 UTC, noon in Los Angeles
private let day = 86_400_000
private func summaryRecord(_ start: Int, _ body: Data = Data()) -> Data {
    field(2, field(2, start) + field(3, start + day) + body)
}
private func sampleSpool(nextDay: Bool = true) -> Data {
    let session = field(1, noon + 10 * 3_600_000) + field(2, 401)
    var body = field(5, 401) + field(6, field(1, session))
    body += field(7, 135) + field(9, 135) + field(11, 32)
    body += field(14, field(2, 4) + field(4, 22)) + field(21, field(3, 950))
    body += field(25, field(2, 1450)) + field(39, 2)
    return (nextDay ? summaryRecord(noon + day) : Data()) + summaryRecord(noon, body)
}

@Test func airSenseSummaryUsesMachineDayAndNormalizesUnits() throws {
    let time = Date(timeIntervalSince1970: Double(noon + day) / 1000 + 60)
    let zone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let report = try AirSenseSummary.decode(sampleSpool(), zone: zone, now: time)
    #expect(report.nights.count == 2)
    let night = report.nights[0]
    #expect(night.day.iso == "2025-01-01")
    #expect(night.minutes == 401)
    #expect(night.pairs == 2)
    #expect(night.intervals.map(\.duration) == [24060])
    #expect(night.leak == 13.2)
    #expect(night.ahi == 1.35)
    #expect(night.apnea == 0)
    #expect(night.hypopnea == 1.35)
    #expect(night.score == 97)
    #expect(night.scoreName == "Estimated score")
    #expect([night.usagePoints, night.sealPoints, night.eventPoints, night.maskPoints] == [67, 20, 5, 5])
    #expect(night.traces == nil)
    #expect(night.metrics?.first { $0.name == "Mask pressure P95" }?.value == 9.5)
    #expect(night.metrics?.first { $0.name == "Respiratory rate median" }?.value == 14.5)
    #expect(night.metrics?.first { $0.name == "Central apnea index" }?.value == 0.32)
    let details = NightDetails(night)
    #expect(details.highlights.map(\.reading.value) == [14.5, 2.4, 0])
    #expect(details.sections.first?.items.map(\.name) == [
        "Apneas per hour", "Hypopneas per hour", "Obstructive apnea index", "Central apnea index",
        "Unclassified apnea index", "RERA index", "Cheyne–Stokes respiration"
    ])
    #expect(report.nights[1].ahi == nil)
    #expect(report.nights[1].provisional == true)
    #expect(report.nights[1].score == nil)
    #expect(ScoreSnapshot(archive: report)?.score == 97)
    #expect(PersonalSnapshot(report)?.latest.score == 97)
    #expect(HomeEvent(archive: report, fields: [.score])?.score == 97)
    #expect(HomeEvent(archive: report, fields: [.usage])?.score == nil)
}

@Test func airSensePointsFollowEachBandAndUsageRounding() throws {
    func score(_ minutes: Int = 420, leak: Double = 0, ahi: Double = 0, pairs: Int = 1) throws -> AirSenseScore {
        try #require(AirSenseScore(minutes: minutes, leak: leak, ahi: ahi, pairs: pairs))
    }
    for (minutes, points) in [(59, 0), (60, 10), (62, 10), (63, 11), (138, 23),
                              (406, 68), (416, 69), (417, 70), (420, 70), (700, 70)] {
        #expect(try score(minutes).usage == points)
    }
    for band in 0...19 {
        let boundary = Double(17 + 2 * band)
        #expect(try score(leak: boundary - 0.01).seal == 20 - band)
        #expect(try score(leak: boundary).seal == 19 - band)
    }
    for band in 0...4 {
        let boundary = Double(7 + 3 * band)
        #expect(try score(ahi: boundary - 0.01).events == 5 - band)
        #expect(try score(ahi: boundary).events == 4 - band)
    }
    for (index, points) in [5, 5, 4, 3, 1, 0, 0].enumerated() {
        #expect(try score(pairs: index + 1).mask == points)
    }
    #expect(try score().total == 100)
    #expect(try score(0, pairs: 0).total == 0)
    #expect(try score(406, leak: 20.4, ahi: 7.5, pairs: 5).total == 91)
    #expect(try score(60, leak: 95, ahi: 40, pairs: 12).total == 10)
    #expect(AirSenseScore(minutes: 360, leak: .nan, ahi: 1, pairs: 1) == nil)
    #expect(AirSenseScore(minutes: 360, leak: 1, ahi: -.infinity, pairs: 1) == nil)
}

@Test func directScoresRespectMissingMeasurementsAndOriginalReports() throws {
    let date = try #require(Day("2026-01-01"))
    let used = Night(day: date, minutes: 406, ahi: 1, leak: 16.8, pairs: 1, provisional: true)
    func apply(_ night: Night, source: String = AirSenseSummary.source) throws -> Night {
        try Transfer.validated(Archive(source: source, created: date.value, zone: "GMT", nights: [night])).nights[0]
    }
    #expect(try apply(used).score == 98)
    for name in ["Transcend Micro", "All machines", MyAirImport.source, "HMS-CPAP", "CSV"] {
        #expect(try apply(used, source: name) == used)
    }
    var missing = used
    missing.ahi = nil
    #expect(try apply(missing).score == nil)
    missing = used
    missing.leak = nil
    #expect(try apply(missing).score == nil)
    missing = used
    missing.pairs = 0
    #expect(try apply(missing).score == nil)
    missing.pairs = nil
    #expect(try apply(missing).score == nil)
    var totalLeak = used
    totalLeak.totalLeak = true
    #expect(try apply(totalLeak) == totalLeak)
    var original = used
    original.score = 87
    #expect(try apply(original) == original)
    let closed = Night(day: date, minutes: 0, pairs: 0, provisional: false)
    #expect(try apply(closed).score == 0)
}

@Test func airSenseRejectsBrokenOrDuplicateSummaries() throws {
    for bad in [Data(), Data([18, 1, 16]), Data(repeating: 255, count: 11), Data([18, 3, 13, 1, 2]),
                Data(sampleSpool().dropLast()), summaryRecord(noon, field(5, 9999)),
                summaryRecord(noon) + summaryRecord(noon)] {
        #expect(throws: (any Error).self) { try AirSenseSummary.decode(bad, zone: .gmt) }
    }
}

#if canImport(CommonCrypto)
private typealias RPC = AirSenseSession.Object
private typealias Action = AirSenseSession.Action
private let server = "52e7eb7af0447bb6cbe577fe81cf7cbe84446c08f56bb9afa78744013de5a49e" +
    "bb6cf50c8a0ebc31e3e3762ca9eacf384b41949e1a99c931358fd405bc56938c" +
    "69f823f9d8ae79658ac5ff8c1f73338ade77796235b8e23843cc1da1eeddfa3b" +
    "6e4e3525e6239b474dc0c78bb74c9a550a9e255529f39958d3d197b8de5fd8b2" +
    "292b52a23800234498d686ce166897b55d30017b6ca847ee57e6deae9d5ffd4d" +
    "02febcccc630a6d9ead9bb044a0cc4c82434773645bcc922332fead600b21af5" +
    "e366b3c4695c5a2abf908c9b6275dda0f4bf5a509d0faa495d0273f7597c36c3" +
    "76ea0350f2c13e02786f296d75c79f982c6f7eb93e00fbb531d851a789896ddb"
private let clientProof = "F287E8F36626C069A54AD540856B3976B96DCDED264AAD6B3238F9D052210AEA"
private let serverProof = "59768260B94E98E16B6E3A7223A011C567CDC9EC63E3D20E068EC48F9D692729"
private let nonce = "12345678"
private let sampleKey = AirSenseKey(clientID: "test", secret: try! Data(airHex: "b804c6d8060b449e94c89f7d97b10aab073026bfd55b30c891ed37b775183be5"))
private let cipher = try! AirSenseCipher(sampleKey, nonce: Data(airHex: nonce))

private func packet(_ message: RPC, encrypted: Bool = true) throws -> Data {
    let body = try JSONSerialization.data(withJSONObject: message)
    return try AirSenseFrame(kind: encrypted ? .deviceSecure : .device,
                             payload: encrypted ? cipher.encrypt(body) : body).encoded()
}
private func outgoing(_ action: Action, _ method: String, encrypted: Bool = true) throws -> RPC {
    guard case .write(let bytes) = action else { throw AirSenseError.malformed }
    var decoder = AirSenseFrame.Decoder()
    let frame = try #require(decoder.receive(bytes).first)
    #expect(frame.kind == (encrypted ? .appSecure : .app))
    let body = try encrypted ? cipher.decrypt(frame.payload) : frame.payload
    let rpc = try #require(JSONSerialization.jsonObject(with: body) as? RPC)
    #expect(rpc["method"] as? String == method)
    #expect(rpc["jsonrpc"] as? String == (encrypted ? "1.0" : "2.0"))
    return rpc
}

@Test func airSensePairsWithLeadingZeroAndVerifiesMachine() throws {
    var session = AirSenseSession()
    let exchange = try AirSenseExchange(random: Data(0..<32))
    let first = try outgoing(session.pair(exchange), "StartKeyExchange", encrypted: false)
    #expect((first["params"] as? RPC)?["clientPk"] as? String == exchange.publicKey.airHex)
    let start = try packet(["id": 1, "result": ["serverPk": server, "salt": Data(0..<16).airHex]], encrypted: false)
    let prompt = try session.receive(start)
    guard case .enterCode = prompt.first else { Issue.record("Missing prompt"); return }
    let challenge = try #require(session.challenge)
    let proof = try challenge.proof(for: "0427")
    #expect(proof.confirmation.airHex == clientProof)
    let wrong = try challenge.proof(for: "0428")
    #expect(throws: AirSenseError.pairing) {
        try wrong.verified(clientID: "test", confirmation: Data(airHex: serverProof))
    }
    #expect(throws: AirSenseError.pairing) {
        try exchange.proof(code: "0427", serverKey: Data([0]), salt: Data(0..<16))
    }
    let request = try outgoing(session.confirm(proof), "ConfirmKeyExchange", encrypted: false)
    #expect((request["params"] as? RPC)?["clientConfirmation"] as? String == clientProof)
    var bad = session
    #expect(throws: AirSenseError.code) {
        try bad.receive(packet(["id": 1, "error": ["code": -1]], encrypted: false))
    }
    #expect(throws: AirSenseError.pairing) {
        try bad.receive(packet(["id": 1, "result": ["serverConfirmation": "AB", "clientId": "test", "nonce": nonce]], encrypted: false))
    }
    let accepted = try session.receive(packet(["id": 1, "result": [
        "serverConfirmation": serverProof, "clientId": "test", "nonce": nonce]], encrypted: false))
    guard case .save(let key) = accepted.first else { Issue.record("Missing pairing"); return }
    #expect(key.secret == sampleKey.secret)
    _ = try outgoing(accepted[1], "SubscribeEvent")
}

@Test func airSenseOpensIndependentCiphertext() throws {
    let bytes = try Data(airHex: "bebafeca960340007a3a76aad6c665d0000102030405060708090a0b0c0d0e0f" +
        "041f8eb29a5823c770324e4c0740e0a28dffc7a11aa1df1e203c8355c1e977bc1fc483e579fe1e3dc92de9bbd47e332b")
    var decoder = AirSenseFrame.Decoder()
    let frame = try #require(decoder.receive(bytes).first)
    #expect(try cipher.decrypt(frame.payload) == Data(#"{"id":2,"result":{"FGState":"Standby"}}"#.utf8))
    #expect(throws: AirSenseError.malformed) { try cipher.decrypt(frame.payload.dropLast()) }
}

private func openSession() throws -> AirSenseSession {
    var session = AirSenseSession()
    _ = try outgoing(session.reconnect(sampleKey), "RequestSession", encrypted: false)
    var rejected = session
    #expect(throws: AirSenseError.rejected) {
        try rejected.receive(packet(["id": 1, "error": ["code": -11005]], encrypted: false))
    }
    let check = try session.receive(packet(["id": 1, "result": ["challenge": "00112233", "nonce": nonce]], encrypted: false))
    let request = try outgoing(check[0], "CheckSessionIntegrity", encrypted: false)
    #expect((request["params"] as? RPC)?["response"] as? String == "AED9A8BA84A9100556AAD67420F37F01E65615C68DAB189927CD42AB52FCC7DC")
    rejected = session
    #expect(throws: AirSenseError.rejected) {
        try rejected.receive(packet(["id": 1, "result": ["confirmation": false]], encrypted: false))
    }
    let ack = try session.receive(packet(["id": 1, "result": ["confirmation": true]], encrypted: false))
    _ = try outgoing(ack[0], "SubscribeEvent")
    let read = try session.receive(packet(["id": 2, "result": true]))
    _ = try outgoing(read[0], "Get")
    let status = try session.receive(packet(["id": 3, "result": ["FGState": "Standby"]]))
    guard case .status(.standby) = status.first, session.ready else { throw AirSenseError.malformed }
    return session
}

@Test func airSenseOnlyAcceptsEncryptedSessionEvents() throws {
    var session = try openSession()
    let event: RPC = ["method": "EventNotification", "params": ["dataId": "FGState",
        "events": [["value": "Therapy"], ["value": "Standby"], ["value": "MaskFit"], ["value": "TestDrive"], ["value": "?"]]]]
    #expect(try session.receive(packet(event, encrypted: false)).isEmpty)
    let actions = try session.receive(packet(event))
    let active: [Bool?] = actions.map { if case .status(let state) = $0 { state.active } else { nil } }
    #expect(active == [true, false, nil, nil, nil])
    _ = try outgoing(session.refresh(), "Get")
    #expect(!session.ready)
}

@Test func airSenseSummaryWaitsForAckAndAllFragments() throws {
    var session = try openSession()
    let rpc = try outgoing(session.readNights(), "StartSpool")
    let address = (rpc["params"] as? RPC)?["spoolAddress"] as? RPC
    #expect(address?["Summary"] != nil)
    let pull = try session.receive(packet(["id": 4, "result": ["spoolId": 9]]))
    _ = try outgoing(pull[0], "PullSpoolFragments")
    let ack = try packet(["id": 5, "result": true])
    func fragment(_ params: RPC) throws -> Data { try packet(["method": "SpoolFragment", "params": params]) }
    let data = sampleSpool()
    let first = try fragment(["spoolId": 9, "data": data.prefix(10).base64EncodedString()])
    let last = try fragment(["spoolId": 9, "seq": 1, "status": "SPOOL_COMPLETE", "data": data.dropFirst(10).base64EncodedString()])
    #expect(try session.receive(fragment(["spoolId": 8, "status": "SPOOL_COMPLETE"])).isEmpty)
    var broken = session
    #expect(throws: AirSenseError.lostFragment) { try broken.receive(last) }
    #expect(throws: AirSenseError.lostFragment) { try broken.receive(fragment(["spoolId": 9, "data": "**"])) }
    #expect(throws: AirSenseError.noHistory) { try broken.receive(fragment(["spoolId": 9, "status": "ERROR_DATA_UNAVAILABLE"])) }
    for order in [[ack, first, last], [first, last, ack]] {
        var reader = session
        for frame in order.dropLast() {
            _ = try reader.receive(frame)
            #expect(!reader.ready)
        }
        let actions = try reader.receive(order[2])
        guard case .summary(let report, false) = actions.first else { Issue.record("Missing report"); return }
        #expect(report == data)
        #expect(reader.ready)
    }
}
#endif

private let stopTime = Date(timeIntervalSince1970: Double(noon) / 1000 + 10 * 3600 + 401 * 60)

private func waitingForNight() -> AirSenseMonitor {
    var monitor = AirSenseMonitor()
    monitor.setAutomatic(true)
    monitor.observe(true, continuous: false, now: stopTime.addingTimeInterval(-3600))
    monitor.observe(false, continuous: true, now: stopTime)
    return monitor
}

private func restored(_ monitor: AirSenseMonitor) throws -> AirSenseMonitor {
    try JSONDecoder().decode(AirSenseMonitor.self, from: JSONEncoder().encode(monitor))
}

@Test func airSenseOptInAndSessionTransitions() throws {
    var monitor = AirSenseMonitor()
    #expect(!monitor.automatic)
    #expect(monitor.observe(false, continuous: false, now: stopTime) == nil)
    #expect(monitor.observe(true, continuous: true, now: stopTime) == true)
    #expect(monitor.observe(true, continuous: true, now: stopTime) == nil)
    #expect(monitor.observe(false, continuous: true, now: stopTime) == false)
    #expect(monitor.pending == nil)
    monitor.setAutomatic(true)
    // Mask fitting and test drives don't produce end events.
    monitor.observe(true, continuous: true, now: stopTime)
    #expect(monitor.observe(nil, continuous: true, now: stopTime) == nil)
    #expect(monitor.observe(false, continuous: true, now: stopTime) == nil)
    #expect(monitor.pending == nil)
    #expect(monitor.observe(true, continuous: true, now: stopTime.addingTimeInterval(2 * 86400)) == true)
}

@Test func airSenseRestoredSubscriptionAndDroppedLinkHaveDifferentSemantics() throws {
    var active = AirSenseMonitor()
    active.setAutomatic(true)
    active.observe(true, continuous: false, now: stopTime.addingTimeInterval(-3600))
    var uninterrupted = try restored(active)
    #expect(uninterrupted.canResumeEvents(now: stopTime))
    #expect(uninterrupted.observe(false, continuous: true, now: stopTime) == false)
    #expect(uninterrupted.observe(false, continuous: true, now: stopTime) == nil)
    #expect(uninterrupted.pending != nil)
    var dropped = try restored(active)
    let reconnected = stopTime.addingTimeInterval(3600)
    #expect(dropped.observe(false, continuous: false, now: reconnected) == nil)
    let requestRead = dropped.beginRead(now: reconnected)
    let request = try #require(requestRead)
    let report = try AirSenseSummary.decode(sampleSpool(nextDay: false), zone: .gmt, now: reconnected)
    #expect(dropped.accept(report, for: request) == true)
    var stale = try restored(active)
    let later = stopTime.addingTimeInterval(86400)
    #expect(!stale.canResumeEvents(now: later))
    #expect(stale.observe(false, continuous: false, now: later) == nil)
    #expect(stale.pending == nil)
}

@Test func airSenseResumeCancelsFirstSaveAndMatchesFinalMaskInterval() throws {
    let start = stopTime.addingTimeInterval(-7200)
    let pause = start.addingTimeInterval(3600)
    let restart = pause.addingTimeInterval(180)
    var monitor = AirSenseMonitor()
    monitor.setAutomatic(true)
    monitor.filter = SessionFilter()
    func observe(_ active: Bool, _ now: Date) -> Bool? {
        monitor.observe(active, continuous: true, now: now)
        return monitor.filter?.observe(active, at: now, minimum: 0, grace: SessionTiming.defaultGrace)
    }
    #expect(observe(false, start.addingTimeInterval(-1)) == nil)
    #expect(observe(true, start) == true)
    #expect(observe(false, pause) == nil)
    #expect(monitor.pending != nil)
    monitor = try restored(monitor)
    #expect(observe(true, restart) == nil)
    #expect(monitor.pending == nil)
    #expect(observe(false, stopTime) == nil)
    let confirmed = stopTime.addingTimeInterval(300)
    #expect(observe(false, confirmed) == false)
    let attempt = monitor.beginRead(now: confirmed)
    let request = try #require(attempt)
    let end = try #require(request.session)
    #expect(end.start == start && end.stop == stopTime)
    #expect(end.duration == 7020)

    // A fast clock must agree at both ends of the last recorded interval.
    let night = Night(day: Day(local: start, zone: .gmt), minutes: 117, pairs: 2, timeline: [
        Moment(kind: .maskOn, time: start.addingTimeInterval(240)),
        Moment(kind: .maskOff, time: pause.addingTimeInterval(240)),
        Moment(kind: .maskOn, time: restart.addingTimeInterval(240)),
        Moment(kind: .maskOff, time: stopTime.addingTimeInterval(240))
    ])
    let report = Archive(source: AirSenseSummary.source, created: confirmed, zone: "GMT", nights: [night])
    #expect(monitor.accept(report, for: request) == true)
    #expect(report.nights[0].intervals.count == 2)
}

@Test func airSenseAutomaticReadWaitsForMatchingCompleteSession() throws {
    var monitor = waitingForNight()
    let attemptRead = monitor.beginRead(now: stopTime)
    let attempt = try #require(attemptRead)
    let archive = try AirSenseSummary.decode(sampleSpool(), zone: .gmt, now: stopTime.addingTimeInterval(86400))
    // The machine can include tomorrow's empty provisional day.
    #expect(archive.latestForAlert?.minutes == 401)
    var invalid = archive
    invalid.incomplete = true
    #expect(monitor.accept(invalid, for: attempt) == false)
    invalid = archive
    invalid.nights[0].timeline = nil
    #expect(monitor.accept(invalid, for: attempt) == false)
    invalid.nights[0].timeline = [.init(kind: .maskOn, time: stopTime.addingTimeInterval(-1200)),
                                  .init(kind: .maskOff, time: stopTime.addingTimeInterval(-1000))]
    #expect(monitor.accept(invalid, for: attempt) == false)
    invalid.nights[0].timeline?.append(.init(kind: .maskOn, time: stopTime))
    #expect(monitor.accept(invalid, for: attempt) == false)
    monitor = try restored(monitor)
    #expect(monitor.beginRead(now: stopTime.addingTimeInterval(1)) == nil)
    let secondRead = monitor.beginRead(now: stopTime.addingTimeInterval(5))
    let second = try #require(secondRead)
    #expect(monitor.accept(archive, for: attempt) == false)
    #expect(monitor.accept(archive, for: second) == true)
    monitor = try restored(monitor)
    #expect(monitor.pending == nil)
    #expect(monitor.accept(archive, for: second) == false)
    monitor.observe(true, continuous: true, now: stopTime.addingTimeInterval(20))
    monitor.observe(false, continuous: true, now: stopTime.addingTimeInterval(45))
    let thirdRead = monitor.beginRead(now: stopTime.addingTimeInterval(46))
    let third = try #require(thirdRead)
    #expect(monitor.accept(archive, for: third) == false)
}

@Test func noonRolloverWaitsForTheActualStopAndExplainsRetries() throws {
    let boundary = noon + day
    let now = Date(timeIntervalSince1970: Double(boundary) / 1000 + 300)
    let zone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let early = field(1, boundary - 390 * 60_000) + field(2, 390)
    let previous = summaryRecord(noon, field(5, 390) + field(6, field(1, early)))
    var monitor = AirSenseMonitor()
    monitor.setAutomatic(true)
    monitor.observe(true, continuous: false, now: now.addingTimeInterval(-60))
    monitor.observe(false, continuous: true, now: now)
    let attempt = monitor.beginRead(now: now)
    let request = try #require(attempt)
    let stale = try AirSenseSummary.decode(previous + summaryRecord(boundary), zone: zone, now: now)
    #expect(monitor.reasonToWait(stale, for: request) == .mismatch)
    #expect(monitor.accept(stale, for: request) == false)
    let fresh = field(1, boundary)
    let open = summaryRecord(boundary, field(5, 5) + field(6, field(1, fresh)))
    let pending = try AirSenseSummary.decode(previous + open, zone: zone, now: now)
    #expect(monitor.reasonToWait(pending, for: request) == .pending)
    #expect(monitor.accept(pending, for: request) == false)
    let finished = summaryRecord(boundary, field(5, 5) + field(6, field(1, fresh + field(2, 5))))
    let complete = try AirSenseSummary.decode(previous + finished, zone: zone, now: now)
    #expect(complete.nights.map(\.minutes) == [390, 5])
    #expect(monitor.accept(complete, for: request) == true)
    #expect(monitor.reasonToWait(complete, for: request) == .superseded)
}

@Test func airSenseRetriesAreBoundedAndCancelledWhenTherapyResumesOrUserOptsOut() throws {
    let archive = try AirSenseSummary.decode(sampleSpool(), zone: .gmt, now: stopTime.addingTimeInterval(86400))
    var monitor = waitingForNight()
    let requestRead = monitor.beginRead(now: stopTime)
    let request = try #require(requestRead)
    var disabled = monitor
    disabled.setAutomatic(false)
    #expect(disabled.pending == nil && !disabled.accept(archive, for: request))
    var restarted = monitor
    restarted.observe(true, continuous: true, now: stopTime.addingTimeInterval(2))
    #expect(restarted.pending == nil && !restarted.accept(archive, for: request))
    for _ in 0..<12 {
        let next = try #require(monitor.pending?.next)
        _ = monitor.beginRead(now: next)
    }
    #expect(monitor.pending?.expired == true)
    #expect(monitor.beginRead(now: stopTime.addingTimeInterval(8000)) == nil)
    var stale = waitingForNight()
    #expect(stale.beginRead(now: stopTime.addingTimeInterval(2 * 86400)) == nil)
}

@Test func airSenseHistoryPreservesOlderNightsAndSeparatesDevicesAndImports() throws {
    let report = try AirSenseSummary.decode(sampleSpool(), zone: .gmt, now: stopTime.addingTimeInterval(86400))
    let id = UUID()
    let current = AirSenseReport(historyID: id, archive: report)
    var earlier = report
    let old = Night(day: report.nights[0].day.advanced(-30), minutes: 410)
    earlier.created = stopTime.addingTimeInterval(-7200)
    earlier.nights = [old, Night(day: report.nights[0].day, minutes: 280, provisional: true)]
    let prior = AirSenseReport(historyID: id, archive: earlier)
    let combined = try #require(try current.merging(into: prior))
    #expect(combined.archive.nights == [old] + report.nights)
    #expect(try current.merging(into: combined) == combined)
    #expect(try prior.merging(into: combined) == combined)
    #expect(try current.merging(into: .init(historyID: UUID(), archive: earlier)) == nil)
    earlier.zone = "Asia/Tokyo"
    #expect(try current.merging(into: .init(historyID: id, archive: earlier)) == nil)
    earlier = report
    earlier.source = "myAir"
    #expect(try current.merging(into: .init(historyID: id, archive: earlier)) == nil)
    let backup = try Transfer.backup(combined.archive)
    #expect(!String(decoding: backup, as: UTF8.self).contains(id.uuidString))
    #expect(try Transfer.read(backup) == combined.archive)
}

#if canImport(CommonCrypto)
@Test func airSenseEmptyLogDoesNotEndSubscriptionOrBlockRetry() throws {
    var session = try openSession()
    _ = try outgoing(session.readNights(), "StartSpool")
    let pull = try session.receive(packet(["id": 4, "result": ["spoolId": 17]]))
    _ = try outgoing(pull[0], "PullSpoolFragments")
    let fragment = try packet(["method": "SpoolFragment", "params": ["spoolId": 17, "status": "ERROR_DATA_UNAVAILABLE"]])
    #expect(throws: AirSenseError.noHistory) { try session.receive(fragment) }
    session.finishUnavailableRead()
    #expect(session.ready)
    #expect(try session.receive(packet(["id": 5, "result": true])).isEmpty)
    let retry = try outgoing(session.readNights(), "StartSpool")
    #expect(retry["id"] as? Int == 6)
    let event = try packet(["method": "EventNotification", "params": ["dataId": "FGState", "events": [["value": "Therapy"]]]])
    let response = try session.receive(event)
    guard case .status(.therapy) = response.first else { Issue.record("Expected live state during read"); return }
}
#endif

#if canImport(CommonCrypto)
private actor CapturedNights {
    var events = [HomeEvent]()
    func record(_ message: HomeMessage) {
        if case .event(let event) = message { events.append(event) }
    }
}

@MainActor @Test func airSenseStopThenAutomaticReadPublishesOnlySelectedFieldsOnce() async throws {
    let log = CapturedNights()
    let settings = HomeSettings(address: "https://example.org/api/webhook/test",
                                fields: [.ahi], sendNights: true, sendEnd: true)
    let home = HomeSharing(load: { settings }, persist: { _ in }) { _, message in await log.record(message) }
    var session = try openSession()
    var monitor = AirSenseMonitor()
    monitor.setAutomatic(true)
    monitor.observe(true, continuous: false, now: stopTime.addingTimeInterval(-1200))
    monitor = try restored(monitor)
    let stop = try packet(["method": "EventNotification", "params": ["dataId": "FGState",
                           "events": [["value": "Standby"], ["value": "Idle"]]]])
    for action in try session.receive(stop) {
        if case .status(let state) = action,
           let active = monitor.observe(state.active, continuous: true, now: stopTime) {
            home.session(active: active)
        }
    }
    let attempt = monitor.beginRead(now: stopTime)
    let request = try #require(attempt)
    let start = try outgoing(session.readNights(now: stopTime, automatic: true), "StartSpool")
    let address = (start["params"] as? RPC)?["spoolAddress"] as? RPC
    let since = (address?["Summary"] as? RPC)?["fromDateTime"] as? String
    #expect(since == stopTime.addingTimeInterval(-3 * 86400).ISO8601Format().replacingOccurrences(of: "Z", with: ".000Z"))
    let pull = try session.receive(packet(["id": 4, "result": ["spoolId": 23]]))
    _ = try outgoing(pull[0], "PullSpoolFragments")
    _ = try session.receive(packet(["id": 5, "result": true]))
    let fragment = try packet(["method": "SpoolFragment", "params": ["spoolId": 23, "status": "SPOOL_COMPLETE",
                               "data": sampleSpool(nextDay: false).base64EncodedString()]])
    for frame in [fragment, fragment] {
        for action in try session.receive(frame) {
            if case .summary(let data, false) = action {
                let result = try AirSenseSummary.decode(data, zone: .gmt, now: stopTime)
                if monitor.accept(result, for: request) { home.installed(result) }
            }
        }
    }
    while home.busy { await Task.yield() }
    let events = await log.events
    #expect(events.map(\.event_type) == [.ended, .night])
    #expect(events.first?.ahi == nil)
    #expect(events.last?.ahi == 1.35)
    #expect(events.last?.usage_minutes == nil && events.last?.leak_l_min == nil)
    #expect(events.last?.partial == true)
    #expect(session.ready && monitor.pending == nil)
    _ = try outgoing(session.refresh(), "Get")
}
#endif

#if canImport(CommonCrypto)
@Test func airSenseLiveStreamUsesAuthenticatedMessagesAndReleasesTheRequestLane() throws {
    var session = try openSession()
    let start = try outgoing(session.stream(true), "StartStream")
    let params = try #require(start["params"] as? RPC)
    #expect(params["dataIds"] as? [String] == LiveReadings.ids)
    #expect(params["sampleIntervalMs"] as? Int == 5000)
    var unsupported = session
    _ = try unsupported.receive(packet(["id": 4, "error": ["code": -1]]))
    #expect(unsupported.ready)
    _ = try outgoing(unsupported.refresh(), "Get")
    _ = try session.receive(packet(["id": 4, "result": true]))
    let push: RPC = ["method": "StreamData", "params": ["data": [["Leak-50hz": [0.5]]]]]
    #expect(try session.receive(packet(push, encrypted: false)).isEmpty)
    let actions = try session.receive(packet(push))
    guard case .readings(let reading) = actions.first else { Issue.record("No live reading"); return }
    #expect(reading.leak == 30)
    let stop = try outgoing(session.stream(false), "StartStream")
    #expect((stop["params"] as? RPC)?["dataIds"] as? [String] == [])
    _ = try session.receive(packet(["id": 5, "result": true]))
    _ = try outgoing(session.readNights(automatic: true), "StartSpool")
}
#endif

func acrossNoon(later: Int = 0, stopOffset: Int = 0, restartOffset: Int = 0) throws -> Archive {
    let boundary = noon + day
    let before = 330, after = 18
    let start = field(1, boundary - before * 60_000 + stopOffset * 1000) + field(2, before)
    let first = field(5, before) + field(6, field(1, start)) + field(7, 200) + field(14, field(4, 12))
    let tail = field(1, boundary + restartOffset * 1000) + field(2, after)
    var sessions = field(1, tail)
    if later > 0 {
        sessions += field(1, field(1, boundary + 600 * 60_000) + field(2, later))
    }
    let second = field(5, after + later) + field(6, sessions) + field(7, 800) + field(14, field(4, 12))
    let zone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let now = Date(timeIntervalSince1970: Double(boundary) / 1000 + Double(later > 0 ? 601 + later : after + 1) * 60)
    return try AirSenseSummary.decode(summaryRecord(noon, first) + summaryRecord(boundary, second), zone: zone, now: now)
}

@Test func minuteRoundedNoonSplitRepairsSavedHistoryWithoutCountingTheGap() throws {
    var raw = try acrossNoon(stopOffset: -60)
    raw.nights[0].ahi = 1.8
    let pairing = UUID()
    var library = MachineLibrary()
    try library.add(raw, pairing: pairing)
    library = try MachineLibrary.decode(JSONEncoder().encode(library))
    let original = try #require(library.report(joinNoon: false))
    #expect(original.nights.map(\.minutes) == [330, 18])
    #expect(original.nights.map(\.score) == [85, 29])
    let report = try #require(library.current)
    try #require(report.nights.count == 1)
    let night = report.nights[0]
    let start = try #require(raw.nights.first?.intervals.first?.start)
    let stop = try #require(raw.nights.last?.intervals.last?.end)
    #expect(night.day == raw.nights[0].day)
    #expect(night.minutes == 348 && night.pairs == 1 && night.provisional == false)
    #expect(night.score == 88)
    #expect(night.timeline?.map(\.time) == [start, stop])
    #expect(night.therapyHours(zone: report.zone).map(\.minutes) == [31, 60, 60, 60, 60, 59, 18])
    #expect(ScoreSnapshot(archive: report)?.minutes == 348)
    #expect(AlertRule.wakeNight(raw, source: raw.source, ended: stop) == night)
    try library.add(acrossNoon(later: 420, stopOffset: -60), pairing: pairing)
    #expect(library.current?.nights.map(\.minutes) == [348, 420])
}

@Test func noonSplitUsesTheTwoBoundaryMinutesOnly() throws {
    let rounded = try acrossNoon(stopOffset: -50, restartOffset: 20)
    let report = AirSenseSummary.nightly(rounded)
    #expect(report.nights.map(\.minutes) == [348])
    let hours = report.nights[0].therapyHours(zone: report.zone)
    #expect(abs(hours.reduce(0) { $0 + $1.minutes } - 348) < 0.001)
    for separate in [try acrossNoon(stopOffset: -61), try acrossNoon(restartOffset: 60)] {
        #expect(AirSenseSummary.nightly(separate) == separate)
    }
}

@Test func fastMachineClockRequiresBothObservedEdgesForWakeResults() throws {
    var raw = try acrossNoon(stopOffset: -60)
    let start = try #require(raw.nights[0].intervals.first?.start).addingTimeInterval(-370)
    let stop = try #require(raw.nights[1].intervals.last?.end).addingTimeInterval(-335)
    raw.created = stop.addingTimeInterval(2)
    var filter = SessionFilter()
    filter.reset(true, at: start)
    var monitor = AirSenseMonitor()
    monitor.setAutomatic(true)
    monitor.observe(true, continuous: false, now: start)
    monitor.filter = filter
    monitor.observe(false, continuous: true, now: stop)
    monitor = try restored(monitor)
    let attempt = monitor.beginRead(now: stop)
    let request = try #require(attempt)
    #expect(monitor.reasonToWait(raw, for: request) == nil)
    #expect(AlertRule.wakeNight(raw, source: raw.source, ended: stop, observed: request.session)?.minutes == 348)
    #expect(AlertRule.wakeNight(raw, source: raw.source, ended: stop) == nil)
    var tailOnly = raw
    tailOnly.nights.removeFirst()
    #expect(monitor.reasonToWait(tailOnly, for: request) == .mismatch)
    var stale = raw
    stale.created = stop.addingTimeInterval(-60)
    #expect(monitor.reasonToWait(stale, for: request) == .mismatch)
    let accepted = monitor.accept(raw, for: request)
    #expect(accepted)

    monitor.setAutomatic(false)
    monitor.requestSummary(for: SessionEnd(start: start, stop: stop), now: stop)
    let summary = monitor.beginRead(now: stop)
    let pending = try #require(summary)
    #expect(monitor.reasonToWait(raw, for: pending) == .unchanged)
    let tooEarly = SessionEnd(start: start.addingTimeInterval(-300), stop: stop.addingTimeInterval(-300))
    #expect(AlertRule.wakeNight(raw, source: raw.source, ended: tooEarly.stop, observed: tooEarly) == nil)
}

@Test func noonSplitProjectsOneNightForHistoryWidgetAndWakeSummary() throws {
    var raw = try acrossNoon()
    let stop = try #require(raw.nights.last?.intervals.last?.end)
    let first = try #require(raw.nights.first?.intervals.first?.start)
    raw.nights[0].traces = [Trace(name: "Leak", unit: "L/min", points: [.init(time: first, value: 8)])]
    raw.nights[1].traces = [Trace(name: "Leak", unit: "L/min", points: [.init(time: stop.addingTimeInterval(-60), value: 10)])]
    let id = UUID()
    var library = MachineLibrary()
    try library.add(raw, pairing: id)
    try library.add(raw, pairing: id)
    library = try MachineLibrary.decode(JSONEncoder().encode(library))
    #expect(library.report(joinNoon: false)?.nights.map(\.minutes) == [330, 18])
    let report = try #require(library.current)
    #expect(report.nights.map(\.minutes) == [348])
    let night = try #require(report.nights.last)
    #expect(night.day == raw.nights[0].day)
    #expect(night.intervals == [DateInterval(start: first, end: stop)])
    #expect(night.traces?.first?.points.map(\.value) == [8, 10])
    #expect(night.therapyHours(zone: report.zone).reduce(0) { $0 + $1.minutes } == 348)
    #expect(night.provisional == false)
    #expect(night.pairs == 1)
    #expect(abs((night.ahi ?? 0) - (330 * 2.0 + 18 * 8.0) / 348) < 0.0001)
    #expect(night.usagePoints == 58)
    #expect(night.score != raw.nights.last?.score)
    #expect(ScoreSnapshot(archive: report)?.minutes == 348)
    #expect(AirSenseSummary.nightly(report) == report)
    #expect(AlertRule.wakeNight(raw, source: raw.source, ended: stop) == night)
    #expect(AlertRule.wakeNight(raw, source: raw.source, ended: stop.addingTimeInterval(-600)) == nil)
    var rule = AlertRule(.summary)
    rule.timing = .ended
    rule.fields = [.duration, .ahi, .leak, .score]
    let text = rule.text(nights: [night], stopped: stop)
    #expect(text.body.contains("5h 48m of therapy"))
    #expect(text.body.contains("OpenSnooze estimate"))
    #expect(text.body.contains("AHI 2.3"))
    #expect(!text.body.contains("AHI 8"))
    #expect(text.body.contains("Leak 7.2 L/min"))
}

@Test func nextCumulativeReadDoesNotCountTheNoonTailTwice() throws {
    let id = UUID()
    var library = MachineLibrary()
    try library.add(acrossNoon(), pairing: id)
    let next = try acrossNoon(later: 420)
    try library.add(next, pairing: id)
    try library.add(next, pairing: id)
    let report = try #require(library.current)
    #expect(library.machines[0].archive.nights.map(\.minutes) == [330, 438])
    #expect(report.nights.map(\.minutes) == [348, 420])
    #expect(report.nights.map(\.pairs) == [1, 1])
    let spans = report.nights.flatMap(\.intervals).map(\.duration)
    #expect(spans == [20880, 25200])
    #expect(report.nights[1].provisional == true)
    #expect(report.nights[0].ahi != 8.0)
    #expect(AirSenseSummary.nightly(report) == report)
}

@Test func noonRequiresContinuousTimedUseOnOneAirSense() throws {
    let raw = try acrossNoon()
    var gap = raw
    gap.nights[0].timeline?[1] = Moment(kind: .maskOff, time: raw.nights[0].intervals[0].end.addingTimeInterval(-600))
    #expect(AirSenseSummary.nightly(gap) == gap)
    var nap = raw
    nap.nights[1].timeline = raw.nights[1].timeline?.map { Moment(kind: $0.kind, time: $0.time.addingTimeInterval(7200)) }
    #expect(AirSenseSummary.nightly(nap) == nap)
    var unknown = raw
    unknown.nights[0].timeline = nil
    #expect(AirSenseSummary.nightly(unknown) == unknown)
    var open = raw
    open.nights[1].timeline?.removeLast()
    #expect(AirSenseSummary.nightly(open) == open)
    var sample = raw
    sample.isSample = true
    #expect(AirSenseSummary.nightly(sample) == sample)
    var other = raw
    other.source = "HMS-CPAP"
    #expect(AirSenseSummary.nightly(other) == other)
    var library = MachineLibrary()
    var left = raw, right = raw
    left.nights.removeLast()
    right.nights.removeFirst()
    try library.add(left, pairing: UUID())
    try library.add(right, pairing: UUID())
    #expect(library.current?.nights.map(\.minutes) == [330, 18])
}

@Test func notificationReadRetriesWithoutEnablingOrConsumingAnAutomaticSave() throws {
    let raw = try acrossNoon()
    let stop = try #require(raw.nights.last?.intervals.last?.end)
    var monitor = AirSenseMonitor()
    monitor.observe(true, continuous: false, now: stop.addingTimeInterval(-1200))
    monitor.observe(false, continuous: true, now: stop)
    #expect(monitor.pending == nil)
    monitor.requestSummary(for: SessionEnd(start: nil, stop: stop), now: raw.created)
    let attempt = monitor.beginRead(now: raw.created)
    let request = try #require(attempt)
    #expect(request.summaryOnly == true)
    var stale = raw
    stale.nights.removeLast()
    let acceptedStale = monitor.accept(stale, for: request)
    #expect(!acceptedStale)
    #expect(!monitor.automatic)
    var restarted = monitor
    restarted.observe(true, continuous: true, now: raw.created)
    let afterRestart = restarted.accept(raw, for: request)
    #expect(!afterRestart)
    var cancelled = monitor
    cancelled.setAutomatic(false)
    let afterCancel = cancelled.accept(raw, for: request)
    #expect(!afterCancel)
    let retry = monitor.beginRead(now: request.next)
    let second = try #require(retry)
    let accepted = monitor.accept(raw, for: second)
    #expect(accepted)
    #expect(!monitor.automatic && monitor.lastEnd == nil && monitor.lastSync == nil && monitor.pending == nil)
}

private func myAirDays(_ raw: Archive, source: String = MyAirAccount.source) -> Archive {
    let nights = raw.nights.map {
        Night(day: $0.day, minutes: $0.minutes, score: 87, ahi: $0.ahi, pairs: $0.pairs)
    }
    return Archive(source: source, created: raw.created, zone: raw.zone, nights: nights)
}

@Test func combinedMyAirHistoryDoesNotRepeatTheMinutesMovedAcrossNoon() throws {
    let raw = try acrossNoon(stopOffset: -60)
    for source in [MyAirAccount.source, MyAirImport.source, MyAirPDF.source] {
        for zipFirst in [false, true] {
            var library = MachineLibrary()
            let imported = myAirDays(raw, source: source)
            if zipFirst { try library.add(imported) }
            try library.add(raw, pairing: UUID())
            try library.add(imported)
            library = try MachineLibrary.decode(JSONEncoder().encode(library))
            let joined = try #require(library.current)
            #expect(joined.nights.map(\.minutes) == [348])
            #expect(joined.nights.first?.intervals.count == 1)
            #expect(ScoreSnapshot(archive: joined)?.minutes == 348)
            #expect(library.report(joinNoon: false)?.nights.map(\.minutes) == [330, 18])
            library.selected = try #require(library.machines.first { $0.archive.source == source }?.id)
            #expect(library.current == imported)
        }
    }
}

@Test func myAirNoonReconciliationPreservesSubsequentUseAndTravel() throws {
    let initial = try acrossNoon(stopOffset: -60)
    let later = try acrossNoon(later: 420, stopOffset: -60)
    let id = UUID()
    var library = MachineLibrary()
    try library.add(initial, pairing: id)
    try library.add(myAirDays(later))
    #expect(library.current?.nights.map(\.minutes) == [348, 420])
    #expect(library.current?.nights.last?.score == nil)
    try library.add(later, pairing: id)
    #expect(library.current?.nights.map(\.minutes) == [348, 420])
    #expect(library.current?.nights.last?.intervals.count == 1)
    var travel = MachineLibrary()
    try travel.add(initial, pairing: id)
    try travel.add(myAirDays(initial))
    try travel.add(myAirDays(initial, source: "Transcend Micro"))
    #expect(travel.current?.nights.map(\.minutes) == [348, 18])
}

@Test func noNoonReconciliationWithUnconfirmedOrUnrelatedRecords() throws {
    let raw = try acrossNoon()
    var unsure = myAirDays(raw)
    unsure.nights[0] = Night(day: unsure.nights[0].day, minutes: 320)
    var library = MachineLibrary()
    try library.add(raw, pairing: UUID())
    try library.add(unsure)
    #expect(library.current?.nights.map(\.minutes) == [348, 18])
    var separate = MachineLibrary()
    try separate.add(acrossNoon(restartOffset: 60), pairing: UUID())
    try separate.add(myAirDays(raw))
    #expect(separate.current?.nights.map(\.minutes) == [330, 18])
}
