import Foundation
import Testing
@testable import TherapyCore

private func timestamp(_ iso: String) throws -> Date {
    try Date(iso, strategy: .iso8601)
}

private func report(_ nights: [Night], sample: Bool = false) throws -> Archive {
    Archive(source: "HMS-CPAP", created: try timestamp("2026-12-21T07:10:00Z"), zone: "GMT",
            nights: nights, isSample: sample)
}

@Test func notificationSettingsRoundTripAndPreserveExistingKeys() throws {
    #expect(AlertEvent.started.key == "notify.started")
    #expect(AlertEvent.stopped.key == "notify.stopped")
    #expect(AlertEvent.imported.key == "notify.imported")
    var rule = AlertRule(.summary)
    rule.message = "Good morning!"
    rule.fields = [.ahi, .mask]
    rule.sound = false
    rule.timing = .saved
    rule.weekdays = [3,6]
    rule.delay = 85
    let restored = try JSONDecoder().decode(AlertRule.self, from: JSONEncoder().encode(rule))
    #expect(restored == rule)
    #expect(restored.valid)
    rule.weekdays.removeAll()
    #expect(!rule.valid)
    rule.weekdays = [0,9]
    #expect(!rule.valid)
    for event in AlertEvent.allCases {
        let preset = AlertRule(event)
        #expect(preset.valid)
        #expect(!preset.text().body.isEmpty)
    }
}

@Test func summaryOnTuesdayAndFridayUsesNewDatesOnly() throws {
    let monday = try timestamp("2026-12-21T07:00:00Z")
    let tuesday = try timestamp("2026-12-22T08:00:00Z")
    let friday = try timestamp("2026-12-25T08:00:00Z")
    let day = Day(local: monday, zone: .gmt)
    let archive = try report([Night(day: day.advanced(-1), minutes: 438),
                              Night(day: day, minutes: 0, provisional: true)])
    var rule = AlertRule(.summary)
    rule.fields = [.duration, .ahi, .leak]
    rule.weekdays = [3, 6]
    #expect(rule.clockDates(after: monday, calendar: Day.calendar).first == tuesday)
    #expect(rule.clockDates(after: tuesday, calendar: Day.calendar).first == friday)
    let scheduled = rule.clockSummaries(archive, now: monday, calendar: Day.calendar)
    #expect(scheduled.map(\.date) == [tuesday])
    #expect(scheduled.first?.text.body.contains("7h 18m") == true)
    #expect(rule.clockSummaries(archive, now: tuesday, calendar: Day.calendar).isEmpty)
    #expect(rule.clockSummaries(nil, now: monday, calendar: Day.calendar).isEmpty)
    let sample = try report(archive.nights, sample: true)
    #expect(rule.clockSummaries(sample, now: monday, calendar: Day.calendar).isEmpty)
    rule.timing = .saved
    #expect(rule.clockSummaries(archive, now: monday, calendar: Day.calendar).isEmpty)
}

@Test func summaryDelayUsesElapsedMinutesAndDeliveryWeekday() throws {
    let late = try timestamp("2026-12-21T23:15:00Z")
    var rule = AlertRule(.summary)
    rule.timing = .saved
    rule.delay = 90
    rule.weekdays = [2]
    #expect(rule.afterEvent(at: late, calendar: Day.calendar) == nil)
    rule.fields = [.duration, .ahi, .leak]
    rule.weekdays = [3, 6]
    #expect(rule.afterEvent(at: late, calendar: Day.calendar) == late.addingTimeInterval(5400))
    rule.timing = .ended
    rule.delay = 0
    rule.weekdays = [2]
    #expect(rule.afterEvent(at: late, calendar: Day.calendar) == late)
    rule.delay = 1440
    #expect(rule.afterEvent(at: late, calendar: Day.calendar) == nil)
}

@Test func alertClockFollowsLocalTimeAcrossDST() throws {
    var cal = Day.calendar
    cal.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    var rule = AlertRule(.summary)
    rule.weekdays = [1]
    let before = try timestamp("2026-03-07T16:00:00Z")
    let expected = try timestamp("2026-03-08T15:00:00Z")
    #expect(rule.clockDates(after: before, calendar: cal).first == expected)
    rule.minute = 150
    let skipped = try #require(rule.clockDates(after: before, calendar: cal).first)
    #expect(cal.component(.hour, from: skipped) == 3)
    #expect(cal.component(.day, from: skipped) == 8)
    rule.minute = 90
    let autumn = try timestamp("2026-11-01T07:00:00Z")
    let first = try #require(rule.clockDates(after: autumn, calendar: cal).first)
    let next = try #require(rule.clockDates(after: first, calendar: cal).first)
    #expect(cal.component(.day, from: next) == 8)
}

