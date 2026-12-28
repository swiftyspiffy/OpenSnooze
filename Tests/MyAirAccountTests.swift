import Foundation
import Testing
import zlib
@testable import TherapyCore

private let sleepTable = "SLEEP_RECORD.csv"
private let header = "SESSION_DATE,USAGE_HOURS,AHI,SLEEP_SCORE,USAGE_SCORE,LEAK_SCORE,AHI_SCORE,MASK_SCORE,MASK_SESSION_COUNT,LEAK_50_PERCENTILE,LEAK_70_PERCENTILE,LEAK_95_PERCENTILE,FG_SERIAL_NO,RECORD_ARCHIVE_IND,RECORD_DELETE_IND"
private let used = "2025-03-01,5.5166666667,0,85,55,20,5,5,1,0,1.2,6.7,PRIVATE_SERIAL,Y,N"
private let simple = "SESSION_DATE,USAGE_HOURS,AHI,SLEEP_SCORE\n2025-03-01,5.5,2.5,80\n"

// Create small synthetic ZIPs without writing any files.
private func zipData(_ entries: [(String, String)], deflated: Data? = nil) -> Data {
    storedZip(entries.map { ($0.0, Data($0.1.utf8)) }, deflated: deflated)
}

func storedZip(_ entries: [(String, Data)], deflated: Data? = nil) -> Data {
    func u16(_ value: Int) -> [UInt8] { [UInt8(truncatingIfNeeded: value), UInt8(truncatingIfNeeded: value >> 8)] }
    func u32(_ value: Int) -> [UInt8] { u16(value) + u16(value >> 16) }
    var data = Data(), directory = Data()
    for (name, bytes) in entries {
        let packed = deflated ?? bytes
        let checksum = bytes.withUnsafeBytes { crc32(0, $0.bindMemory(to: Bytef.self).baseAddress, uInt($0.count)) }
        let local = data.count
        var common = u16(20) + u16(0) + u16(deflated == nil ? 0 : 8) + u32(0)
        common += u32(Int(checksum)) + u32(packed.count) + u32(bytes.count)
        common += u16(name.utf8.count) + u16(0)
        data.append(contentsOf: u32(0x04034b50) + common + name.utf8)
        data.append(packed)
        directory.append(contentsOf: u32(0x02014b50) + u16(20) + common)
        directory.append(contentsOf: u16(0) + u16(0) + u16(0) + u32(0) + u32(local))
        directory.append(contentsOf: name.utf8)
    }
    let start = data.count
    data.append(directory)
    data.append(contentsOf: u32(0x06054b50) + u32(0) + u16(entries.count) + u16(entries.count))
    data.append(contentsOf: u32(directory.count) + u32(start) + u16(0))
    return data
}

@Test func myAirAccountKeepsTherapyDataOnly() throws {
    let csv = "\u{feff}\(header)\r\n\(used)\n" +
        "2025-03-02,0,,20,0,20,0,0,0,,,,PRIVATE_SERIAL,N,N\n" +
        "2025-03-03,8,2.4,96,70,20,5,1,3,2,4,10,PRIVATE_SERIAL,N,Y\n" +
        "2025-03-04,7.1,,,,,,,,,,,,N,N\n"
    let file = zipData([
        ("PATIENT.csv", "PRIVATE_PERSONAL_DATA"),
        ("HEALTH_METRIC_ENTRY.csv", "PRIVATE_SAMPLES"),
        (sleepTable, csv),
        ("ACHIEVEMENT.csv", "EARNED_DATE,NAME,DESCRIPTION\n2025-03-01,achievement_7-day_therapy_goal,\"PRIVATE, \"\"example\"\"\ntext\""),
        ("STREAK.csv", "LAST_SESSION_DATE,STREAK_SESSIONS,MAX_STREAK_SESSIONS\n2025-03-04,1,6")
    ])
    let report = try Transfer.read(file, zone: .gmt)
    #expect(report.source == MyAirAccount.source)
    #expect(report.nights.map { $0.day.iso } == ["2025-03-01", "2025-03-04"])
    let first = try #require(report.nights.first)
    #expect(first.minutes == 331 && first.ahi == 0 && first.pairs == 1)
    #expect(first.score == 85 && first.scoreSource == .myAir)
    #expect(first.usagePoints == 55 && first.sealPoints == 20 && first.eventPoints == 5 && first.maskPoints == 5)
    #expect(first.leak == 6.7 && first.metrics?.map(\.value) == [0, 1.2, 6.7])
    #expect(report.nights.last?.minutes == 426)
    #expect(report.nights.last?.ahi == nil && report.nights.last?.score == nil)
    #expect(report.best == 6 && report.streak == 1)
    #expect(report.awards.first?.milestone == .nights(7))
    #expect(HomeEvent(archive: report, fields: [.usage]) == nil)
    let backup = try Transfer.backup(report)
    #expect(!String(decoding: backup, as: UTF8.self).contains("PRIVATE"))
    #expect(try Transfer.read(backup) == report)
    var book = MachineLibrary()
    try book.add(report)
    try book.add(report)
    #expect(book.machines.count == 1 && book.current == report)
}

