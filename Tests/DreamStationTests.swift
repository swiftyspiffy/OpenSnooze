import Foundation
import Testing
@testable import TherapyCore

// Synthetic session 0x1e, hms-cpapdash-parser tests/fixtures/philips/ds2v3
// (HMS Homelab, MIT, see App/DreamStationNotices.txt). Two mask periods,
// one ten-minute break, one non-AHI variant and a timeless snore histogram.
private let summary = Array(Data(base64Encoded: "A7UAAAAGAR4AAACA4U5oCQABAR0CCQMEBAIFBAgfCQIOBoMAAQEAAQINAjJ4LAEULQEoLgGQMAECNQJMbEYBAUoBAAM8AExsBTJaUEYEEA4IAAACAAAAAQAAAAAAAgAAAAEAAQABAAEAECdGAAAOMgNYAkxsBTJaUEYECAcIAAABAAAAAAAAAAAAAAAAAAEAAAAAAAAAECdGAAAOMgkAAA4AAAAAAAACHgAAAAAAAAAAj35RQg==")!)
private let events = Array(Data(base64Encoded: "A3gAAAAGAh4AAACA4U5oEQEDAgQDAwQDBQMGAwcDCwQMAw0CDgUPBRAFEQUSBBQDIAPKATwAMhF4ABgBPgZYAhQGLAEPFCwBDAs8AAAJEgA8AwAHHgAIIAoAAAUeAAwMHgAGDQoAD1gCPAAFBmAJChQsAQ4AaQ/7")!)
private let bookmark = [UInt8](repeating: 16, count: 10)
private typealias Sync = DreamStationTransfer

@Test func dreamStationTwoMaskPeriodsUseMachineCountsAndExcludeBreaks() throws {
    var log = DreamStationLog()
    try log.append(summary, stream: 1, session: 30)
    try log.append(events, stream: 2, session: 30)
    let report = try log.report(zone: .gmt)
    let night = try #require(report.nights.first)
    #expect(night.day.iso == "2025-06-15")
    #expect(night.minutes == 90 && night.pairs == 2)
    #expect(night.intervals.map(\.duration) == [3600, 1800])
    #expect(night.ahi == 4 && night.apnea == 4.0 / 1.5 && night.hypopnea == 2.0 / 1.5)
    #expect(night.score == nil && night.totalLeak == true && night.leak == 24)
    #expect(night.traces?.first?.points.first?.value == 6.2)
    #expect(night.traces?.first?.gapLimit == 180)
    let airway = try #require(night.timeline?.first { $0.kind == .clearAirway })
    #expect(airway.time.timeIntervalSince1970 == Double(0x684ee180 + 180 + 600 + 300 + 300 + 60 + 30 - 8))
    #expect(night.timeline?.filter { $0.kind == .hypopnea }.map(\.seconds) == [12, 14])
    #expect(try Transfer.read(Transfer.backup(report)) == report)
    #expect(try log.report(zone: TimeZone(secondsFromGMT: -7*3600)!).nights.first?.day.iso == "2025-06-14")
    var book = MachineLibrary()
    try book.add(report)
    try book.add(report)
    #expect(book.machines.count == 1 && book.machines.first?.modelType == "dreamstation_2")
    #expect(book.machines.first?.archive.nights == [night])
    #expect(MissingReports(book).latestMicro == nil)
}

@Test func dreamStationSummaryAloneDoesNotInventSamplesOrEvents() throws {
    var log = DreamStationLog()
    try log.append(summary, stream: 1, session: 30)
    let day = try #require(try log.report(zone: .gmt).nights.first)
    #expect(day.ahi == 4 && day.traces == nil && day.leak == nil)
    #expect(day.timeline?.count == 4)
    #expect(throws: Sync.Problem.invalid) { try log.append(summary, stream: 1, session: 30) }
}

@Test func dreamStationRejectsCorruptionTruncationAndMismatchedHeaders() throws {
    var log = DreamStationLog()
    for index in [0, 1, 7, 15, 33, 40, summary.count-1] {
        var bad = summary
        bad[index] ^= 1
        #expect(throws: Sync.Problem.invalid) { try log.append(bad, stream: 1, session: 30) }
    }
    #expect(throws: Sync.Problem.invalid) { try log.append(events, stream: 1, session: 30) }
    #expect(throws: Sync.Problem.invalid) { try log.append(summary, stream: 1, session: 31) }
    #expect(throws: Sync.Problem.invalid) { try log.append(Array(summary.dropLast()), stream: 1, session: 30) }
    #expect(throws: Sync.Problem.empty) { try log.report(zone: .gmt) }
}

