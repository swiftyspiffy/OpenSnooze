import Foundation
import Testing
@testable import TherapyCore

// Generated records only. No patient codes, photos, or manufacturer assets.
private enum QRFixture {
    static func le(_ value: Int) -> [UInt8] { [UInt8(truncatingIfNeeded: value), UInt8(truncatingIfNeeded: value >> 8)] }
    static func date(_ d: Int, month: Int = 2) -> Int { (24 << 9) | (month << 5) | d }
    static func block(_ type: UInt8, _ size: UInt8, _ rows: [[UInt8]], start: Int = 0) -> [UInt8] {
        [0, type, size, UInt8(rows.count)] + le(start) + [0, 0] + rows.flatMap { $0 }
    }
    static func page(_ blocks: [UInt8], version: UInt8 = 4, parts: UInt8 = 1, id: UInt8 = 19) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: 40)
        bytes[0] = version
        bytes[1] = parts
        bytes.replaceSubrange(4..<20, with: "DEMO-LUNA-HEADER".utf8)
        bytes[20] = id
        bytes.replaceSubrange(36..<38, with: le(42 + blocks.count))
        bytes.replaceSubrange(38..<40, with: le(date(1, month: 3)))
        return bytes + blocks + [0, 0]
    }
    static func row(_ day: Int, minutes: Int = 438, extended: Bool = false) -> [UInt8] {
        var b = le(date(day)) + le(minutes)
        b += [17, 25]
        if extended { b += [20, 26] }
        b += [123, 22, 7, 2, 15, 5]
        b += [4, 0, 21, 0, 9, 0, 98, 66, 145, 0]
        b += extended ? [244, 1, 12, 1, 60, 0] : [1, 0]
        return b
    }
    static func code(_ days: [Int], parts: UInt8 = 1, id: UInt8 = 19) -> String {
        Data(page(block(28, 24, days.map { row($0) }), parts: parts, id: id)).base64EncodedString()
    }
}

private typealias F = QRFixture

@Test func lunaDailyStatsKeepMeanLeakSeparateAndDropIdentifiers() throws {
    var scan = LunaQR()
    try scan.add(F.code([29, 28]))
    let report = try scan.archive(zone: .gmt)
    #expect(report.nights.map(\.day.iso) == ["2024-02-28", "2024-02-29"])
    let n = try #require(report.nights.last)
    #expect(n.minutes == 438)
    #expect(n.ahi == 4.4 && n.apnea == 1.4 && n.hypopnea == 3)
    #expect(n.score == nil && n.leak == nil && n.traces == nil && n.timeline == nil)
    let values = Dictionary(uniqueKeysWithValues: (n.metrics ?? []).map { ($0.name, $0.value) })
    #expect(values["Average leak"] == 14.5)
    #expect(values["Pressure P95"] == 12.5 && values["Mean pressure"] == 8.5)
    #expect(values["Central apnea index"] == 0.4 && values["Central hypopnea index"] == 1)
    #expect(values["Mean oxygen"] == 98 && values["Mean pulse"] == 66)
    #expect(values["Periodic breathing"] == 9)
    #expect(Trend.available(in: report.nights).contains(.reading("Average leak", "L/min")))
    #expect(NightDetails(n).sections.contains { $0.group == .leak })
    #expect(NightDetails.Group("Central hypopnea index") == .events)
    #expect(NightDetails.Group("Pressure P95") == .pressure)
    #expect(n.lunaLeak?.value(n) == 14.5 && Trend.lunaPressure.value(n) == 12.5)
    let backup = try Transfer.backup(report)
    #expect(!String(decoding: backup, as: UTF8.self).contains("DEMO-LUNA"))
    #expect(try Transfer.read(backup) == report)
}

