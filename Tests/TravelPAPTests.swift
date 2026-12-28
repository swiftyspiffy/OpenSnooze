import Foundation
import Testing
@testable import TherapyCore

private typealias Link = TravelPAPTransfer
private typealias Failure = TravelPAP.Problem

// Synthetic bytes only. The fixed demo below is independent of the Swift CRC.
private func le(_ n: Int) -> [UInt8] { [UInt8(truncatingIfNeeded: n), UInt8(truncatingIfNeeded: n >> 8)] }
private func number(_ n: UInt32) -> [UInt8] { le(Int(n)) + le(Int(n >> 16)) }

private func packet(_ item: UInt8, _ payload: [UInt8] = [], family: UInt8 = 0x88) -> Data {
    var bytes: [UInt8] = [0xa5, 0x5a, family]
    bytes += le(payload.count) + [item] + payload
    return Data(bytes + le(Int(Link.checksum(bytes))))
}

private let end = packet(0x50)
private let status = [UInt8](repeating: 0, count: 32)
private let identity: [UInt8] = {
    var b = [UInt8](repeating: 0, count: 144)
    b.replaceSubrange(8..<18, with: "M1A1234567".utf8)
    b[140] = 3
    return b
}()

private func ready(saved: UInt32 = 0) throws -> Link {
    var link = Link(saved: saved)
    #expect(link.query == .identity)
    let flags = packet(0x42, identity, family: 0x81)
    for byte in flags.dropLast() { let q = try link.receive(Data([byte])); #expect(q == nil) }
    let q1 = try link.receive(flags.suffix(1))
    #expect(q1 == .state)
    let q2 = try link.receive(packet(0x46, [0], family: 0x81))
    #expect(q2 == .status)
    let q3 = try link.receive(packet(0x44, status, family: 0x81))
    #expect(q3 == .maximum)
    return link
}

private func reading(max: UInt32 = 42, saved: UInt32 = 0) throws -> Link {
    var link = try ready(saved: saved)
    _ = try link.receive(packet(0x49, number(max), family: 0x81))
    return link
}

private func row(_ id: UInt32 = 42, day: UInt8 = 13, minutes: Int = 360, ahi: Int = 30,
                 leak: Int = 70, edit: (inout [UInt8]) -> Void = { _ in }) -> Data {
    var bytes = [UInt8](repeating: 0, count: 64)
    bytes[0] = 64
    bytes.replaceSubrange(6..<12, with: [20,25] + le(6) + le(minutes))
    bytes.replaceSubrange(20..<26, with: number(id) + le(ahi))
    bytes.replaceSubrange(28..<32, with: number(.max))
    bytes.replaceSubrange(44..<48, with: le(leak) + le(4))
    bytes.replaceSubrange(56..<60, with: le(12) + le(125))
    edit(&bytes)
    return packet(0x49, le(2025) + [2, day, 0, 0, 0, 0] + bytes)
}

private func detail(_ item: UInt8, _ bytes: [UInt8], _ total: Int = 1, _ index: Int = 1,
                    stamp: Int = 12877, analysis: Int = 7) -> Data {
    let header = le(stamp) + le(analysis) + le(total) + le(index)
    return packet(item, header + bytes)
}

private func report(_ stream: Data, max: UInt32 = 42, time: TimeInterval = 0) throws -> Archive {
    var link = try reading(max: max)
    _ = try link.receive(stream)
    return try link.report(zone: .gmt, now: Date(timeIntervalSince1970: 1_750_000_000 + time))
}

@Test func travelPAPVectorsAndDiscovery() throws {
    #expect(Link.checksum("123456789".utf8) == 0x31c3)
    #expect(Link.Query.maximum.packet == Data([0xa5,0x5a,1,0,0,0x49,0xec,0x5e]))
    #expect(Link.Query.history(0).packet == Data([0xa5,0x5a,8,4,0,0x49,0,0,0,0,0xfe,0x9a]))
    #expect(Link.Query.history(42).packet == Data([0xa5,0x5a,8,4,0,0x49,42,0,0,0,0x1b,0xc5]))
    for (q, item) in [(Link.Query.identity, 0x42), (.state, 0x46), (.status, 0x44)] {
        #expect(q.packet == packet(UInt8(item), family: 1))
    }
    #expect(Link.Query.heartbeat.packet == packet(0, family: 6))
    #expect(Link.candidate("M1A demo", manufacturer: nil) != nil)
    #expect(Link.candidate("Hi", manufacturer: Data([255,0] + Array("BMC-demo".utf8) + [0])) == "BMC-demo")
    #expect(Link.candidate("Unknown", manufacturer: nil) == nil)
    #expect(Link.candidate("AirMini", manufacturer: nil) == nil)
}

@Test func travelPAPReferenceDemoAtEveryBoundary() throws {
    let hex = "a55a810400492a0000009361a55a88480049e907020d0000000040004d32000014190600680100000000000000002a0000001e000000000000000000000000000000000000004600040000000000000000000c007d00000000003f02a55a8809004b4d320000020001000271b8a55a880a004b4d320000020002000f0c7ab4a55a88000050bbf3"
    let chars = Array(hex)
    let data = Data(stride(from: 0, to: chars.count, by: 2).map { UInt8(String(chars[$0...$0+1]), radix: 16)! })
    var base = try ready()
    let q = try base.receive(data.prefix(12))
    #expect(q == .history(0))
    for split in 13..<data.count {
        var link = base
        _ = try link.receive(data[12..<split])
        #expect(!link.complete)
        #expect(throws: Failure.incomplete) { try link.report(zone: .gmt) }
        _ = try link.receive(data[split...])
        let n = try #require(link.report(zone: .gmt).nights.first)
        #expect(n.day.iso == "2025-02-13" && n.minutes == 360 && n.travelPAP?.record == 42)
        #expect(n.travelPAP?.apneaRows == 1 && n.travelPAP?.centralRows == nil)
        #expect(n.score == 95 && n.scoreSource == .lightTrip && n.eventPoints == nil)
        #expect(n.ahi == 3 && n.apnea == 1.2 && n.hypopnea == 1.8)
        #expect(n.leak == nil && n.pairs == nil && n.timeline == nil && n.traces == nil)
        #expect(Trend.lunaMeanLeak.value(n) == 7 && Trend.lunaPressure.value(n) == 12.5)
        #expect(Trend.reading("Central apnea index", "/h").value(n) == 0.4)
        #expect(Trend.reading("Leak P95", "L/min").value(n) == 12.5)
        #expect(Trend.reading("Mean pressure", "cmH₂O").value(n) == 10)
        #expect(Trend.lunaHighLeak.value(n) == 6)
    }
}

@Test func travelPAPSixGroupsAndSensors() throws {
    var stream = row { b in
        b[12] = 64
        b[15] = 96
        b[26] = 45
    }
    stream += detail(0x4a, [0,50,20], 2, 1) + detail(0x4a, [200,20,200], 2, 2)
    stream += detail(0x4b, [2,15,12,2,18,10]) + detail(0x4c, [2,19,11])
    stream += detail(0x4d, [1,0,3,15]) + detail(0x4e, [1,0,99,7]) + detail(0x4f, [2,15,12])
    let archive = try report(stream + end)
    let n = try #require(archive.nights.first)
    let row = try #require(n.travelPAP)
    #expect(row.pressureRows == 3 && row.runMinutes == 400 && n.minutes == 360)
    #expect(row.apneaRows == 2 && row.centralRows == 1 && row.hypopneaRows == 1)
    #expect(row.leakRows == 1 && row.snoreRows == 1 && row.highLeakMinutes == 6)
    #expect(row.oxygenMinutes == 45 && row.oxygen == 96 && row.pulse == 64)
    #expect(Trend.reading("High leak percentage", "%").value(n) == 1.5)
    #expect(n.markedEvents.isEmpty && n.airflow == nil && n.intervals.isEmpty)
    #expect(try Transfer.read(Transfer.backup(archive)) == archive)
    let available = Trend.available(in: archive.nights)
    #expect(available.contains(.lunaMeanLeak) && available.contains(.lunaPressure))
    #expect(!available.contains(.summary(.leak)))
    #expect(ReportColumn.meanPressure.value(n) == 10 && ReportColumn.pressure95.value(n) == 12.5)
    #expect(ReportColumn.meanLeak.value(n) == 7 && ReportColumn.leak95.value(n) == 12.5)
    #expect(ReportColumn.meanLeak.available(in: archive) && !ReportColumn.leak.available(in: archive))
    #expect(!ReportColumn.meanLeak.available(in: .example()))
}

@Test func travelPAPUnavailableIsDistinctFromMeasuredZero() throws {
    let archive = try report(row(ahi: 0, leak: 0) {
        $0[6] = 255; $0[7] = 0; $0[8] = 0; $0[12] = 71; $0[15] = 96; $0[56] = 0
    } + end)
    let n = try #require(archive.nights.first)
    #expect(n.ahi == 0 && n.hypopnea == 0 && n.travelPAP?.leak10 == 0 && n.travelPAP?.highLeakMinutes == 0)
    #expect(n.travelPAP?.oxygen == nil && n.travelPAP?.pulse == nil && n.travelPAP?.runMinutes == nil)
    #expect(n.travelPAP?.pressure2 == nil && n.travelPAP?.p95Pressure2 == nil)
    let empty = try report(row(minutes: 0) + end)
    #expect(empty.nights[0].score == 0 && empty.nights[0].metrics == nil && empty.nights[0].ahi == nil)
    let missing = try report(row(ahi: 65535, leak: 65535) { $0[15] = 101; $0[12] = 255; $0[26] = 20 } + end)
    #expect(missing.nights[0].ahi == nil && missing.nights[0].score == nil)
    #expect(missing.nights[0].travelPAP?.pulse == nil && missing.nights[0].travelPAP?.oxygen == nil)
    #expect(TravelPAP.Report(missing, ending: n.day, days: 7)?.score == nil)
}

@Test func travelPAPChecksStateBeforeHistoryAndStopsOnLiveData() throws {
    for offset in [5, 8] {
        var link = Link()
        _ = try link.receive(packet(0x42, identity, family: 0x81))
        _ = try link.receive(packet(0x46, [0], family: 0x81))
        var busy = status
        busy[offset] = 1
        #expect(throws: Failure.busy) { try link.receive(packet(0x44, busy, family: 0x81)) }
    }
    var unknown = identity
    unknown[140] = 5
    for body in [unknown, Array(identity.prefix(143)), [UInt8](repeating: 0, count: 144)] {
        var link = Link()
        #expect(throws: Failure.incompatible) { try link.receive(packet(0x42, body, family: 0x81)) }
    }
    var active = Link()
    _ = try active.receive(packet(0x42, identity, family: 0x81))
    #expect(throws: Failure.busy) { try active.receive(packet(0x46, [1], family: 0x81)) }
    var early = Link()
    #expect(throws: Failure.order) { try early.receive(row()) }
    var bytes = [UInt8](repeating: 0, count: 62)
    bytes[50] = 23; bytes[51] = 1; bytes[52] = 75
    let live = try Link.Live(bytes)
    #expect(live.ramp == .display(1,23) && live.pressure == 7.5)
    bytes[51] = 128; bytes[60] = 86
    var link = try reading()
    _ = try link.receive(row())
    #expect(throws: Failure.busy) { try link.receive(packet(0x41, bytes, family: 0xbf)) }
    #expect(link.live?.pressure == 8.6 && link.live?.ramp == .auto)
    #expect(throws: Failure.incomplete) { try link.report(zone: .gmt) }
    bytes[60] = 255
    #expect(try Link.Live(bytes).pressure == nil)
    #expect(throws: Failure.invalid) { try Link.Live([0,1]) }
}

@Test func travelPAPCursorsAndCompletion() throws {
    #expect(try reading(saved: 42).query == .history(41))
    #expect(try reading(saved: 43).query == .history(0))
    #expect(try reading(saved: 1).query == .history(0))
    #expect(try reading(saved: 40).query == .history(39))
    #expect(throws: Failure.empty) { try reading(max: 0) }
    var link = try reading(max: .max, saved: .max)
    #expect(link.query == .history(UInt32.max - 1))
    _ = try link.receive(row(.max) + end)
    #expect(try link.report(zone: .gmt).nights.first?.travelPAP?.record == UInt32.max)
    var resumed = try reading(saved: 40)
    #expect(throws: Failure.order) { try resumed.receive(row(42)) }
    var partial = try reading()
    _ = try partial.receive(row(41) + end)
    #expect(!partial.complete)
    #expect(throws: Failure.incomplete) { try partial.report(zone: .gmt) }
    _ = try partial.receive(row(42, day: 14) + end)
    #expect(try partial.report(zone: .gmt).nights.count == 2)
    let batch = try report(row(41, minutes: 100) + row(42) + end)
    #expect(batch.nights.map(\.minutes) == [360])
}

@Test func travelPAPRejectsCorruptionGapsAndMisassociatedDetails() throws {
    let initial = detail(0x4b, [1], 2, 1)
    let last = detail(0x4b, [2,3], 2, 2)
    let group = detail(0x4b, [1,2,3])
    var corrupt = row()
    corrupt[24] ^= 1
    var invalid = [Data([0xa5,0x5a,0x88,0xf9,1,0x49]), Data(repeating: 0, count: 8),
                   corrupt, end, row() + end + end, row() + row(), row(43), row(0),
                   row(40) + end + row(42), row(41) + row(40), row(day: 29), row(day: 0),
                   row(minutes: 1501), packet(0x49, Array(repeating: 0, count: 71)), group]
    for bad in [initial, last, group + group, initial + initial, initial + group, detail(0x4b, [1]),
                detail(0x4e, [1,2,3]), detail(0x4a, [1,2], 0, 1), detail(0x4f, [1,2,3], stamp: 12876),
                initial + detail(0x4b, [2,3], 2, 2, analysis: 8), packet(0x4b, [0]), packet(0x51)] {
        invalid.append(row() + bad + end)
    }
    let base = try reading()
    for bytes in invalid {
        var link = base
        #expect(throws: Failure.self) { try link.receive(bytes) }
        #expect(throws: Failure.incomplete) { try link.report(zone: .gmt) }
    }
    for cutoff in [1,5,7,45,79,80,87] {
        var link = base
        _ = try link.receive((row() + end).prefix(cutoff))
        #expect(throws: Failure.incomplete) { try link.report(zone: .gmt) }
    }
}

@Test func travelPAPMatchesLightTripScoringGrid() throws {
    var cases = 0
    for minutes in [1,29,30,59,60,61,89,90,239,240,241,359,360,389,390,391,480] {
        for leak in [0,99,100,101,149,150,199,200,249,250,810] {
            for ahi in [0,49,50,51,99,100,149,150,199,200,249,250,300] {
                let score = try #require(TravelPAP.Score(days: 1, minutes: minutes, weightedLeak10: minutes * leak,
                                                       weightedAHI10: minutes * ahi))
                let seal = leak < 100 ? 20 : leak < 150 ? 15 : leak < 200 ? 10 : leak < 250 ? 5 : 0
                #expect(score.usage == (60...390).filter { $0 % 30 == 0 && minutes >= $0 }.count * 5)
                #expect(score.leak == seal && score.events == max(0, 20 - ahi / 50 * 4))
                cases += 1
            }
        }
    }
    #expect(cases == 2431)
    #expect(TravelPAP.Score(days: 5, minutes: 1800, weightedLeak10: 0, weightedAHI10: 540000)?.total == 75)
}