private func begin(_ saved: Sync.Bookmarks = [:]) throws -> Sync {
    var sync = Sync(bookmarks: saved)
    #expect(sync.firstRequest == Data([16, 1, 0, 0x2b, 1, 16, 2, 16, 3, 0xd1, 0xac]))
    let commands: [[UInt8]] = [[0, 0x2b, 1], [0, 0, 0], [0, 13, 3], [0, 44, 1],
                               [0, 154, 9], [0, 152, 0], [0, 154, 1], [0, 154, 3]]
    let args: [[UInt8]] = [[], [], [], [], [], [0, 160, 0, 0, 0, 0, 0, 1], [0], []]
    for (i, command) in commands.enumerated() {
        let request = try sync.receive(Sync.frame(command, [0, 0, 0, 0, 0]))
        let expected = i == 7 ? Sync.frame([0, 154, 1], [1] + (saved[1] ?? [])) : Sync.frame(commands[i+1], args[i+1])
        #expect(request == expected)
    }
    return sync
}

private func readRecord(_ sync: inout Sync, _ bytes: [UInt8], id: UInt8 = 30, cursor: [UInt8] = bookmark) throws {
    let header: [UInt8] = [0, 0, 0, 0, 2, 0, 0, 0, UInt8(bytes.count), 0, 0, 0, id]
    #expect(try sync.receive(Sync.frame([0, 154, 1], header)) == Sync.frame([0, 154, 2], [0, 0, 0, 0]))
    let data = Sync.frame([0, 154, 2], [0] + Array(bytes.prefix(48)))
    for byte in data.dropLast() {
        let next = try sync.receive(Data([byte]))
        #expect(next == nil)
    }
    #expect(try sync.receive(data.suffix(1)) == Data([16, 1, 0, 154, 2, 16, 2, 0, 0, 0, 1, 16, 3, 183, 85]))
    #expect(try sync.receive(Sync.frame([0, 154, 2], [0] + Array(bytes.dropFirst(48)))) == Sync.frame([0, 154, 3]))
    let next = try sync.receive(Sync.frame([0, 154, 3], [0] + cursor))
    #expect(next == Sync.frame([0, 154, 1], [sync.stream] + cursor))
}

@Test func dreamStationFragmentedReadDrainsBothStreamsAndEscapesBookmarks() throws {
    var sync = try begin()
    try readRecord(&sync, summary)
    #expect(throws: Sync.Problem.invalid) { try sync.result(zone: .gmt) }
    #expect(try sync.receive(Sync.frame([0, 154, 1], Array(repeating: 0, count: 13))) == Sync.frame([0, 154, 3]))
    #expect(try sync.receive(Sync.frame([0, 154, 3], [6])) == Sync.frame([0, 154, 1], [2]))
    try readRecord(&sync, events)
    #expect(try sync.receive(Sync.frame([0, 154, 1], [6])) == nil)
    #expect(sync.done)
    let read = try sync.result(zone: .gmt)
    #expect(read.archive.nights.first?.leak == 24)
    #expect(read.bookmarks.isEmpty)
}

@Test func dreamStationOnlyResumesBeforeRecentNights() throws {
    var sync = try begin()
    try readRecord(&sync, summary)
    var later = summary
    later[7] = 31
    later.replaceSubrange(11...14, with: withUnsafeBytes(of: UInt32(0x684ee180 + 86400 * 4).littleEndian) { Array($0) })
    later[34] = later[..<34].reduce(0, &+)
    try readRecord(&sync, later, id: 31, cursor: Array(repeating: 17, count: 10))
    _ = try sync.receive(Sync.frame([0, 154, 1], [6]))
    _ = try sync.receive(Sync.frame([0, 154, 1], [6]))
    let read = try sync.result(zone: .gmt)
    #expect(read.archive.nights.count == 2 && read.bookmarks == [1: bookmark])
    var retry = try begin(read.bookmarks)
    #expect(throws: Sync.Problem.invalid) { try readRecord(&retry, summary) }
}

@Test func dreamStationRejectsInvalidRepliesAndNeverPublishesAnInterruptedRead() throws {
    var bad = Sync.frame([0, 0x2b, 1], [0])
    bad[bad.count-1] ^= 1
    for packet in [bad, Sync.frame([0, 0x2b, 1], [6]), Sync.frame([0, 0, 0], [0]),
                   Sync.frame([0, 0x2b, 1], [0]) + Sync.frame([0, 0, 0], [0])] {
        var sync = Sync()
        #expect(throws: Sync.Problem.invalid) { try sync.receive(packet) }
    }
    var sync = try begin()
    #expect(throws: Sync.Problem.invalid) { try sync.receive(Sync.frame([0, 154, 1], [0, 0, 0, 0, 1, 255, 255, 255, 255, 0, 0, 0, 1])) }
    #expect(throws: Sync.Problem.invalid) { try sync.result(zone: .gmt) }
}