@Test func myAirAccountCompressedAndStoredEntriesMatch() throws {
    // Raw DEFLATE of the synthetic 'simple' string.
    let packed = try #require(Data(base64Encoded: "C3YNDvb094t3cQxx1QkNdnR3jffwDw0K1nH08NQJ9nF1DYgPdvYPcuUyMjAy1TUw1jUw1DHVM9UxAmILAy4A"))
    let source = [(sleepTable, simple)]
    let expected = try Transfer.read(zipData(source))
    #expect(try Transfer.read(zipData(source, deflated: packed)) == expected)
    #expect(throws: MyAirAccount.Problem.self) { try Transfer.read(zipData(source, deflated: packed.dropLast())) }
    #expect(throws: MyAirAccount.Problem.self) { try Transfer.read(zipData([(sleepTable, "short")], deflated: packed)) }
}

@Test func myAirAccountRejectsAmbiguousAndCorruptExports() throws {
    let original = zipData([(sleepTable, simple)])
    for length in [4, 21, 22, original.count - 1] {
        #expect(throws: MyAirAccount.Problem.self) { try Transfer.read(original.prefix(length)) }
    }
    var changed = original
    changed[30 + sleepTable.utf8.count] ^= 1
    #expect(throws: MyAirAccount.Problem.self) { try Transfer.read(changed) }
    var offset = original
    offset.replaceSubrange((offset.count - 6)..<(offset.count - 2), with: [255,255,255,255])
    #expect(throws: MyAirAccount.Problem.self) { try Transfer.read(offset) }
    #expect(throws: MyAirAccount.Problem.self) { try Transfer.read(zipData([("../" + sleepTable, simple)])) }
    #expect(throws: MyAirAccount.Problem.self) { try Transfer.read(zipData([(sleepTable, simple), (sleepTable, simple)])) }
    for invalid in [simple + "2025-03-01,1.5,4,12", simple + "2025-02-29,7,3,71",
                    simple + "2025-03-02,nan,0,42", "SESSION_DATE,SESSION_DATE,USAGE_HOURS,AHI,SLEEP_SCORE\n",
                    simple + "\"unfinished"] {
        #expect(throws: MyAirAccount.Problem.self) { try Transfer.read(zipData([(sleepTable, invalid)])) }
    }
}

@Test func importedZipAndBluetoothRepairAnAlreadySharedPostNoonWidget() throws {
    let bluetooth = try acrossNoon(stopOffset: -60)
    let csv = "SESSION_DATE,USAGE_HOURS,AHI,SLEEP_SCORE,MASK_SESSION_COUNT\n" +
        "\(bluetooth.nights[0].day.iso),5.5,2,85,1\n" +
        "\(bluetooth.nights[1].day.iso),0.3,8,29,1\n"
    let imported = try Transfer.read(zipData([(sleepTable, csv)]), zone: .gmt)
    var library = MachineLibrary()
    try library.add(bluetooth, pairing: UUID())
    try library.add(imported)
    let previous = try #require(library.report(joinNoon: true, reconcileImports: false))
    let widget = try #require(ScoreSnapshot(archive: previous))
    #expect(widget.minutes == 18 && widget.score == 29)
    let restored = try MachineLibrary.decode(JSONEncoder().encode(library))
    #expect(restored.matchesLegacyWidget(widget))
    let current = try #require(restored.current)
    #expect(current.nights.map(\.minutes) == [348])
    #expect(ScoreSnapshot(archive: current)?.minutes == 348)
    var unrelated = imported
    unrelated.nights[1].score = 44
    let otherWidget = try #require(ScoreSnapshot(archive: unrelated))
    #expect(!restored.matchesLegacyWidget(otherWidget))
}

@Test func cardZIPReadsOnlyTheChosenWeekAndSignals() throws {
    let key = "DATALOG/20250101/20250101_000000_BRP.edf"
    let file = zipData([(key, "flow"), ("20250501_000000_PLD.edf", "later"), ("DATALOG/PATIENT.csv", "unrelated")])
    #expect(try MyAirAccount.tables(file, cardDates: "20241229"..."20250104") == [key: Data("flow".utf8)])
}
