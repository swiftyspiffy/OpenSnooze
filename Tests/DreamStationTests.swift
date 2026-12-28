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

private let summaryDescriptor: [UInt8] = [1, 0, 0, 0, 100, 0]
private let detailDescriptor: [UInt8] = [2, 0, 0, 0, 67, 1]
private let compliance: [UInt8] = [0, 0, 0, 0, 0, 0]
private let openID: [UInt8] = [0, 154, 1]
private let chunkID: [UInt8] = [0, 154, 2]
private let ackID: [UInt8] = [0, 154, 3]
private let exhausted = Sync.frame(openID, [6])
private let emptyOpen = Data([16, 1, 0, 154, 1, 16, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 16, 3, 71, 199])
private let ack = Data([16, 1, 0, 154, 3, 16, 2, 16, 3, 127, 141])

private func setup(_ sync: inout Sync, logs: [UInt8]) throws -> Data? {
    #expect(sync.firstRequest == Data([16, 1, 0, 0x2b, 1, 16, 2, 16, 3, 0xd1, 0xac]))
    let commands: [[UInt8]] = [[0, 43, 1], [0, 0, 0], [0, 13, 3], [0, 44, 1], [0, 154, 9]]
    let values: [[UInt8]] = [Array("DEMO".utf8) + [0], [0, 152, 0, 154], [49, 0], [65, 0], [0, 0, 1, 16]]
    for (i, command) in commands.enumerated() {
        let request = try sync.receive(Sync.frame(command, [0] + values[i]))
        let expected = i == 4 ? Data([16, 1, 0, 152, 0, 16, 2, 0, 160, 0, 0, 0, 0, 0, 1, 16, 3, 21, 91])
                              : Sync.frame(commands[i+1])
        #expect(request == expected)
    }
    return try sync.receive(Sync.frame([0, 152, 0], [0] + logs))
}

private func begin(_ saved: Sync.Bookmarks = [:]) throws -> Sync {
    var sync = Sync(bookmarks: saved)
    #expect(try setup(&sync, logs: compliance + summaryDescriptor + detailDescriptor) == Sync.frame(openID, [0]))
    #expect(try sync.receive(emptyOpen) == ack)
    #expect(try sync.receive(Sync.frame(ackID, [0] + bookmark)) == Sync.frame(openID, [1] + (saved[1] ?? [])))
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
    #expect(throws: Sync.Problem.cursor) { try readRecord(&retry, summary) }
}

@Test func dreamStationRejectsInvalidRepliesAndNeverPublishesAnInterruptedRead() throws {
    var bad = Sync.frame([0, 0x2b, 1], [0])
    bad[bad.count-1] ^= 1
    for packet in [bad, Sync.frame([0, 0x2b, 2], [0]), Sync.frame([1, 0x2b, 1], [0]), Sync.frame([0, 0, 0], [0]),
                   Sync.frame([0, 0x2b, 1], [0]) + Sync.frame([0, 0, 0], [0])] {
        var sync = Sync()
        #expect(throws: Sync.Problem.invalid) { try sync.receive(packet) }
    }
    var sync = try begin()
    #expect(throws: Sync.Problem.invalid) { try sync.receive(Sync.frame([0, 154, 1], [0, 0, 0, 0, 1, 255, 255, 255, 255, 0, 0, 0, 1])) }
    #expect(throws: Sync.Problem.invalid) { try sync.result(zone: .gmt) }
}

@Test func dreamStationDescriptorsSelectOnlyAdvertisedHistory() throws {
    let unknown: [UInt8] = [99, 1, 2, 3, 4, 7]
    let logs = unknown + [4, 0, 0, 1, 0, 0] + detailDescriptor + summaryDescriptor + summaryDescriptor
    let parsed = try Sync.descriptors(logs)
    #expect(parsed[99]?.size == 0x01020304 && parsed[99]?.flag == 7 && parsed[99]?.crucial == false)
    #expect(parsed[1]?.crucial == true && parsed.count == 4)
    var sync = Sync()
    #expect(try setup(&sync, logs: logs) == Data([16, 1, 0, 154, 1, 16, 2, 1, 16, 3, 144, 125]))
    #expect(try sync.receive(exhausted) == Sync.frame(openID, [2]))
    #expect(try sync.receive(exhausted) == nil)
    #expect(throws: Sync.Problem.empty) { try sync.result(zone: .gmt) }
    for missing in [[], compliance, unknown + detailDescriptor] {
        var other = Sync()
        #expect(throws: Sync.Problem.unsupportedHistory) { try setup(&other, logs: missing) }
    }
    for broken in [summaryDescriptor + [1, 0, 0, 0, 99, 0], [1] + summaryDescriptor, summaryDescriptor + [2, 0]] {
        var other = Sync()
        #expect(throws: Sync.Problem.invalid) { try setup(&other, logs: broken) }
    }
}

