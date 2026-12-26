import Foundation
import Testing
@testable import TherapyCore

private let day = Day("2024-12-31")!
private let now = day.advanced(10).value

@Test func reviewedTripImportIsIdempotentAndPreservesSingleEditGuard() throws {
    var a = AirMiniDashboard(day: day, hours: "5", minutes: "30", sealPoints: "18")
    var b = AirMiniDashboard(day: day.advanced(1), hours: "4", minutes: "00")
    let trip = try AirMiniDashboard.batch([b,a], zone: .gmt, now: now)
    #expect(trip.nights.map(\.day) == [day, day.advanced(1)])
    #expect(trip.nights.allSatisfy { $0.timeline == nil && $0.leak == nil })
    #expect(throws: AirMiniDashboard.Problem.self) { try AirMiniDashboard.batch([a,a], zone: .gmt, now: now) }
    #expect(throws: AirMiniDashboard.Problem.self) { try AirMiniDashboard.batch([a, .init()], zone: .gmt, now: now) }
    var library = MachineLibrary()
    try library.add(trip)
    #expect(throws: Transfer.Problem.self) { try library.preview(trip, dashboard: true) }
    let again = try library.preview(trip, dashboard: true, reviewedBatch: true)
    #expect(again.unchanged == 2 && again.replacements.isEmpty)
    a.hours = "2"
    b.hours = "3"
    let shorter = try AirMiniDashboard.batch([a,b], zone: .gmt, now: now)
    let review = try library.preview(shorter, dashboard: true, reviewedBatch: true)
    #expect(review.replacements.map(\.minutes) == [330,240])
    #expect(review.book.current?.nights.map(\.minutes) == [150,180])
    #expect(library.current == trip)
}

@Test func sleepCoverageUsesElapsedTimeAcrossFallBackAndRejectsGaps() throws {
    let date = Day("2025-11-01")!
    let window = try #require(SleepWindow(day: date, timeZone: "America/Los_Angeles"))
    #expect(window.interval.duration == 25 * 3600)
    func at(_ minutes: Int) -> Date { window.interval.start.addingTimeInterval(36000 + Double(minutes * 60)) }
    var night = Night(day: date, minutes: 350, timeline: [
        Moment(kind: .maskOn, time: at(20)), Moment(kind: .maskOff, time: at(200)),
        Moment(kind: .therapyStart, time: at(210)), Moment(kind: .therapyStop, time: at(380))
    ])
    let sleep = [DateInterval(start: at(0), end: at(400)), DateInterval(start: at(100), end: at(240))]
    let result = try #require(SleepCoverage(night: night, asleep: sleep, window: window))
    #expect(result.during == 350*60 && result.outside == 50*60)
    #expect(result.before == 1200 && result.between == 600 && result.after == 1200)
    night.provisional = true
    #expect(SleepCoverage(night: night, asleep: sleep, window: window) == nil)
    night.provisional = false
    let short = Night(day: date, minutes: 400, timeline: night.timeline)
    #expect(SleepCoverage(night: short, asleep: sleep, window: window) == nil)
    night.timeline?.append(Moment(kind: .maskOn, time: at(390)))
    #expect(SleepCoverage(night: night, asleep: sleep, window: window) == nil)
}

@Test func usageGoalDistinguishesZeroFromUnknown() {
    var nights = (0..<28).map { Night(day: day.advanced($0), minutes: $0 < 20 ? 240 : 0) }
    nights.append(Night(day: day.advanced(28), minutes: 300, provisional: true))
    let progress = UsageProgress(nights: nights, days: 30, minutes: 240, percent: 70)
    #expect(progress.met == 20 && progress.required == 21 && progress.unknown == 2 && progress.below == 8)
    nights[0].importedScope = .pdfChart
    nights[1].ambiguousUsage = true
    #expect(UsageProgress(nights: nights, days: 30, minutes: 240, percent: 71).required == 22)
    #expect(UsageProgress(nights: nights, days: 30, minutes: 240, percent: 70).unknown == 4)
}