@Test func travelPAPAggregateUsesCalendarDaysAndDifferentWeights() throws {
    let a = row(41, day: 11, minutes: 480, ahi: 20, leak: 50) {
        $0[12] = 61; $0[15] = 97; $0[26] = 10
    }
    let b = row(42, day: 13, minutes: 120, ahi: 220, leak: 300) {
        $0[6] = 24; $0[7] = 30; $0[12] = 70; $0[15] = 94; $0[26] = 20
    }
    let archive = try report(a + end + b + end)
    let day = archive.nights[1].day
    let stats = try #require(TravelPAP.Report(archive, ending: day, days: 3))
    #expect(stats.used == 2 && stats.fourHours == 1 && stats.minutes == 600 && stats.averageUse == 300)
    #expect(stats.usagePercent == 200.0 / 3 && stats.fourHourPercent == 100.0 / 3)
    #expect(stats.score?.total == 56 && stats.score?.usage == 25 && stats.score?.leak == 15 && stats.score?.events == 16)
    #expect(stats.leak == 10 && stats.leak95 == 12.5 && stats.ahi == 6 && stats.ai == 1.2 && stats.hi == 4.8 && stats.cai == 0.4)
    #expect(stats.pressure == 10 && stats.pressure95 == 13 && stats.highLeakMinutes == 12 && stats.highLeakPercent == 2)
    #expect(stats.pulse == 67 && stats.oxygen == 95)
    #expect(TravelPAP.Report(archive, ending: day, days: 1)?.score?.total == archive.nights[1].score)
    #expect(TravelPAP.Report(archive, ending: day.advanced(-1), days: 1) == nil)
}

