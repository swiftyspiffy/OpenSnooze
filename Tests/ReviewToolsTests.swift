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
    let archive = try AirSenseCard.decode(card(), model: .eleven, zone: .gmt, through: day, now: now)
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

@Test func airSense10ReadsSessionSignalsAndFractionalAnnotationsFromZIP() throws {
    // One minute of BRP at 25 Hz with separate flow, mask pressure and CRC channels.
    func field(_ text: String, _ width: Int) -> String { text.padding(toLength: width, withPad: " ", startingAt: 0) }
    var header = field("0",8) + field("PRIVATE PATIENT",80) + field("PRIVATE DEVICE",80)
    header += "01.01.2501.00.00" + field("1024",8) + field("",44) + field("1",8) + field("60",8) + field("3",4)
    header += field("Flow",16) + field("Mask Pres",16) + field("Crc16",16) + field("",240)
    for row in [["L/s","cmH2O",""], ["-10","0","-32768"], ["10","30","32767"],
                ["-1000","0","-32768"], ["1000","3000","32767"]] {
        header += row.map { field($0,8) }.joined()
    }
    header += field("",240) + field("1500",8) + field("1500",8) + field("1",8) + field("",96)
    var breath = Data(header.utf8)
    breath += Data([50,0]) + Data(count: 2998)
    breath += Data([232,3]) + Data(count: 3000)
    let event = Data("+0\u{14}\u{14}\0+12.5\u{15}11.75\u{14}Central Apnea\u{14}\0".utf8)
    let files = [(brp, breath), (pld, edf("Leak", "L/s", Data([20,0]) + Data(count: 58))),
                 (eve, edf("EDF Annotations", "", event + Data(count: 128-event.count)))]
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".zip")
    defer { try? FileManager.default.removeItem(at: url) }
    let data = storedZip(files + [("Identification.tgt", Data("PRIVATE SERIAL".utf8))])
    try data.write(to: url)
    let result = try AirSenseCard.read(url, model: .ten, zone: .gmt, through: day)
    #expect(try Data(contentsOf: url) == data)
    #expect(result.device == "ResMed AirSense 10" && result.source == "AirSense 10 · SD")
    let night = try #require(result.nights.first)
    let flow = try #require(night.airflow?.first)
    #expect(night.minutes == 1 && night.ahi == 60 && night.day == day)
    #expect(flow.count == 1500 && flow.value(0) == 30)
    #expect(night.traces?.first { $0.name == "Mask pressure" }?.points.first?.value == 10)
    #expect(night.traces?.first { $0.name == "Leak" }?.points.first?.value == 12)
    let marker = try #require(night.timeline?.first { $0.kind == .centralApnea })
    #expect(marker.seconds == 12 && marker.time == flow.start.addingTimeInterval(12.5))
    let json = try Transfer.backup(result)
    #expect(!String(decoding: json, as: UTF8.self).contains("PRIVATE"))
    #expect(try Transfer.read(json) == result)
}

@Test func cardImportKeepsGenerationsSeparateAndOnlyEnrichesCompatibleSummaries() throws {
    var files = card()
    files[pld] = edf("Therapy Pres", "cmH2O", Data([32,3]) + Data(count: 58))
    let ten = try AirSenseCard.decode(files, model: .ten, zone: .gmt, through: day, now: now)
    let eleven = try AirSenseCard.decode(files, model: .eleven, zone: .gmt, through: day, now: now)
    #expect(eleven.device == "ResMed AirSense 11" && eleven.source == "AirSense 11 · SD")
    #expect(ten.nights.first?.traces?.first?.name == "Therapy pressure")
    var book = MachineLibrary()
    try book.add(ten)
    #expect(book.machines.first?.modelType == "airsense_10")
    #expect(book.matching(eleven, pairing: nil).isEmpty)
    #expect(try book.preview(ten).unchanged == 1)
    let summary = Night(day: day, minutes: 1, score: 87, timeline: ten.nights[0].timeline?.filter { !$0.kind.breathing })
    var withServer = book
    try withServer.add(Archive(source: HMS.source, created: now, zone: "GMT", nights: [summary]))
    let combined = try #require(withServer.viewing(nil)?.current?.nights.first)
    #expect(combined.score == 87 && combined.airflow == ten.nights[0].airflow && combined.minutes == 1)
    try book.add(Archive(source: AirSenseSummary.source, created: now, zone: "GMT", nights: [summary]))
    #expect(book.viewing(nil)?.current?.nights.first?.ambiguousUsage == true)
    try book.add(eleven)
    #expect(book.machines.count == 3)
    #expect(book.viewing(nil)?.current?.nights.first?.ambiguousUsage == true)
}