@Test func dreamStationComplianceMustBeExactlyEmptyBeforeAcknowledgement() throws {
    for length in [0, 4, 11, 13] {
        var sync = Sync()
        _ = try setup(&sync, logs: summaryDescriptor + compliance)
        #expect(throws: Sync.Problem.invalid) { try sync.receive(Sync.frame(openID, Array(repeating: 0, count: length+1))) }
        #expect(throws: Sync.Problem.invalid) { try sync.receive(emptyOpen) }
    }
    var sync = Sync()
    _ = try setup(&sync, logs: summaryDescriptor + compliance)
    #expect(throws: Sync.Problem.compliance) {
        try sync.receive(Sync.frame(openID, [0, 0,0,0,1, 0,0,0,100, 0,0,0,1]))
    }
    #expect(!sync.done)
}

@Test func dreamStationChecksRawTrailersAndEverySplit() throws {
    // Both Fletcher octets are literal DLE. The following ID must never
    // be consumed as part of this frame, even at a fragment boundary.
    let serial = Data([16, 1, 0, 43, 1, 16, 2, 0, 128, 221, 16, 3, 16, 16])
    for split in 1..<serial.count {
        var sync = Sync()
        #expect(try sync.receive(serial.prefix(split)) == nil)
        #expect(try sync.receive(serial.dropFirst(split)) == Data([16, 1, 0, 0, 0, 16, 2, 16, 3, 85, 85]))
    }
    let tail = Data([16, 1, 0, 154, 3, 16, 2, 0, 1, 160, 176, 192, 208, 16, 16, 1, 16, 16, 0, 255, 16, 3, 38, 225])
    for split in 1..<tail.count {
        var sync = try begin()
        #expect(try sync.receive(emptyOpen) == ack)
        #expect(try sync.receive(tail.prefix(split)) == nil)
        #expect(try sync.receive(tail.dropFirst(split)) == Sync.frame(openID, [2]))
    }
    var tooBig = Sync()
    #expect(throws: Sync.Problem.invalid) { try tooBig.receive(Data(repeating: 16, count: 131_073)) }
}

private func packetHeader(_ count: UInt8 = 1, length: UInt8 = 181, session: UInt8 = 30) -> Data {
    Sync.frame(openID, [0, 0,0,0,count, 0,0,0,length, 0,0,0,session])
}

@Test func dreamStationInvalidBodiesStopBeforeAcknowledgement() throws {
    var conflict = summary
    conflict[18] = conflict[16]
    conflict[34] = conflict[..<34].reduce(0, &+)
    var unknown = summary
    unknown[16] = 88 // No table entry left for the first record.
    unknown[34] = unknown[..<34].reduce(0, &+)
    var badSum = summary, badCRC = summary
    badSum[34] ^= 1
    badCRC[180] ^= 1
    for (bytes, id) in [(badCRC, 30), (badSum, 30), (summary, 31), (conflict, 30), (unknown, 30)] {
        var sync = try begin()
        #expect(try sync.receive(packetHeader(session: UInt8(id))) == Sync.frame(chunkID, [0,0,0,0]))
        #expect(throws: Sync.Problem.damagedPacket) { try sync.receive(Sync.frame(chunkID, [0] + bytes)) }
        #expect(throws: Sync.Problem.invalid) { try sync.receive(Sync.frame(ackID, [0] + bookmark)) }
        #expect(throws: Sync.Problem.invalid) { try sync.result(zone: .gmt) }
    }
    for header in [packetHeader(0), packetHeader(1, length: 0), packetHeader(0, length: 0), packetHeader(22, length: 21)] {
        var sync = try begin()
        #expect(throws: Sync.Problem.invalid) { try sync.receive(header) }
    }
    for (header, bytes) in [(packetHeader(2), summary), (packetHeader(), []), (packetHeader(), Array(summary.dropLast())),
                             (packetHeader(), summary + [0])] {
        var sync = try begin()
        _ = try sync.receive(header)
        #expect(throws: Sync.Problem.invalid) { try sync.receive(Sync.frame(chunkID, [0] + bytes)) }
    }
}

