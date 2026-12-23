import Foundation
import Testing
@testable import TherapyCore

private typealias Row = [String: Any]
private func request(_ name: String, _ data: Row, _ status: Int = 200) -> Row {
    ["operation":name,"status":status,"body":["data":["getPatientWrapper":data]]]
}
private func history(_ items: [Row]) -> Row {
    request("GetHistoryTrends", ["sleepRecords":["items":items]])
}
private func bundle(_ requests: [Row], version: Int = 1) throws -> Data {
    try JSONSerialization.data(withJSONObject: [
        "kind":"myair.cloud","version":version,"created_at":"2026-03-09T12:19:12.348Z",
        "time_zone":["name":"America/Los_Angeles"],"requests":requests,"account":["email":"DO-NOT-KEEP"]])
}
private var row: Row { ["startDate":"2026-03-07","totalUsage":365,"sleepScore":91,"ahi":1.5,"maskPairCount":2] }

@Test func stableDays() throws {
    #expect(Day("2026-02-29") == nil)
    #expect(Day("2024-02-29")?.advanced(1).iso == "2024-03-01")
    let before = try #require(Day("2026-03-07"))
    #expect(before.advanced(2).iso == "2026-03-09")
    #expect(before.advanced(-7).iso == "2026-02-28")
    #expect(before.label.contains("2026"))
}

@Test func invalidExports() throws {
    #expect(throws: MyAirImport.Problem.unknown) { try MyAirImport.read(Data("{}".utf8)) }
    #expect(throws: MyAirImport.Problem.unsupported) { try MyAirImport.read(bundle([],version: 2)) }
    #expect(throws: MyAirImport.Problem.empty) { try MyAirImport.read(bundle([history([])])) }
    #expect(throws: MyAirImport.Problem.empty) {
        try MyAirImport.read(bundle([history([["startDate":"2026-02-30","totalUsage":20],["startDate":"2026-03-08","totalUsage":false]])]))
    }
}

@Test func daysAreOrderedAndMissingDiffersFromZero() throws {
    var invalid = row
    invalid["totalUsage"] = -1
    var older = row
    older["startDate"] = "2026-03-05"
    older["totalUsage"] = 0
    older["sleepScore"] = NSNull()
    older["ahi"] = NSNull()
    let result = try MyAirImport.read(bundle([history([row,older,invalid]),history([row])]))
    #expect(result.incomplete)
    #expect(result.nights.map(\.minutes) == [0,365])
    #expect(Measure.usage.average(result.nights) == 182.5)
    #expect(Measure.score.average(result.nights) == 91)
    #expect(Measure.leak.average(result.nights) == nil)
    #expect(Measure.events.average(result.nights) == 1.5)
    let day = try #require(result.nights.last?.day)
    #expect(result.period(ending: day, days: 3).count == 2)
    #expect(result.period(ending: day, days: 2).count == 1)
    #expect(result.period(ending: day, days: 0).isEmpty)
}

@Test func noEstimatedStopsAndSpringClockChange() throws {
    let events = request("GetDailyTherapyData",["dailyTherapyData":[[
        "date":"2026-03-07",
        "therapyStatusEvents":[
            ["date":"2026-03-08T03:30:00.000-07:00","eventType":"maskOff"],
            ["date":"2026-03-08T01:30:00-08:00","eventType":"therapyStart"],
            ["date":"2026-03-08T01:30:03-08:00","eventType":"maskOn"],
            ["date":"2026-03-08T03:42:00-07:00","eventType":"maskOn"]],
        "respiratoryEvents":[["eventType":"hypopnea","endDate":"2026-03-08T01:33:41Z"]]
    ] as Row]])
    let data = try MyAirImport.read(bundle([events,history([row])]))
    let night = try #require(data.nights.first)
    #expect(night.minutes == 365)
    #expect(night.intervals.map(\.duration) == [3600])
    #expect(night.timeline?.first?.endOnly == true)
    #expect(night.timeline?.first?.seconds == nil)
    #expect(night.timeline?.count == 5)
}

@Test func keepsEquipmentWithoutIdentityAndSkipsErrors() throws {
    let device: Row = ["localizedName":"Example PAP", "serialNumber":"DO-NOT-KEEP", "fgComponents":[[
        "localizedName":"Air filter","replacementInfo":["dueDate":"2026-04-01","totalDays":30]] as Row]]
    let data = try MyAirImport.read(bundle([
        history([row]),request("GetEquipment",["fgDevices":[device]]),
        request("GetDailyTherapyData",[:],503),
        request("GetStreakDetails",["streakDetails":["currentStreakLength":5,"longestStreakLength":11]])]))
    #expect(data.incomplete)
    #expect(data.streak == 5)
    #expect(data.supplies.first?.due?.iso == "2026-04-01")
    #expect(data.device == "Example PAP")
    #expect(data.nights.first?.timeline == nil)
    let encoded = try JSONEncoder().encode(data)
    #expect(!String(decoding: encoded, as: UTF8.self).contains("DO-NOT-KEEP"))
    #expect(try JSONDecoder().decode(Archive.self, from: encoded) == data)
}

