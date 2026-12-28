import Foundation
import Testing
@testable import TherapyCore

private let day = Day("2026-12-11")!
private func history(_ nights: [Night]) -> Archive {
    Archive(source: AirSenseSummary.source, created: day.value.addingTimeInterval(86400), zone: "GMT", nights: nights)
}

@Test func previousUseSkipsMissingDatesAndZeroUsage() {
    let prior = Night(day: day.advanced(-4), minutes: 401, score: 90, ahi: 2.5, leak: 11, pairs: 3)
    let now = Night(day: day, minutes: 396, score: 94, ahi: 1.5, leak: 8, pairs: 3)
    let archive = history([prior, Night(day: day.advanced(-1), minutes: 0), now])
    let previous = archive.previousUse(before: now)
    #expect(previous == prior)
    #expect(archive.previousUse(before: prior) == nil)
    #expect(Trend.summary(.usage).difference(now, from: previous) == "−5 min")
    #expect(Trend.summary(.score).difference(now, from: previous) == "+4 pts")
    #expect(Trend.summary(.events).difference(now, from: previous) == "−1 /h")
    #expect(Trend.summary(.mask).difference(now, from: previous) == "No change")
    #expect(Trend.summary(.leak).difference(now, from: previous) == "−3 L/min")
    var other = prior
    other.totalLeak = true
    other.scoreName = "Other score"
    other.ahi = nil
    #expect(Trend.summary(.events).difference(now, from: other) == nil)
    #expect(Trend.summary(.score).difference(now, from: other) == nil)
    #expect(Trend.summary(.leak).difference(now, from: other) == nil)
    #expect(Trend.totalLeak.difference(now, from: other) == nil)
}

@Test func guidesSeparateManufacturerThresholdsFromPersonalAverages() {
    let nights = [Night(day: day, minutes: 380, ahi: 1.5, leak: 8.4, pairs: 2)]
    var report = history(nights)
    func guide(_ trend: Trend) -> ChartGuide? {
        ChartGuide(trend: trend, archive: report, nights: report.nights)
    }
    #expect(guide(.summary(.usage))?.lines == [420])
    #expect(guide(.summary(.events))?.lines == [5])
    #expect(guide(.summary(.leak))?.lines == [24, 36])
    #expect(guide(.summary(.mask))?.lines == [2])
    let ahi = guide(.summary(.events))
    #expect(ahi?.explanation == nil)
    #expect(ahi?.comparison(for: 1.5)?.contains("below") == true)
    #expect(ahi?.comparison(for: 4.99)?.contains("on the reference") == true)
    #expect(ahi?.comparison(for: 5.1)?.contains("above") == true)
    #expect(ahi?.comparison(for: nil) == nil)
    let leak = guide(.summary(.leak))
    #expect(leak?.comparison(for: 8.4)?.contains("below both") == true)
    #expect(leak?.comparison(for: 24)?.contains("below the full-face") == true)
    #expect(leak?.comparison(for: 36)?.contains("at or above both") == true)
    #expect(guide(.totalLeak) == nil)
    report.source = "Imported CSV"
    #expect(guide(.summary(.leak)) == nil)
    report.nights[0].totalLeak = true
    report.nights.append(Night(day: day.advanced(1), minutes: 240, leak: 12, totalLeak: true))
    #expect(guide(.totalLeak)?.lines == [10.2])
    #expect(guide(.totalLeak)?.explanation == nil)
    #expect(guide(.totalLeak)?.comparison(for: 8.4) == nil)
    #expect(guide(.summary(.leak)) == nil)
    #expect(guide(.summary(.usage))?.lines == [310])
    #expect(guide(.summary(.usage))?.explanation == nil)
    #expect(guide(.summary(.mask)) == nil)
}

private func sessionNight() -> Night {
    // Two sessions with a gap straddling midnight.
    let start = day.value.addingTimeInterval(10 * 3600 + 1800)
    return Night(day: day, minutes: 150, timeline: [
        Moment(kind: .maskOn, time: start),
        Moment(kind: .maskOff, time: start.addingTimeInterval(3600)),
        Moment(kind: .maskOn, time: start.addingTimeInterval(10800)),
        Moment(kind: .maskOff, time: start.addingTimeInterval(16200))
    ])
}

@Test func hourlyTherapyUsesRealSessionsAndKeepsGaps() {
    let night = sessionNight()
    #expect(night.therapyHours(zone: "GMT").map(\.minutes) == [30, 30, 0, 30, 60])
    let local = night.therapyHours(zone: "GMT", displayZone: TimeZone(identifier: "Asia/Kolkata"))
    #expect(local.map(\.minutes) == [60, 0, 0, 60, 30])
    #expect(local.first?.start == night.intervals.first?.start)
    #expect(night.therapyHours(zone: "Invalid").isEmpty)
    #expect(Night(day: day, minutes: 60).therapyHours(zone: "GMT").isEmpty)
    let fall = Day("2026-10-31")!
    let window = SleepWindow(day: fall, timeZone: "America/Los_Angeles")!
    let long = Night(day: fall, minutes: 1500, timeline: [
        .init(kind: .maskOn, time: window.interval.start), .init(kind: .maskOff, time: window.interval.end)
    ])
    let hours = long.therapyHours(zone: "America/Los_Angeles")
    #expect(hours.count == 25 && hours.allSatisfy { $0.minutes == 60 })
}

@Test func sampledGraphsStayWithTheirPairingAndSurviveLaterSummaries() throws {
    let paired = UUID()
    var graph = AirSenseGraph()
    let night = sessionNight()
    let start = night.intervals[0].start
    for seconds in [-120, 0, 5, 60, 3600, 5000, 10800, 16200] {
        let reading = try #require(LiveReadings([["MaskPressure-100hz": [6.4], "Leak-50hz": [0.2]]],
                                                now: start.addingTimeInterval(Double(seconds))))
        graph.record(reading, for: paired)
    }
    var report = history([night])
    graph.attach(to: &report, for: UUID())
    #expect(report.nights[0].traces == nil)
    graph.attach(to: &report, for: paired)
    let series = try #require(report.nights[0].traces)
    #expect(series.map(\.name) == ["Mask pressure", "Leak"])
    #expect(series[0].segments.map(\.count) == [2, 1])
    #expect(series[1].points.map(\.value) == [12, 12, 12])
    var book = MachineLibrary()
    try book.add(report, pairing: paired)
    var later = history([night])
    later.created = later.created.addingTimeInterval(60)
    later.nights[0].provisional = false
    try book.add(later, pairing: paired)
    #expect(book.current?.nights.first?.traces == series)
    try book.add(report, pairing: paired)
    #expect(book.current?.nights.first?.traces == series)
    var other = history([night])
    let next = UUID()
    graph.record(try #require(LiveReadings([["RespiratoryRate": [15]]], now: start)), for: next)
    graph.attach(to: &other, for: next)
    #expect(other.nights.first?.traces?.map(\.name) == ["Breathing rate"])
}