@Test func cardRejectsTruncationOverlapAndInvalidBackup() throws {
    var files = card()
    files[eve] = nil
    let archive = try AirSenseCard.decode(files, model: .eleven, zone: .gmt, through: day, now: now)
    #expect(archive.nights.first?.ahi == nil)
    var broken = archive
    broken.nights[0].airflow = [FlowRecording(start: now, hz: 0, gain: 1, offset: 0, samples: Data([1]))]
    #expect(throws: Transfer.Problem.self) { try Transfer.validated(broken) }
    files["20250101_010001_BRP.edf"] = files[brp]
    #expect(throws: AirSenseCard.Problem.overlap) { try AirSenseCard.decode(files, model: .eleven, zone: .gmt, through: day) }
    let bad = Data(files[brp]!.dropLast())
    #expect(throws: AirSenseCard.Problem.format) { try AirSenseCard.decode([brp: bad], model: .eleven, zone: .gmt, through: day) }
    #expect(throws: AirSenseCard.Problem.empty) { try AirSenseCard.decode(card(), model: .eleven, zone: .gmt, through: day.advanced(8)) }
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
    let report = try AirSenseCard.read(root, model: .eleven, zone: .gmt, through: day)
    let nested = try AirSenseCard.read(folder, model: .ten, zone: .gmt, through: day)
    #expect(nested.airSenseCard == .ten && report.airSenseCard == .eleven)
    #expect(report.nights == nested.nights && report.nights.count == 1)
    #expect(report.nights.first?.pairs == nil)
    #expect(try Data(contentsOf: root.appendingPathComponent(brp)) == files[brp])
}

@Test func unrelatedEventFileAndOverlappingHistoryRemainUncertain() throws {
    var files = card()
    // Keep the EVE file on the same reporting date but change its start by one hour.
    files[eve]?.replaceSubrange(176..<184, with: "02.00.00".utf8)
    let sd = try AirSenseCard.decode(files, model: .eleven, zone: .gmt, through: day, now: now)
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
    var archive = try AirSenseCard.decode(card(), model: .eleven, zone: .gmt, through: day, now: now)
    let flow = try #require(archive.nights.first?.airflow?.first)
    archive.nights[0].airflow = [FlowRecording(start: now, hz: flow.hz, gain: flow.gain, offset: flow.offset, samples: flow.samples)]
    #expect(throws: Transfer.Problem.self) { try Transfer.read(Transfer.backup(archive)) }
}

@Test func maskLogKeepsExplicitSelectionsAndExcludesPartialOrOverlappingNights() throws {
    var book = Notebook()
    book.supplies = [SupplyLog(machine: UUID(), part: "Mask", name: "Spare", dates: [day])]
    book.save(JournalEntry(day: day, mask: "  Blue   "))
    book.save(JournalEntry(day: day.advanced(1), rested: 4, mask: "Blue"))
    book.save(JournalEntry(day: day.advanced(2), rested: 2, mask: "Blue"))
    book.save(JournalEntry(day: day.advanced(3), mask: "Other"))
    book.save(JournalEntry(day: day.advanced(4), mask: "  "))
    let nights = [Night(day: day, minutes: 370), Night(day: day.advanced(1), minutes: 40, provisional: true),
                  Night(day: day.advanced(2), minutes: 330, ambiguousUsage: true), Night(day: day.advanced(3), minutes: 250)]
    let copy = try JSONDecoder().decode(Notebook.self, from: JSONEncoder().encode(book))
    #expect(copy.maskNames == ["Blue", "Other", "Spare"])
    #expect(copy.entries.count == 4)
    #expect(copy.maskNights("Blue", in: nights) == [nights[0]])
    #expect(copy.maskNights("Spare", in: nights).isEmpty)
    #expect(copy.restRatings(for: [nights[0],nights[1]]) == [4])
    #expect(copy.restRatings(for: [nights[0]]).isEmpty)
    let old = try JSONDecoder().decode(JournalEntry.self, from: JSONEncoder().encode(JournalEntry(day: day, rested: 3)))
    #expect(old.mask == nil && old.rested == 3)
}