@Test func dreamStationRejectionIsPhaseSpecific() throws {
    var setupFailure = Sync()
    #expect(throws: Sync.Problem.rejected(.serial, 6)) { try setupFailure.receive(Sync.frame([0, 43, 1], [6])) }
    var chunk = try begin()
    _ = try chunk.receive(packetHeader())
    #expect(throws: Sync.Problem.rejected(.chunk, 6)) { try chunk.receive(Sync.frame(chunkID, [6])) }
    var dataAck = try begin()
    _ = try dataAck.receive(packetHeader())
    #expect(try dataAck.receive(Sync.frame(chunkID, [0] + summary)) == ack)
    #expect(throws: Sync.Problem.rejected(.bookmark, 6)) { try dataAck.receive(Sync.frame(ackID, [6])) }
    #expect(throws: Sync.Problem.invalid) { try dataAck.result(zone: .gmt) }
    var expired = try begin([1: bookmark])
    #expect(throws: Sync.Problem.rejected(.open, 16)) { try expired.receive(Sync.frame(openID, [16])) }
    var reject = try begin()
    #expect(throws: Sync.Problem.rejected(.open, 6)) { try reject.receive(Sync.frame(openID, [6, 0])) }
    var tail = try begin()
    #expect(try tail.receive(emptyOpen) == ack)
    #expect(throws: Sync.Problem.cursor) { try tail.receive(Sync.frame(ackID, [0, 1, 2])) }
    var empty = try begin()
    #expect(try empty.receive(emptyOpen) == ack)
    #expect(try empty.receive(Sync.frame(ackID, [0])) == Sync.frame(openID, [2]))
}

private func shifted(_ id: UInt8, by seconds: UInt32) -> [UInt8] {
    var bytes = summary
    bytes[7] = id
    bytes.replaceSubrange(11...14, with: withUnsafeBytes(of: (UInt32(0x684ee180) + seconds).littleEndian) { Array($0) })
    bytes[34] = bytes[..<34].reduce(0, &+)
    return bytes
}

@Test func dreamStationCursorCycleAndUncommittedRetry() throws {
    let other = [UInt8](repeating: 37, count: 10)
    var sync = try begin([1: bookmark, 2: other])
    try readRecord(&sync, summary, cursor: other)
    #expect(throws: Sync.Problem.cursor) { try readRecord(&sync, shifted(31, by: 86400), id: 31) }
    #expect(throws: Sync.Problem.invalid) { try sync.result(zone: .gmt) }
    var interrupted = try begin([1: bookmark])
    _ = try interrupted.receive(packetHeader())
    _ = try interrupted.receive(Sync.frame(chunkID, [0] + summary).prefix(20))
    #expect(throws: Sync.Problem.invalid) { try interrupted.result(zone: .gmt) }
    var retry = Sync(bookmarks: [1: bookmark, 2: other])
    #expect(try setup(&retry, logs: summaryDescriptor) == Sync.frame(openID, [1] + bookmark))
    try readRecord(&retry, summary, cursor: other)
    #expect(try retry.receive(exhausted) == nil)
    #expect(try retry.result(zone: .gmt).bookmarks == [1: bookmark, 2: other])
    var full = Sync()
    #expect(try setup(&full, logs: summaryDescriptor) == Sync.frame(openID, [1]))
}