@Test func recapUsesRecordedNightsAndSkipsMissingAndMixedValues() throws {
    let now = try timestamp("2026-12-21T07:00:00Z")
    let monday = Day(local: now, zone: .gmt)
    let archive = try report([
        Night(day: monday.advanced(-8), minutes: 40, ahi: 42),
        Night(day: monday.advanced(-7), minutes: 420, ahi: 2, leak: 30, totalLeak: true),
        Night(day: monday.advanced(-2), minutes: 480, leak: 4),
        Night(day: monday.advanced(-1), minutes: 540, ahi: 4, provisional: true),
        Night(day: monday, minutes: 30, ahi: 27)
    ])
    var rule = AlertRule(.weekly)
    rule.fields = [.duration, .ahi, .leak]
    let plan = rule.clockSummaries(archive, now: now, calendar: Day.calendar)
    #expect(plan.map(\.date) == [now.addingTimeInterval(3600)])
    let body = try #require(plan.first?.text.body)
    #expect(body.contains("3 nights"))
    #expect(body.contains("partial"))
    #expect(body.contains("Usage 8h 0m"))
    #expect(body.contains("AHI 3"))
    #expect(!body.contains("L/min"))
    let later = now.addingTimeInterval(8 * 86400)
    #expect(rule.clockSummaries(archive, now: later, calendar: Day.calendar).isEmpty)
}

@Test func recapPreparesSeparateWindowsForEverySelectedDay() throws {
    let monday = try timestamp("2026-12-21T07:00:00Z")
    let day = Day(local: monday, zone: .gmt)
    let archive = try report([Night(day: day.advanced(-5), minutes: 300),
                              Night(day: day.advanced(-1), minutes: 420)])
    var rule = AlertRule(.weekly)
    rule.fields = [.duration, .ahi, .leak]
    rule.weekdays = [3, 6]
    let plan = rule.clockSummaries(archive, now: monday, calendar: Day.calendar)
    #expect(plan.map { Day.calendar.component(.weekday, from: $0.date) } == [3, 6])
    #expect(plan.first?.text.body.contains("6h 0m") == true)
    #expect(plan.last?.text.body.contains("7h 0m") == true)
    #expect(rule.clockSummaries(try report(archive.nights, sample: true), now: monday, calendar: Day.calendar).isEmpty)
}

@Test func privateSummaryAndMissingFieldsNeverExposeUnselectedDetails() throws {
    let day = try #require(Day("2026-12-20"))
    let night = Night(day: day, minutes: 460, score: 91, leak: 13, pairs: 1, totalLeak: true)
    var rule = AlertRule(.summary)
    rule.title = " Morning check "
    rule.message = "Welcome back!"
    rule.fields = [.ahi, .leak]
    let shown = rule.text(nights: [night])
    #expect(shown.title == "Morning check")
    #expect(shown.body.contains(day.label))
    #expect(shown.body.contains("Total leak 13 L/min"))
    #expect(!shown.body.contains("AHI"))
    #expect(!shown.body.contains("Usage"))
    rule.fields = [.score, .mask]
    #expect(rule.text(nights: [night]).body.contains("myAir score 91 · Mask on/off 1"))
    rule.fields = []
    #expect(rule.text(nights: [night]).body == "Welcome back!")
    rule.message = ""
    #expect(!rule.text(nights: [night]).body.contains(day.label))
}

@Test func sessionStopWaitsForANewMatchingReport() throws {
    let ended = try timestamp("2026-12-21T07:00:00Z")
    let day = Day(local: ended, zone: .gmt)
    let archive = try report([Night(day: day.advanced(-1), minutes: 380)])
    #expect(AlertRule.wakeNight(nil, source: archive.source, ended: ended) == nil)
    #expect(AlertRule.wakeNight(archive, source: "Other", ended: ended) == nil)
    #expect(AlertRule.wakeNight(archive, source: archive.source, ended: ended)?.minutes == 380)
    #expect(AlertRule.wakeNight(archive, source: archive.source, ended: ended.addingTimeInterval(3600)) == nil)
    let old = try report([Night(day: day.advanced(-2), minutes: 470)])
    #expect(AlertRule.wakeNight(old, source: old.source, ended: ended) == nil)
}