@Test func lunaExtendedURLSafePageSkipsConfigurationAndReadsRespiratoryData() throws {
    let settings = F.block(18, 54, [[UInt8](repeating: 255, count: 54)])
    let bytes = F.page(settings + F.block(29, 30, [F.row(2, extended: true)]))
    let url = "https://example.invalid/?msg=rh" + Data(bytes).base64EncodedString()
        .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    var scan = LunaQR()
    try scan.add(url)
    let report = try scan.archive(model: .bpap)
    let n = try #require(report.nights.first)
    #expect(report.device == "React Health Luna G3 BPAP")
    #expect(report.source == "Luna G3 BPAP · QR+")
    #expect(try Transfer.read(Transfer.backup(report)) == report)
    let values = Dictionary(uniqueKeysWithValues: (n.metrics ?? []).map { ($0.name, $0.value) })
    #expect(n.ahi == 4.4 && n.hypopnea == 3 && n.apnea == 1.4)
    #expect(values["Average leak"] == 14.5)
    #expect(values["Mean IPAP"] == 10 && values["IPAP P95"] == 13)
    #expect(values["Mean EPAP"] == 8.5 && values["EPAP P95"] == 12.5)
    #expect(values["Mean pressure"] == nil && Trend.lunaPressure.value(n) == nil)
    let pressures = try #require(NightDetails(n).sections.first { $0.group == .pressure })
    #expect(pressures.items.count == 4)
    for reading in pressures.items {
        #expect(reading.unit == "cmH₂O")
        #expect(Trend.available(in: report.nights).contains(.reading(reading.name, reading.unit)))
    }
    #expect(Trend.lunaRespiratoryRate.value(n) == 12)
    #expect(values["Tidal volume average"] == 500)
    #expect(values["Respiratory rate average"] == 12)
    #expect(values["Minute ventilation average"] == 6)
}

@Test func lunaBPAPKeepsSinglePressureRowsAndOmitsMissingBilevelFields() throws {
    var row = F.row(4, extended: true)
    row.replaceSubrange(4...7, with: [16, 0, 255, 28])
    var scan = LunaQR()
    try scan.add(Data(F.page(F.block(29, 30, [row]), parts: 2)).base64EncodedString())
    try scan.add(F.code([3], parts: 2))
    let nights = try scan.archive(model: .bpap).nights
    #expect(nights.count == 2)
    #expect(Trend.lunaPressure.value(nights[0]) == 12.5)
    #expect(Trend.reading("IPAP P95", "cmH₂O").value(nights[0]) == nil)
    let values = Dictionary(uniqueKeysWithValues: (nights[1].metrics ?? []).map { ($0.name, $0.value) })
    #expect(values["Mean EPAP"] == 8 && values["IPAP P95"] == 14)
    #expect(values["Mean IPAP"] == nil && values["EPAP P95"] == nil)
}

@Test func lunaBPAPRescansAndRemindersStayWithTheRightModel() throws {
    var book = MachineLibrary()
    var scan = LunaQR()
    try scan.add(F.code([1, 2]))
    let x = try scan.archive()
    #expect(x.source == "Luna G3X · QR+" && x.device == "React Health Luna G3X")
    try book.add(x)
    let home = try #require(book.machines.first)
    let report = try scan.archive(model: .bpap)
    #expect(book.backupMatches(report).isEmpty)
    #expect(throws: Transfer.Problem.invalid) { try book.preview(report, target: home.id) }
    try book.add(report)
    var again = LunaQR()
    try again.add(F.code([2, 3]))
    let plan = try book.preview(again.archive(model: .bpap))
    #expect(plan.unchanged == 1 && plan.added == 1 && plan.updated == 0)
    #expect(plan.machine.modelType == "luna_g3_bpap")
    #expect(plan.book.machines.count == 2 && plan.book.machines.first == home)
    let missing = MissingReports(plan.book)
    let area = MachineArea(home: home.id, travel: plan.machine.id, latitude: 0, longitude: 0, meters: 1000)
    func active(_ distance: Double?) -> LunaModel? {
        let check = MachineArea.Check(area, distance: distance, accuracy: 10)
        let id = missing.route(in: plan.book, area: area, check: check).report
        return LunaReminder(plan.book.machines.first { $0.id == id })?.model
    }
    #expect(active(nil) == .bpap)
    #expect(active(10) == .g3x)
    #expect(active(2000) == .bpap)
}

@Test func lunaCompactRecordsUseTheirBatchDayAndPackedOffset() throws {
    for version: UInt8 in [1, 2, 16] {
        var row = F.le((2 << 11) | 382) + [28, 19, 20, 8, 4]
        row += version == 16 ? [1, 139, 0, 20, 0] : [7]
        let settings = version == 16 ? F.block(2, 64, [[UInt8](repeating: 0, count: 64)]) : []
        let block = F.block(12, UInt8(row.count), [row], start: F.date(28))
        var scan = LunaQR()
        try scan.add(Data(F.page(settings + block, version: version)).base64EncodedString())
        let n = try #require(try scan.archive().nights.first)
        #expect(n.day.iso == "2024-03-01" && n.minutes == 382)
        #expect(n.ahi == 4 && n.apnea == 1.6 && n.hypopnea == nil)
        #expect(n.metrics?.last?.value == (version == 16 ? 13.9 : 14))
        #expect(n.metrics?.last?.name == (version == 16 ? "Average leak" : "High leak time"))
    }
}