@Test func restReviewUsesOnlyRatedRecentReportsAndClipsOverlappingSleep() throws {
    let days = [-90, -89, -4, -3, -2, -1, 0].map { day.advanced($0) }
    var book = Notebook()
    for d in days.dropLast() { book.save(JournalEntry(day: d, rested: 4)) }
    var nights = days.map { Night(day: $0, minutes: 370) }
    nights[2].provisional = true
    nights[3].ambiguousUsage = true
    nights[4].importedScope = .pdfChart
    nights[5].originZone = "America/Los_Angeles"
    let report = Archive(source: "Test", created: now, zone: "GMT", nights: nights)
    let data = RestComparison(book: book, archive: report)
    #expect(data.rows.map(\.id) == [days[5], days[1]])
    let row = try #require(data.rows.first)
    let start = try #require(row.window?.interval.start)
    #expect(start == days[5].value.addingTimeInterval(8 * 3600))
    #expect(row.asleepMinutes([]) == nil)
    #expect(row.asleepMinutes([DateInterval(start: start.addingTimeInterval(-600), duration: 4200),
                               DateInterval(start: start.addingTimeInterval(1200), duration: 3600)]) == 80)
}

@Test func weeklyGoalUsesSevenReportDatesAndKeepsUnknownSeparate() {
    let nights = [Night(day: day.advanced(-7), minutes: 490), Night(day: day.advanced(-6), minutes: 450),
                  Night(day: day.advanced(-5), minutes: 449), Night(day: day.advanced(-4), minutes: 0),
                  Night(day: day.advanced(-3), minutes: 480, provisional: true),
                  Night(day: day.advanced(-2), minutes: 520, ambiguousUsage: true),
                  Night(day: day, minutes: 480, importedScope: .pdfChart)]
    let archive = Archive(source: "Test", created: now, zone: "GMT", nights: nights)
    let goal = UsageProgress(weekEnding: day, archive: archive, minutes: 450, nights: 4)
    #expect(goal.required == 4 && goal.met == 1 && goal.below == 2 && goal.unknown == 4)
}

@Test func travelAppendixUsesCombinedTotalsAndActualMachineNames() throws {
    var book = MachineLibrary()
    let one = Night(day: day, minutes: 240)
    let two = Night(day: day, minutes: 310)
    try book.add(Archive(source: "A", created: now, zone: "GMT", nights: [one, Night(day: day.advanced(2), minutes: 0)]))
    try book.add(Archive(source: "B", created: now, zone: "GMT", nights: [two, Night(day: day.advanced(3), minutes: 20, provisional: true)]))
    book.selected = book.machines[0].id
    let report = try #require(TripReport(book))
    let rows = report.rows(start: day, days: 4)
    #expect(rows.count == 4 && rows[0].machines == ["A", "B"])
    #expect(rows[0].usage == two.usageLabel && report.archive.nights[0].ambiguousUsage == true)
    #expect(rows[1].machines.isEmpty && rows[1].usage == "—")
    #expect(rows[2].usage == Measure.usage.format(0))
    #expect(rows[1].status != rows[2].status && rows[2].status != rows[3].status)
    #expect(book.current?.nights.first?.minutes == 240)
}

@Test func travelAppendixIncludesBothTimedSourcesWithoutDoubleCounting() throws {
    var book = MachineLibrary()
    for (i, name) in ["Home", "Travel"].enumerated() {
        let start = day.value.addingTimeInterval(Double(7200 * i))
        let night = Night(day: day, minutes: 60, timeline: [
            Moment(kind: .maskOn, time: start), Moment(kind: .maskOff, time: start.addingTimeInterval(3600))
        ])
        try book.add(Archive(source: name, created: now, zone: "GMT", nights: [night]))
    }
    let report = try #require(TripReport(book))
    let row = try #require(report.rows(start: day, days: 1).first)
    #expect(row.machines == ["Home", "Travel"] && row.usage == Measure.usage.format(120))
}

@Test func privateGraphsHaveRelativeTimesAndExcludeExternalLabelsAndOutsideSamples() {
    let start = day.value
    let trace = Trace(name: "A private name", unit: "private ID",
                      points: [-5, 0, 30, 300, 310].map { Trace.Point(time: start.addingTimeInterval($0), value: $0) })
    let range = start...start.addingTimeInterval(300)
    let excerpt = GraphExcerpt(trace: trace, range: range)
    #expect(!excerpt.title.contains("private") && excerpt.unit.isEmpty)
    #expect(excerpt.lines.count == 2)
    #expect(excerpt.lines.flatMap { $0.map(\.offset) } == [0, 30, 300])
    let history = GraphExcerpt(trend: .summary(.usage), nights: [
        Night(day: day.advanced(-1), minutes: 250), Night(day: day.advanced(1), minutes: 310)
    ], start: day, days: 2)
    #expect(history.lines.first?.map(\.offset) == [1.5])
    let marks = GraphExcerpt(events: [Moment(kind: .hypopnea, time: start), Moment(kind: .maskOn, time: now)], range: range)
    #expect(marks.lines.first?.map(\.value) == [1])
}