@Test func travelPAPReviewCorrectionsBackupsAndIsolation() throws {
    let initial = try report(row() + detail(0x4b, [1,2,3]) + end)
    let updated = try report(row(ahi: 18) + end, time: 1)
    let shorter = try report(row(minutes: 240) + end, time: 2)
    var book = MachineLibrary()
    try book.add(initial)
    let preview = try book.preview(updated)
    #expect(preview.updated == 1 && preview.machine.modelType == TravelPAP.modelType)
    #expect(preview.machine.archive.nights[0].travelPAP?.apneaRows == 1)
    #expect(book.machines[0].archive == initial)
    book = preview.book
    #expect(try book.preview(updated).unchanged == 1)
    let change = try book.preview(shorter)
    #expect(change.replacing?.minutes == 360 && change.machine.archive.nights[0].minutes == 240)
    #expect(try change.book.preview(initial).unchanged == 1)
    #expect(try MachineLibrary.decode(JSONEncoder().encode(change.book)) == change.book)
    #if canImport(CryptoKit)
    #expect(try NearbyReport.merge(initial, shorter) == NearbyReport.merge(shorter, initial))
    #expect(try NearbyReport.merge(initial, shorter) == shorter)
    #endif
    let backup = try Transfer.backup(initial)
    #expect(!String(decoding: backup, as: UTF8.self).contains("M1A1234567"))
    #expect(try Transfer.read(backup) == initial && initial.lunaModel == nil)
    #expect(ScoreSnapshot(archive: initial)?.source == .lightTrip)
    let csv = Transfer.csv(initial)
    let restored = try Transfer.read(csv)
    #expect(restored.nights[0].scoreSource == .lightTrip && restored.nights[0].leak == nil)
    #expect(Trend.lunaMeanLeak.value(restored.nights[0]) == 7)
    #expect(Trend.reading("Leak P95", "L/min").value(restored.nights[0]) == 12.5)
    var bad = initial
    bad.nights[0].score = 100
    #expect(throws: Transfer.Problem.self) { try Transfer.read(Transfer.backup(bad)) }
    bad = initial
    bad.nights[0].travelPAP?.runMinutes = Int.max
    #expect(throws: Transfer.Problem.self) { try Transfer.validated(bad) }
    bad = Archive(source: "Other", created: .now, zone: "GMT", nights: [Night(day: initial.nights[0].day, minutes: 90, eventPoints: 20)])
    #expect(throws: Transfer.Problem.self) { try Transfer.validated(bad) }
}