@Test func sampleIsolatedAndConsistent() throws {
    let sample = Archive.example()
    #expect(sample.isSample && sample.nights.count == 98)
    for n in sample.nights where n.minutes > 0 {
        #expect(n.intervals.reduce(0.0) { $0 + $1.duration } == Double(n.minutes * 60))
        #expect(n.pairs == n.intervals.count)
        #expect(n.score == [n.usagePoints,n.sealPoints,n.eventPoints,n.maskPoints].compactMap { $0 }.reduce(0,+))
    }
}

@Test func healthWindowFollowsLocalNoonAndMergesOverlaps() throws {
    let march = try #require(Day("2026-03-07"))
    let october = try #require(Day("2026-10-31"))
    let spring = try #require(SleepWindow(day: march, timeZone: "America/Los_Angeles"))
    let fall = try #require(SleepWindow(day: october, timeZone: "America/Los_Angeles"))
    #expect(spring.interval.duration == 23 * 3600)
    #expect(fall.interval.duration == 25 * 3600)
    let start = spring.interval.start
    let spans = spring.merged([
        DateInterval(start: start.addingTimeInterval(30),duration: 90),
        DateInterval(start: start.addingTimeInterval(-30),duration: 70),
        DateInterval(start: spring.interval.end.addingTimeInterval(-120),duration: 400),
        DateInterval(start: spring.interval.end,duration: 300)
    ])
    #expect(spans.map(\.duration) == [120,120])
}

@Test func monthGridAdaptsToLocaleAndLeapDays() throws {
    let leap = try #require(Day("2024-02-29"))
    let sunday = ReportMonth(containing: leap, firstWeekday: 1)
    let monday = ReportMonth(containing: leap, firstWeekday: 2)
    #expect(sunday.leading == 4)
    #expect(monday.leading == 3)
    #expect(sunday.cells == 35)
    #expect(sunday.day(at: 3) == nil)
    #expect(sunday.day(at: 4)?.iso == "2024-02-01")
    #expect(sunday.day(at: 32) == leap)
    #expect(sunday.day(at: 33) == nil)
    let sixRows = try #require(Day("2026-08-03"))
    let august = ReportMonth(containing: sixRows, firstWeekday: 1)
    #expect(august.cells == 42)
    #expect(august.day(at: 36)?.iso == "2026-08-31")
}

@Test func monthsSkipGapsButKeepRecordedZero() throws {
    let days = ["2026-02-28","2026-02-13","2025-12-02"].compactMap { Day($0) }
    let nights = days.map { Night(day: $0, minutes: 0) }
    #expect(ReportMonth.recordedMonths(in: nights).map(\.iso) == ["2025-12-01","2026-02-01"])
    #expect(ReportMonth.recordedMonths(in: []).isEmpty)
}

@Test func widgetUsesLatestRecordedDateAndOnlySharesThreeFields() throws {
    let sample = Archive.example()
    #expect(ScoreSnapshot(archive: sample) == nil)
    var source = try MyAirImport.read(bundle([history([row])]))
    let initial = try #require(ScoreSnapshot(archive: source))
    let data = try JSONEncoder().encode(initial)
    let fields = try JSONSerialization.jsonObject(with: data) as? Row
    #expect(Set(fields?.keys.map { $0 } ?? []) == ["score", "minutes", "day", "source", "partial"])
    #expect(try JSONDecoder().decode(ScoreSnapshot.self, from: data) == initial)
    #expect(initial.score == 91)
    let next = initial.day.advanced(1)
    source.nights.append(Night(day: next, minutes: 0))
    let latest = try #require(ScoreSnapshot(archive: source))
    #expect(latest.day == next)
    #expect(latest.minutes == 0)
    #expect(latest.score == nil)
    source.nights.removeAll()
    #expect(ScoreSnapshot(archive: source) == nil)
}

@Test func scoreStorageRevokesAndReplacesSnapshotsWithoutMixingNights() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let storage = ScoreStorage(directory: directory)
    try storage.remove()
    #expect(storage.load() == nil)
    var archive = try MyAirImport.read(bundle([history([row])]))
    let first = try #require(ScoreSnapshot(archive: archive))
    try storage.save(first)
    #expect(storage.load() == first)
    archive.nights.append(Night(day: first.day.advanced(1), minutes: 30))
    let second = try #require(ScoreSnapshot(archive: archive))
    try storage.save(second)
    #expect(storage.load() == second)
    try storage.remove()
    try storage.remove()
    #expect(storage.load() == nil)
    #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).isEmpty)
}