@Test func lunaFortyDayPagePreservesDatesAndMatchesAShorterImport() throws {
    let january = (21...31).map { day in
        F.le(F.date(day, month: 1)) + F.row(1).dropFirst(2)
    }
    let rows = january + (1...29).map { F.row($0) }
    var scan = LunaQR()
    try scan.add(Data(F.page(F.block(28, 24, rows))).base64EncodedString())
    let report = try scan.archive()
    #expect(report.nights.count == 40)
    #expect(report.nights.first?.day.iso == "2024-01-21" && report.nights.last?.day.iso == "2024-02-29")
    var book = MachineLibrary()
    var previous = LunaQR()
    try previous.add(F.code([13, 14, 15, 16]))
    try book.add(previous.archive())
    let plan = try book.preview(report)
    #expect(plan.unchanged == 4 && plan.added == 36 && plan.updated == 0)
}

@Test func lunaMultipartScansAreAtomicAndRejectMixingAndReplays() throws {
    var scan = LunaQR()
    let a = F.code([4, 5], parts: 2)
    try scan.add(a)
    #expect(try !scan.add(a))
    #expect(throws: LunaQR.Problem.invalid) { try scan.archive() }
    #expect(throws: LunaQR.Problem.mixed) { try scan.add(F.code([1], parts: 2, id: 17)) }
    #expect(throws: LunaQR.Problem.mixed) { try scan.add(F.code([3, 4], parts: 2)) }
    #expect(throws: LunaQR.Problem.mixed) { try scan.add(F.code([2])) }
    #expect(scan.count == 1 && !scan.complete)
    try scan.add(F.code([2, 3], parts: 2))
    #expect(scan.complete)
    #expect(try scan.archive().nights.count == 4)
}

@Test func lunaRejectsMalformedAndUnsupportedPayloads() throws {
    let b = F.block(28, 24, [F.row(29)])
    let valid = F.page(b)
    var bad = [F.page(b, version: 5), F.page(b, parts: 0), F.page(F.block(28, 24, [F.row(30)])),
               F.page(F.block(29, 24, [F.row(20)])), F.page(F.block(28, 24, [F.row(9, minutes: 1600)]))]
    var unidentified = F.page(b, parts: 2)
    unidentified.replaceSubrange(4..<36, with: repeatElement(UInt8(0), count: 32))
    bad.append(unidentified)
    bad += valid.indices.map { Array(valid.prefix($0)) }
    var scan = LunaQR()
    for bytes in bad {
        #expect(throws: LunaQR.Problem.self) { try scan.add(Data(bytes).base64EncodedString()) }
    }
    for text in ["", "https://example.invalid", "not a medical QR", String(repeating: "A", count: 5000)] {
        #expect(throws: LunaQR.Problem.invalid) { try scan.add(text) }
    }
    #expect(scan.count == 0)
    try scan.add(Data(F.page(F.block(28, 24, [F.row(1, minutes: 0)]))).base64EncodedString())
    #expect(throws: LunaQR.Problem.empty) { try scan.archive() }
}

@Test func lunaRescansMergeByDateAndRemindersFollowUse() throws {
    var scan = LunaQR()
    try scan.add(F.code([1, 2]))
    var book = MachineLibrary()
    let report = try scan.archive()
    try book.add(report)
    var next = LunaQR()
    try next.add(F.code([2, 3]))
    let plan = try book.preview(next.archive())
    #expect(plan.unchanged == 1 && plan.added == 1 && plan.updated == 0)
    #expect(plan.machine.modelType == "luna_g3x")
    let alert = try #require(LunaReminder(plan.machine))
    #expect(!alert.due(on: alert.latest.advanced(6)) && alert.due(on: alert.latest.advanced(7)))
    var other = plan.machine
    other.archive.isSample = true
    #expect(LunaReminder(other) == nil)
    other.archive.isSample = false
    other.archive.source = AirSenseSummary.source
    #expect(LunaReminder(other) == nil && LunaReminder(nil) == nil)
    #expect(AlertDestination.resolve(identifier: LunaReminder.key, data: nil, opened: false) == nil)
    #expect(AlertDestination.resolve(identifier: LunaReminder.key, data: nil, opened: true) == .luna)
}