@Test func travelPAPDetailFieldsAndActivityDuringRead() throws {
    #expect(try Link.Detail.decode(item: 0x4a, body: [20, 9]) == [.pressure(value: 20, weight: 9)])
    #expect(try Link.Detail.decode(item: 0x4b, body: [2, 15, 12]) == [.apnea(h: 2, m: 15, t: 12)])
    #expect(try Link.Detail.decode(item: 0x4c, body: [23, 1, 9]) == [.hypopnea(h: 23, m: 1, t: 9)])
    #expect(try Link.Detail.decode(item: 0x4d, body: [0, 1, 90, 2]) == [.snore(start: 256, value: 90, t: 2)])
    #expect(try Link.Detail.decode(item: 0x4e, body: [5, 2, 89, 3]) == [.leak(start: 517, value: 89, t: 3)])
    #expect(try Link.Detail.decode(item: 0x4f, body: [0, 9, 8]) == [.central(h: 0, m: 9, t: 8)])
    var link = try reading()
    _ = try link.receive(row() + packet(0, family: 0x86))
    #expect(link.historyFrames == 1)
    #expect(throws: Failure.busy) { try link.receive(packet(0x46, [1], family: 0x81) + end) }
    #expect(throws: Failure.incomplete) { try link.report(zone: .gmt) }
    var setup = Link()
    #expect(throws: Failure.order) {
        try setup.receive(packet(0x42, identity, family: 0x81) + packet(0x46, [0], family: 0x81))
    }
}