@Test func checkInIsBoundToTheLatestCompleteReportAndPrivateNotebook() throws {
    var book = try JSONDecoder().decode(Notebook.self, from: Data(#"{"entries":[],"supplies":[]}"#.utf8))
    var archive = Archive(source: "Test", created: now, zone: "GMT", nights: [Night(day: day, minutes: 400)])
    let check = MorningCheckIn(day: day, rested: 4)
    #expect(check.valid(for: PersonalSnapshot(archive)))
    #expect(!MorningCheckIn(day: day, rested: 0).valid(for: PersonalSnapshot(archive)))
    #expect(!MorningCheckIn(day: day.advanced(-1), rested: 2).valid(for: PersonalSnapshot(archive)))
    archive.nights[0].provisional = true
    #expect(!check.valid(for: PersonalSnapshot(archive)))
    book.save(JournalEntry(day: day, rested: 4))
    let machine = UUID()
    book.bookmarks = [VisitBookmark(day: day, machine: machine, time: now, zone: "GMT", question: "Private")]
    let copy = try JSONDecoder().decode(Notebook.self, from: JSONEncoder().encode(book))
    #expect(copy == book && copy.entries.first?.rested == 4)
    book.tagTravel([day,day,day.advanced(1)])
    #expect(book.entries.count == 2 && book.entries.last?.rested == 4)
    #expect(book.entries.allSatisfy { $0.tags.contains("Travel") })
    book.removeMachines([machine])
    #expect(book.bookmarks?.isEmpty == true)
}

private let brp = "DATALOG/20250101/20250101_010000_BRP.edf"
private let eve = "DATALOG/20250101/20250101_010000_EVE.edf"
private let pld = "DATALOG/20250101/20250101_010000_PLD.edf"

// A synthetic EDF with a single data record, one signal and a trailing CRC channel.
private func edf(_ label: String, _ unit: String, _ data: Data) -> Data {
    func pad(_ text: String, _ width: Int) -> String { text.padding(toLength: width, withPad: " ", startingAt: 0) }
    let annotation = label == "EDF Annotations"
    var header = pad("0",8) + pad("PRIVATE PATIENT",80) + pad("PRIVATE DEVICE",80)
    header += "01.01.2501.00.00" + pad("768",8) + pad(annotation ? "EDF+D" : "",44)
    header += pad("1",8) + pad(annotation ? "0" : "60",8) + pad("2",4)
    header += pad(label,16) + pad("Crc16",16) + pad("",160) + pad(unit,16)
    header += pad("-10",8) + pad("-32768",8) + pad("10",8) + pad("32767",8)
    header += pad("-1000",8) + pad("-32768",8) + pad("1000",8) + pad("32767",8)
    header += pad("",160) + pad(String(data.count/2),8) + pad("1",8) + pad("",64)
    return Data(header.utf8) + data + Data([0,0])
}

private func card() -> [String: Data] {
    let flow = Data([50,0,206,255]) + Data(count: 2996)
    let event = Data("+0\u{14}\u{14}\0+12\u{15}11\u{14}Obstructive Apnea\u{14}\0".utf8)
    return [brp: edf("Flow.40ms", "L/s", flow),
            pld: edf("Leak.2s", "L/s", Data([10,0]) + Data(count: 58)),
            eve: edf("EDF Annotations", "", event + Data(count: 62-event.count))]
}

@Test func cardDecodesFlowEventsAndNoonLabelWithoutIdentifiers() throws {
    let archive = try AirSenseCard.decode(card(), zone: .gmt, through: day, now: now)
    let night = try #require(archive.nights.first)
    #expect(night.day == day && night.minutes == 1 && night.ahi == 60)
    #expect(night.traces?.first?.points.first?.value == 6)
    let flow = try #require(night.airflow?.first)
    #expect(flow.hz == 25 && flow.count == 1500)
    #expect(flow.value(0) == 30 && flow.value(1) == -30)
    let event = try #require(night.timeline?.first { $0.kind.breathing })
    #expect(event.kind == .obstructiveApnea && event.seconds == 11 && event.time == flow.start.addingTimeInterval(12))
    let bytes = try Transfer.backup(archive)
    #expect(!String(decoding: bytes, as: UTF8.self).contains("PRIVATE"))
    #expect(try Transfer.read(bytes) == archive)
    var book = MachineLibrary()
    try book.add(archive)
    let summary = Night(day: day, minutes: 1, score: 90, timeline: night.timeline?.filter { !$0.kind.breathing })
    try book.add(Archive(source: AirSenseSummary.source, created: now, zone: "GMT", nights: [summary]))
    let combined = try #require(book.viewing(nil)?.current?.nights.first)
    #expect(combined.minutes == 1 && combined.score == 90 && combined.airflow?.first == flow)
    #expect(combined.ambiguousUsage != true && combined.timeline == night.timeline)
}

@Test func cardRejectsTruncationOverlapAndInvalidBackup() throws {
    var files = card()
    files[eve] = nil
    let archive = try AirSenseCard.decode(files, zone: .gmt, through: day, now: now)
    #expect(archive.nights.first?.ahi == nil)
    var broken = archive
    broken.nights[0].airflow = [FlowRecording(start: now, hz: 0, gain: 1, offset: 0, samples: Data([1]))]
    #expect(throws: Transfer.Problem.self) { try Transfer.validated(broken) }
    files["20250101_010001_BRP.edf"] = files[brp]
    #expect(throws: AirSenseCard.Problem.overlap) { try AirSenseCard.decode(files, zone: .gmt, through: day) }
    let bad = Data(files[brp]!.dropLast())
    #expect(throws: AirSenseCard.Problem.format) { try AirSenseCard.decode([brp: bad], zone: .gmt, through: day) }
    #expect(throws: AirSenseCard.Problem.empty) { try AirSenseCard.decode(card(), zone: .gmt, through: day.advanced(8)) }
}

@Test func folderReadSelectsTheWeekAndSkipsUnrelatedAndLinkedFiles() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let folder = root.appendingPathComponent("DATALOG/20250101", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let files = card()
    for (name, file) in files {
        try file.write(to: root.appendingPathComponent(name))
    }
    try Data([1]).write(to: folder.appendingPathComponent("20231231_230000_BRP.edf"))
    try Data([2]).write(to: folder.appendingPathComponent("unrelated.edf"))
    try FileManager.default.createSymbolicLink(at: folder.appendingPathComponent("20250101_030000_BRP.edf"),
                                              withDestinationURL: root.appendingPathComponent(brp))
    let report = try AirSenseCard.read(root, zone: .gmt, through: day)
    let nested = try AirSenseCard.read(folder, zone: .gmt, through: day)
    #expect(report.nights == nested.nights && report.nights.count == 1)
    #expect(report.nights.first?.pairs == nil)
    #expect(try Data(contentsOf: root.appendingPathComponent(brp)) == files[brp])
}

@Test func unrelatedEventFileAndOverlappingHistoryRemainUncertain() throws {
    var files = card()
    // Keep the EVE file on the same reporting date but change its start by one hour.
    files[eve]?.replaceSubrange(176..<184, with: "02.00.00".utf8)
    let sd = try AirSenseCard.decode(files, zone: .gmt, through: day, now: now)
    let night = try #require(sd.nights.first)
    #expect(night.ahi == nil && night.timeline?.count == 2)
    var book = MachineLibrary()
    try book.add(sd)
    try book.add(Archive(source: HMS.source, created: now, zone: "GMT", nights: [Night(day: day, minutes: 2)]))
    let fallback = try #require(book.viewing(nil)?.current?.nights.first)
    #expect(fallback.minutes == 2 && fallback.airflow == nil && fallback.ambiguousUsage == true)
    #expect(UsageProgress(nights: [fallback], days: 1, minutes: 1, percent: 100).unknown == 1)
    #expect(book.machines.first?.archive.nights.first?.airflow == night.airflow)
}

@Test func malformedFlowOutsideTheRecordedSessionCannotAttachToABackup() throws {
    var archive = try AirSenseCard.decode(card(), zone: .gmt, through: day, now: now)
    let flow = try #require(archive.nights.first?.airflow?.first)
    archive.nights[0].airflow = [FlowRecording(start: now, hz: flow.hz, gain: flow.gain, offset: flow.offset, samples: flow.samples)]
    #expect(throws: Transfer.Problem.self) { try Transfer.read(Transfer.backup(archive)) }
}