@Test func eventCountsStaySeparateFromRatesAndPeakLeakMatchesTheType() throws {
    let values = [2.0, 7.0, 3.0].map { Trace.Point(time: now.addingTimeInterval($0), value: $0) }
    let pressure = Trace(name: "Pressure", unit: "cmH₂O", points: values, sampleSeconds: 120)
    var night = Night(day: day, minutes: 300, ahi: 1.2, timeline: [
        Moment(kind: .maskOn, time: now), Moment(kind: .centralApnea, time: now),
        Moment(kind: .centralApnea, time: now), Moment(kind: .hypopnea, time: now)
    ], traces: [Trace(name: "Total leak", unit: "L/min", points: values), pressure])
    #expect(night.markedEvents.map(\.count) == [2, 1])
    #expect(night.peakLeak == nil && night.ahi == 1.2)
    night.totalLeak = true
    #expect(night.peakLeak?.point.value == 7)
    let stats = try #require(pressure.sampledPressure)
    #expect(stats.average == 4 && stats.low == 2 && stats.high == 7)
    #expect(night.traces?.first?.sampledPressure == nil)
}

@Test func simpleNightPresetHidesScoresWithoutDiscardingTheOriginalLayout() throws {
    var original = DashboardLayout()
    original.pin(.details)
    let snapshot = try JSONEncoder().encode(original)
    #expect(DashboardLayout.essentials.visible == [.usage, .events, .seal])
    #expect(DashboardLayout.load(snapshot) == original)
    #expect(try DashboardLayout.load(JSONEncoder().encode(DashboardLayout.essentials)) == .essentials)
}

@Test func experimentalMiniTextRequiresExplicitUsageAndDiscardsDiagnosticData() throws {
    let text = """
    AirMini SN 123456
    2024-12-27T06:50:01 - RPC OUT 12
    2024-12-27 Usage 7:00
    2024-12-28 Usage hours: 6h 25m
    2024-12-29, Therapy time: 7.5 hours
    2024-12-29, Therapy time: 7.5 hours
    2024-12-30 Usage 405 minutes
    2024-12-31 08:12
    2025-01-01 Usage: 6:45
    """
    let result = try AirMiniDashboard.usageRows(Data(text.utf8), today: day, excluding: [day.advanced(-4)])
    let report = try AirMiniDashboard.batch(result, zone: .gmt, now: now)
    #expect(report.nights.map(\.minutes) == [385, 450, 405])
    #expect(report.nights.allSatisfy { $0.score == nil && $0.ahi == nil && $0.timeline == nil })
    #expect(!String(decoding: try Transfer.backup(report), as: UTF8.self).contains("123456"))
    for bad in ["2024-12-31T10:47:59 Usage: 7:00", "2024-12-31 Usage: 6:90", "2024-12-31 Usage: 3", "2024-12-31 Usage: 2:5",
                "2024-12-31 Usage: 5:00\n2024-12-31 Usage: 7:00"] {
        #expect(throws: Transfer.Problem.self) { try AirMiniDashboard.usageRows(Data(bad.utf8), today: day, excluding: []) }
    }
}

@Test func manualRecoveryBypassesOnlyTheIdleCheckDelay() {
    var monitor = AirSenseMonitor()
    monitor.observe(false, continuous: false, now: now)
    #expect(!monitor.needsRecovery(now: now, requested: true))
    monitor.setAutomatic(true)
    monitor.lastCheck = now
    #expect(!monitor.needsRecovery(now: now))
    #expect(monitor.needsRecovery(now: now, requested: true))
    monitor.observe(true, continuous: true, now: now)
    #expect(!monitor.needsRecovery(now: now, requested: true))
    let stop = now.addingTimeInterval(3600)
    monitor.observe(false, continuous: true, now: stop)
    #expect(monitor.pending != nil)
    #expect(!monitor.needsRecovery(now: stop, requested: true))
}