@Test func nightlyEncouragementTracksTheExactScoreBands() throws {
    let day = try #require(Day("2026-08-12"))
    for (range, band) in [(0...79, ScoreBand.encouragement), (80...89, .good),
                          (90...96, .great), (97...99, .excellent), (100...100, .perfect)] {
        for score in range {
            #expect(ScoreBand(score) == band)
            #expect(Night(day: day, minutes: 410, score: score).scoreMessage != nil)
        }
    }
    let examples = [79, 80, 90, 97, 100].compactMap { Night(day: day, minutes: 410, score: $0).scoreMessage }
    #expect(Set(examples).count == 5)
    #expect(Night(day: day, minutes: 100).scoreMessage == nil)
    #expect(Night(day: day, minutes: 0, score: 0).scoreMessage?.contains("No use") == true)
    #expect(Night(day: day, minutes: 0, score: 0, provisional: true).scoreMessage == nil)
    #expect(Night(day: day, minutes: 300, score: 80, provisional: true).scoreMessage == "Nice work so far!")
}

@Test func readingsCanTakePriorityOverCelebration() throws {
    var night = Night(day: try #require(Day("2026-08-12")), minutes: 445, score: 98, ahi: 5, leak: 23.99)
    let celebration = night.scoreMessage
    #expect(celebration?.contains("Excellent") == true)
    night.ahi = 5.01
    #expect(night.scoreMessage?.contains("events per hour") == true)
    night.leak = 24
    #expect(night.scoreMessage?.contains("mask seal and events") == true)
    night.ahi = nil
    #expect(night.scoreMessage?.contains("mask seal") == true)
    night.totalLeak = true
    #expect(night.scoreMessage == celebration)
}

@Test func importedMilestonesUseOriginalCopyAndKeepTheirDates() throws {
    let labels = ["First launch badge", "First night badge", "3-night usage badge", "5-night usage badge",
                  "7-night usage badge", "14-night usage badge", "21-night usage badge", "Unknown DO-NOT-KEEP"]
    let awards: [Row] = labels.enumerated().map { index, title in
        ["name": title, "description": "DO-NOT-KEEP description", "id": "DO-NOT-KEEP-\(index)",
         "imageUrl": "https://example.org/DO-NOT-KEEP", "earnedDate": "2026-03-07"]
    }
    let calendar = request("GetGoalCalendar", ["achievements": awards])
    let report = try MyAirImport.read(bundle([history([row]), calendar, calendar]))
    #expect(report.nights.first?.scoreSource == .myAir)
    #expect(report.awards.count == labels.count)
    #expect(Set(report.awards.map(\.name)).count == labels.count)
    #expect(report.awards.allSatisfy { $0.date?.iso == "2026-03-07" && !$0.detail.isEmpty })
    #expect(report.awards.contains { $0.milestone == .started })
    #expect(report.awards.contains { $0.milestone == .other })
    for count in [1, 3, 5, 7, 14, 21] {
        #expect(report.awards.contains { $0.milestone == .nights(count) })
    }
    let bytes = try JSONEncoder().encode(report)
    let serialized = String(decoding: bytes, as: UTF8.self)
    #expect(!serialized.contains("DO-NOT-KEEP"))
    #expect(labels.allSatisfy { !serialized.contains($0) })
    #expect(try JSONDecoder().decode(Archive.self, from: bytes) == report)
}

@Test func savedAchievementsAreRewordedBeforeDisplayAndSharing() throws {
    struct Legacy: Codable { let name: String; let detail: String; let date: Day? }
    let date = try #require(Day("2026-03-07"))
    let old = Legacy(name: "14-night usage badge", detail: "Never show this sentence.", date: date)
    let award = try JSONDecoder().decode(Award.self, from: JSONEncoder().encode(old))
    #expect(award.milestone == .nights(14))
    #expect(award.date == date)
    #expect(award.name != old.name && award.detail != old.detail)
    let shared = try JSONEncoder().encode(award)
    let olderClient = try JSONDecoder().decode(Legacy.self, from: shared)
    #expect(olderClient.name == award.name && olderClient.detail == award.detail && olderClient.date == date)
    #expect(Award.Milestone.recognize("500000-night usage badge") == .other)
    #expect(Award.Milestone.recognize("3-night unrelated") == .other)
}

@Test func olderReportLabelsAndNamespacedImportsStillMatch() throws {
    let file = try bundle([history([row])])
    let older = String(decoding: file, as: UTF8.self).replacingOccurrences(of: "myair.cloud", with: "example.myair.cloud")
    let archive = try Transfer.read(file)
    #expect(try Transfer.read(Data(older.utf8)) == archive)
    var library = MachineLibrary()
    try library.add(archive)
    let saved = String(decoding: try JSONEncoder().encode(library), as: UTF8.self)
    let legacy = saved.replacingOccurrences(of: "myAir report", with: "myAir via Example")
    var decoded = try MachineLibrary.decode(Data(legacy.utf8))
    #expect(decoded == library)
    try decoded.add(archive)
    #expect(decoded.machines.count == 1)
    let id = try #require(decoded.machines.first?.id)
    decoded.rename(id, to: "myAir via Home")
    #expect(try MachineLibrary.decode(JSONEncoder().encode(decoded)).machines.first?.name == "myAir via Home")
}