@Test func wakeSummaryHonorsCustomCopyAndPrivacyWhileWaiting() throws {
    let day = try #require(Day("2025-01-01"))
    let night = Night(day: day, minutes: 348, score: 88, ahi: 2.3, leak: 7.2, pairs: 1)
    var rule = AlertRule(.summary)
    rule.timing = .ended
    rule.fields = [.duration, .ahi, .leak]
    rule.title = "Morning check"
    rule.message = "Enjoy your day!"
    let waiting = rule.text(observedMinutes: 348)
    #expect(waiting.title == rule.title)
    #expect(waiting.body.contains(rule.message))
    #expect(waiting.body.contains("Tracked 5h 48m"))
    #expect(!waiting.body.contains("Save your report"))
    rule.fields = [.mask]
    #expect(!rule.text(observedMinutes: 348).body.contains("48m"))
    let text = rule.text(nights: [night])
    #expect(text.body == "Enjoy your day!\nMask on/off 1")
    rule.fields = []
    #expect(rule.text(nights: [night], observedMinutes: 348).body == rule.message)
}

@Test func wakeReadRequiresAnEligibleScheduleAndSelectedDetails() throws {
    let now = try timestamp("2025-01-02T20:18:00Z")
    let end = SessionEnd(start: now.addingTimeInterval(-348 * 60), stop: now)
    var rule = AlertRule(.summary)
    #expect(!rule.wantsReadings(at: now, end: end))
    rule.fields = [.duration]
    rule.timing = .ended
    #expect(rule.wantsReadings(at: now, end: end))
    rule.wakeWindow = WakeWindow(from: 0, until: 1440, minimumMinutes: 420)
    #expect(!rule.wantsReadings(at: now, end: end))
    rule.wakeWindow?.minimumMinutes = 180
    #expect(rule.wantsReadings(at: now, end: end))
    rule.weekdays.remove(Calendar.current.component(.weekday, from: now.addingTimeInterval(1800)))
    #expect(!rule.wantsReadings(at: now, end: end))
    rule.weekdays = Set(1...7)
    rule.fields.removeAll()
    #expect(!rule.wantsReadings(at: now, end: end))
}

@Test func newSummariesKeepResultsPrivateUntilSelected() throws {
    let day = try #require(Day("2026-12-22"))
    let night = Night(day: day, minutes: 435, score: 97, ahi: 0.8, scoreName: "Estimated score")
    for event in [AlertEvent.summary, .weekly] {
        var rule = AlertRule(event)
        #expect(rule.fields.isEmpty)
        #expect(rule.text(nights: [night]).body == "Check your report in OpenSnooze.")
        rule.fields = [.score]
        let restored = try JSONDecoder().decode(AlertRule.self, from: JSONEncoder().encode(rule))
        #expect(restored.text(nights: [night]).body.contains("OpenSnooze estimate 97"))
        var other = night
        other.scoreName = "CpapDash index"
        #expect(AlertField.score.detail([night, other]) == nil)
    }
}

@Test func notificationDestinationsKeepReportDatesAndResolveRestockIDs() throws {
    let monday = try timestamp("2026-12-21T07:00:00Z")
    let day = Day(local: monday, zone: .gmt)
    let archive = try report([Night(day: day.advanced(-3), minutes: 410)])
    let weekly = AlertRule(.weekly).clockSummaries(archive, now: monday, calendar: Day.calendar)
    #expect(weekly.first?.through == day.advanced(-1))
    let id = UUID()
    let targets: [ReportDestination] = [.night(day, machine: id), .session(ended: monday, machine: nil), .week(day, machine: nil)]
    for target in targets {
        let data = try PropertyListEncoder().encode(target)
        #expect(ReportDestination.resolve(identifier: "schedule.test.3", data: data) == target)
    }
    #expect(ReportDestination.resolve(identifier: "stock-\(id)", data: nil) == .part(id))
    #expect(ReportDestination.resolve(identifier: "stock-invalid", data: nil) == nil)
    #expect(ReportDestination.resolve(identifier: "test", data: Data()) == nil)
}

@Test func tappingOnlyTheRealSessionStartOpensBedside() throws {
    let report = ReportDestination.part(UUID())
    let data = try PropertyListEncoder().encode(report)
    #expect(AlertDestination.resolve(identifier: "notify.started", data: nil, opened: true) == .bedside)
    #expect(AlertDestination.resolve(identifier: "notify.started", data: nil, opened: false) == nil)
    for id in ["notify.test", "notify.stopped", "notify.started.test", "notify.bedtime", "notify.imported"] {
        #expect(AlertDestination.resolve(identifier: id, data: nil, opened: true) == nil)
    }
    #expect(AlertDestination.resolve(identifier: "notify.missing.1", data: nil, opened: true) == .missing)
    #expect(AlertDestination.resolve(identifier: "schedule.1", data: data, opened: true) == .report(report))
}