@Test func dreamStationSaveFailureUndoAndDeviceIsolation() throws {
    let device = UUID(), profile = UUID(), second = UUID()
    let position = Sync.Checkpoint(device: device, bookmarks: [1: bookmark])
    let saved = try position.saving(to: profile, replacing: nil, in: [:]) {}
    var positions = saved
    let newer = Sync.Checkpoint(device: device, bookmarks: [2: bookmark])
    #expect(throws: Transfer.Problem.invalid) {
        positions = try newer.saving(to: profile, replacing: profile, in: saved) { throw Transfer.Problem.invalid }
    }
    #expect(positions == saved)
    let different = Sync.Checkpoint(device: UUID(), bookmarks: [:])
    #expect(throws: Sync.Problem.invalid) {
        try different.saving(to: profile, replacing: nil, in: saved) { Issue.record("Unexpected save") }
    }
    positions = try newer.saving(to: second, replacing: profile, in: saved) {}
    #expect(positions[profile.uuidString] == nil)
    let decoded = try JSONDecoder().decode(Sync.Checkpoint.self, from: #require(positions[second.uuidString]))
    #expect(decoded.device == device && decoded.bookmarks == [2: bookmark])
    positions = saved // Undo restores the map captured before commit.
    let restored = try JSONDecoder().decode(Sync.Checkpoint.self, from: #require(positions[profile.uuidString]))
    #expect(restored.bookmarks == [1: bookmark] && positions[second.uuidString] == nil)
}

// Independent offline v3 examples, with session 272 and Unix base 1700000000.
// These are completed record bodies, never requests to send to a peripheral.
private let exampleSummary = Array(Data(base64Encoded: "A2QAAAAGARABAAAA8VNlBwABAQcCCQMEBAIFBAgfgAAAAQABAg0CKFADCgAoCARYAgUoUEY8CAAAAQAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAACBQAAAAAAAAAAGRYuNg==")!)
private let exampleEvents = Array(Data(base64Encoded: "A0MAAAAGAhABAAAA8VNlBwEDBgMNAhAFEQUSBBQDgwEKACgGPAADETwAGAI3EgA3AgAUZAAMEHgACAAEDSgAzL+6eQ==")!)

@Test func dreamStationIndependentOpenHeaderAndEmbeddedRecords() throws {
    var sync = try begin()
    let header = Data([16,1,0,154,1,16,2,0, 0,0,0,2, 0,0,0,100, 0,0,1,16,16, 16,3,181,225])
    #expect(try sync.receive(header) == Data([16,1,0,154,2,16,2,0,0,0,0,16,3,185,84]))
    #expect(try sync.receive(Sync.frame(chunkID, [0] + exampleSummary.prefix(17))) == Sync.frame(chunkID, [0,0,0,1]))
    #expect(try sync.receive(Sync.frame(chunkID, [0] + exampleSummary.dropFirst(17))) == ack)
    #expect(try sync.receive(Sync.frame(ackID, [0] + bookmark)) == Sync.frame(openID, [1] + bookmark))
    #expect(try sync.receive(emptyOpen) == ack)
    #expect(try sync.receive(Sync.frame(ackID, [0] + bookmark)) == Sync.frame(openID, [2]))
    #expect(try sync.receive(Sync.frame(openID, [0, 0,0,0,1, 0,0,0,67, 0,0,1,16])) == Sync.frame(chunkID, [0,0,0,0]))
    #expect(try sync.receive(Sync.frame(chunkID, [0] + exampleEvents)) == ack)
    _ = try sync.receive(Sync.frame(ackID, [0] + bookmark))
    #expect(try sync.receive(exhausted) == nil)
    let night = try #require(try sync.result(zone: .gmt).archive.nights.first)
    #expect(night.minutes == 10 && night.ahi == 12 && night.leak == 24)
    let base = Date(timeIntervalSince1970: 1_700_000_000)
    #expect(night.timeline?.map { Int($0.time.timeIntervalSince(base)) } == [10, 67, 218, 330, 390, 610])
    #expect(night.traces?.first { $0.name == "Delivered pressure" }?.points.first?.value == 4)
    #expect(night.traces?.first { $0.name == "Interval average pressure" }?.points.first?.value == 5.5)
}

@Test func dreamStationEventTypesAndCountersAreIndependent() throws {
    let records = Array(Data(base64Encoded: "A14AAAAGAhABAAAA8VNlCwEDCgMLBA0CDgUQBREFEgQUAxUDIAMDAQoANAsoAE0FDjwACQACEgBBLAARFAAAAUMQUAAEAAEURgAMCh4AAxUeAAMgCgAMDQoA4Dcljg==")!)
    var log = DreamStationLog()
    try log.append(exampleSummary, stream: 1, session: 272)
    try log.append(records, stream: 2, session: 272)
    let report = try log.report(zone: .gmt)
    let night = try #require(report.nights.first)
    #expect(night.ahi == 12 && night.hypopnea == 6 && night.leak == 0)
    #expect(night.metrics?.first { $0.name == "Alternate hypopneas" }?.value == 0)
    let marks = try #require(night.timeline?.filter { $0.kind.breathing })
    #expect(marks.map(\.kind) == [.alternateHypopnea, .variableBreathing, .largeLeak, .hypopnea, .snore])
    #expect(marks.map { Int($0.time.timeIntervalSince1970) - 1_700_000_000 } == [45, 90, 201, 268, 360])
    #expect(marks.map(\.seconds) == [nil, 18, 8, 12, nil])
    #expect(marks.first?.endOnly == true)
    #expect(night.traces?.first?.points.first == Trace.Point(time: Date(timeIntervalSince1970: 1_700_000_130), value: 6.7))
    #expect(try Transfer.read(Transfer.backup(report)) == report)
    var bad = DreamStationLog()
    let invalid = Array(Data(base64Encoded: "AxsAAAAGAhABAAAA8VNlAQsD7wsAAABdJWUz")!)
    #expect(throws: Sync.Problem.invalid) { try bad.append(exampleEvents + invalid, stream: 2, session: 272) }
    try bad.append(records, stream: 2, session: 272)
}

@Test func dreamStationMissingAndZeroStatistics() throws {
    let none = "AyEAAAAGARABAAAA8VNlAgMEBAL0AwoAAAAEWAIChpg1"
    let partial = "A0sAAAAGARABAAAA8VNlAwMEBAIIH0YDCgAAAARYAgMKAAAABFgCCAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIBLcI"
    let zero = "A0MAAAAGARABAAAA8VNlAwMEBAIIHz4DCgAAAARYAggAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQi+D/Q=="
    for fixture in [none, partial, zero] {
        var log = DreamStationLog()
        try log.append(Array(Data(base64Encoded: fixture)!), stream: 1, session: 272)
        let night = try #require(try log.report(zone: .gmt).nights.first)
        #expect(night.ahi == (fixture == zero ? 0 : nil))
        #expect(night.metrics?.first?.value == (fixture == zero ? 0 : nil))
        #expect(night.leak == nil)
    }
}

@Test func dreamStationReviewSummaryReplayAndLateSession() throws {
    var sync = try begin()
    try readRecord(&sync, summary)
    _ = try sync.receive(exhausted)
    try readRecord(&sync, events)
    _ = try sync.receive(exhausted)
    let full = try sync.result(zone: .gmt).archive
    let original = try #require(full.nights.first)
    #expect(original.metrics?.first { $0.name == "Alternate hypopneas" }?.value == 1)
    #expect(original.metrics?.first { $0.name == "Hypopneas" }?.value == 2)
    let plan = try MachineLibrary().preview(full)
    let book = plan.book
    var replay = Sync()
    #expect(try setup(&replay, logs: summaryDescriptor) == Sync.frame(openID, [1]))
    try readRecord(&replay, summary)
    _ = try replay.receive(exhausted)
    let summaryOnly = try replay.result(zone: .gmt).archive
    #expect(summaryOnly.nights.first?.traces == nil)
    let second = try book.preview(summaryOnly, target: plan.machine.id)
    #expect(second.unchanged == 1 && second.machine.archive.nights == [original])
    var log = DreamStationLog()
    try log.append(shifted(31, by: 7200), stream: 1, session: 31)
    let late = try log.report(zone: .gmt)
    var updated = second.book
    try updated.add(late)
    try updated.add(late)
    let combined = try #require(updated.machines.first?.archive)
    #expect(combined.nights.count == 1 && combined.nights[0].minutes == 180 && combined.nights[0].pairs == 4)
    #expect(combined.nights[0].ahi == 4 && combined.nights[0].traces == original.traces)
    #expect(combined.nights[0].timeline?.filter { $0.kind.breathing } == original.timeline?.filter { $0.kind.breathing })
    #expect(try Transfer.read(Transfer.backup(combined)) == combined)
    #expect(book.machines.first?.archive == full)
    var other = DreamStationLog()
    try other.append(shifted(31, by: 0), stream: 1, session: 31)
    let foreign = try #require(try other.report(zone: .gmt).nights.first)
    let isolated = DreamStationLog.merging(foreign, with: original)
    #expect(isolated.traces == nil && isolated.leak == nil && isolated.timeline?.count == 4)
    var legacy = full
    legacy.nights[0].dreamStationPeriods = nil
    #expect(try Transfer.read(Transfer.backup(legacy)) == legacy)
}

@Test func dreamStationBackpressureNeverReplaysAnAcknowledgement() throws {
    var writes = Sync.Outbox()
    try writes.enqueue(ack)
    #expect(try writes.next(maximum: 4, ready: false) == nil)
    #expect(try writes.next(maximum: 4, ready: true) == ack.prefix(4))
    #expect(throws: Sync.Problem.invalid) { try writes.enqueue(ack) }
    #expect(try writes.next(maximum: 4, ready: false) == nil)
    #expect(try writes.next(maximum: 4, ready: true) == ack.dropFirst(4).prefix(4))
    #expect(try writes.next(maximum: 4, ready: true) == ack.suffix(3))
    #expect(try writes.next(maximum: 4, ready: true) == nil)
    #expect(writes.isEmpty)
    try writes.enqueue(ack)
    #expect(throws: Sync.Problem.invalid) { try writes.next(maximum: 0, ready: true) }
    writes = Sync.Outbox() // Same reset as cancellation or disconnect.
    #expect(try writes.next(maximum: 20, ready: true) == nil)
}

@Test func dreamStationLocalNoonAssignsEachPeriodIndependently() throws {
    // Base is 15:06:40 UTC. With UTC−4 the two starts are 11:07:40 and 12:17:40.
    var sync = Sync()
    _ = try setup(&sync, logs: summaryDescriptor)
    try readRecord(&sync, summary)
    _ = try sync.receive(exhausted)
    let zone = try #require(TimeZone(identifier: "America/New_York"))
    let report = try sync.result(zone: zone).archive
    #expect(report.nights.map(\.day.iso) == ["2025-06-14", "2025-06-15"])
    #expect(report.nights.map(\.minutes) == [60, 30])
    #expect(report.nights.map(\.ahi) == [4, 4])
    #expect(report.nights.map(\.apnea) == [3, 2])
    #expect(report.nights.map(\.hypopnea) == [1, 2])
    #expect(report.nights.map { $0.metrics?.last?.value } == [1, 0])
    #expect(try Transfer.read(Transfer.backup(report)) == report)
    // Place the first mask-on precisely at noon. One second earlier must
    // still belong to the preceding report day.
    for shift: UInt32 in [3139, 3140] {
        var log = DreamStationLog()
        try log.append(shifted(31, by: shift), stream: 1, session: 31)
        let nights = try log.report(zone: zone).nights
        #expect(nights.count == (shift == 3140 ? 1 : 2))
    }
}

@Test func dreamStationValidatesEveryBlockAndRejectsShortCursor() throws {
    var sync = try begin()
    let blocks = exampleSummary + exampleSummary
    _ = try sync.receive(Sync.frame(openID, [0, 0,0,0,1, 0,0,0,200, 0,0,1,16]))
    #expect(throws: Sync.Problem.damagedPacket) { try sync.receive(Sync.frame(chunkID, [0] + blocks)) }
    var cursor = try begin()
    _ = try cursor.receive(packetHeader())
    #expect(try cursor.receive(Sync.frame(chunkID, [0] + summary)) == ack)
    #expect(throws: Sync.Problem.cursor) { try cursor.receive(Sync.frame(ackID, [0] + bookmark.dropLast())) }
    #expect(throws: Sync.Problem.invalid) { try cursor.result(zone: .gmt) }
    var packet = Sync()
    #expect(throws: Sync.Problem.invalid) { try packet.receive(Sync.frame([0, 43, 1])) }
    var logs = DreamStationLog()
    var extra = exampleSummary
    extra.replaceSubrange(11...14, with: [0x10, 0xff, 0x53, 0x65])
    extra[30] = extra[..<30].reduce(0, &+)
    try logs.append(exampleSummary + extra, stream: 1, session: 272)
    #expect(try logs.report(zone: .gmt).nights.first?.minutes == 20)
}

@Test func dreamStationSummaryUsesDeclaredRecordBoundaries() throws {
    // Valid outer sums and CRCs, but a truncated TLV and a short pressure row.
    var log = DreamStationLog()
    for bad in ["AycAAAAGARABAAAA8VNlAwEDAwQEAv8BDQIoAwoAAAAEWAJd/qqi",
                "AycAAAAGARABAAAA8VNlAwMEBAIFAwMFAAAAAwoAAAAEWAKzdqWc"] {
        #expect(throws: Sync.Problem.invalid) {
            try log.append(Array(Data(base64Encoded: bad)!), stream: 1, session: 272)
        }
    }
    // Same 12 defined words as the usual 31-byte statistics row.
    let compact = Array(Data(base64Encoded: "AzwAAAAGARABAAAA8VNlAwMEBAIIGDADCgAAAARYAggAAAEAAAABAAAAAAAAAAAAAQACAAAAAADK+Kmw")!)
    try log.append(compact, stream: 1, session: 272)
    let night = try #require(try log.report(zone: .gmt).nights.first)
    #expect(night.minutes == 10 && night.ahi == 18 && night.hypopnea == 6)
    #expect(night.metrics?.last?.value == 2)
}