@Test func travelPAPCheckpointsAreLocalAndCommittedOnlyAfterSaving() throws {
    let device = UUID(), profile = UUID(), replacement = UUID()
    let cursor = Link.Checkpoint(device: device, maximum: 42)
    let saved = try cursor.saving(to: profile, replacing: nil, in: [:]) {}
    var positions = saved
    let update = Link.Checkpoint(device: device, maximum: 43)
    #expect(throws: Failure.incomplete) {
        positions = try update.saving(to: profile, replacing: profile, in: positions) { throw Failure.incomplete }
    }
    #expect(positions == saved)
    let other = Link.Checkpoint(device: UUID(), maximum: 42)
    #expect(throws: Failure.invalid) {
        try other.saving(to: profile, replacing: nil, in: positions) { Issue.record("Wrong device committed") }
    }
    positions = try update.saving(to: replacement, replacing: profile, in: positions) {}
    #expect(positions.count == 1 && positions[profile.uuidString] == nil)
    let checkpoint = try JSONDecoder().decode(Link.Checkpoint.self, from: #require(positions[replacement.uuidString]))
    #expect(checkpoint.device == device && checkpoint.maximum == 43)
}

@Test func travelPAPLongerDayAndCombinedHistoryKeepTheOriginalDate() throws {
    let first = try report(row(minutes: 155) + end)
    var link = try reading(saved: 42)
    _ = try link.receive(row(minutes: 390) + end)
    let later = try link.report(zone: .gmt)
    let otherZone = try link.report(zone: TimeZone(secondsFromGMT: 14 * 3600)!)
    #expect(later.nights == otherZone.nights)
    var book = MachineLibrary()
    try book.add(first)
    let plan = try book.preview(later)
    #expect(plan.updated == 1 && plan.added == 0 && plan.replacing == nil)
    #expect(plan.machine.archive.nights.map(\.minutes) == [390])
    #expect(LunaReminder(plan.machine) == nil)
    book = plan.book
    let qr = Archive(source: LunaModel.g3x.source, created: .now, zone: "GMT",
                     nights: [Night(day: later.nights[0].day, minutes: 250)])
    try book.add(qr)
    #expect(book.machines.count == 2)
    let combined = try #require(book.report(joinNoon: true))
    #expect(combined.nights.count == 1 && combined.nights[0].minutes == 390)
    #expect(try Transfer.read(Transfer.backup(combined)) == combined)
    #expect(TravelPAP.Report(combined, ending: later.nights[0].day, days: 7) == nil)
    #expect(TravelPAP.Report(qr, ending: later.nights[0].day, days: 7) == nil)
}

@Test func travelPAPMissingGroupsAndExactScoreBoundaries() throws {
    var link = try ready()
    #expect(throws: Failure.order) { try link.receive(packet(0x49, [1, 0, 0], family: 0x81)) }
    let first = row(41, day: 12, minutes: 240, ahi: 49, leak: 99)
    let second = row(42, day: 13, minutes: 240, ahi: 51, leak: 101)
    let a = try report(first + end + second + end)
    let stats = try #require(TravelPAP.Report(a, ending: a.nights[1].day, days: 2))
    #expect(stats.fourHours == 2 && stats.score?.leak == 15 && stats.score?.events == 16)
    #expect(stats.score?.total == 66 && stats.used == 2)
    #expect(stats.pulse == nil && stats.oxygen == nil)
    #expect(a.nights.allSatisfy { $0.travelPAP?.apneaRows == nil })
    let b = try report(row() + detail(0x4b, []) + end)
    #expect(b.nights[0].travelPAP?.apneaRows == 0)
    let c = try report(row() + detail(0x4b, [2], 2, 1) + detail(0x4b, [15,12], 2, 2) + end)
    #expect(c.nights[0].travelPAP?.apneaRows == 1)
}
