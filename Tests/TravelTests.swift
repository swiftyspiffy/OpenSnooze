import Foundation
import Testing
@testable import TherapyCore

private let date = Day("2026-12-20")!

private func microNight(minutes: Int = 360, ahi: Double? = 2, sessions: Double = 1, leak: Double? = 40) -> Night {
    Night(day: date, minutes: minutes, ahi: ahi, leak: leak, metrics: [
        Reading(name: "Sessions", value: sessions, unit: "")
    ], totalLeak: true)
}

private func travelReport(_ night: Night) -> Archive {
    Archive(source: TranscendLog.source, created: date.value, zone: "GMT", nights: [night])
}

@Test func microScoresScaleTheSameThreeComponentsAndIgnoreTotalLeak() throws {
    let night = microNight()
    let score = try #require(TranscendLog.Score(night))
    #expect(score.usage == 60 && score.events == 5 && score.sessions == 5)
    #expect(score.points == 70 && score.total == 88)
    #expect(TranscendLog.Score(microNight(minutes: 420, leak: 185))?.total == 100)
    #expect(TranscendLog.Score(microNight(minutes: 420, leak: nil))?.total == 100)
    #expect(TranscendLog.Score(microNight(minutes: 59, ahi: 19, sessions: 6))?.total == 0)
    for count in 1...7 {
        for rate in [0.0, 7, 10, 13, 16, 19] {
            let air = try #require(AirSenseScore(minutes: 406, leak: 0, ahi: rate, pairs: count))
            let micro = try #require(TranscendLog.Score(microNight(minutes: 406, ahi: rate, sessions: Double(count))))
            #expect(air.usage == micro.usage && air.events == micro.events && air.mask == micro.sessions)
        }
    }
}

@Test func microScoringPreservesImportedScoresAndRejectsMissingOrPartialInputs() throws {
    var imported = microNight()
    imported.score = 17
    imported.scoreName = "Imported score"
    var unfinished = microNight()
    unfinished.provisional = true
    var missing = microNight()
    missing.metrics = nil
    for night in [imported, unfinished, missing, microNight(minutes: 0), microNight(ahi: nil),
                  microNight(sessions: 0), microNight(sessions: 1.5)] {
        #expect(try Transfer.validated(travelReport(night)).nights.first == night)
    }
    var other = travelReport(microNight())
    other.source = "All machines"
    #expect(try Transfer.validated(other).nights.first?.score == nil)
    var partial = travelReport(microNight())
    partial.incomplete = true
    #expect(try Transfer.validated(partial).nights.first?.score == nil)
}

@Test func savedMicroNightsGainAScoreWithoutChangingReportProvenance() throws {
    let old = travelReport(microNight())
    let book = try MachineLibrary.decode(JSONEncoder().encode(old))
    let report = try #require(book.current)
    let night = try #require(report.nights.first)
    #expect(night.score == 88 && night.scoreSource == .micro)
    #expect(night.sealPoints == nil && night.maskPoints == nil && night.pairs == nil)
    #expect(night.usagePoints == 60 && night.eventPoints == 5)
    #expect(night.scoreGuidance == nil && Trend.totalLeak.value(night) == 40)
    #expect(try Transfer.read(Transfer.backup(report)).nights == report.nights)
    let csv = try #require(Transfer.read(Transfer.csv(report)).nights.first)
    #expect(csv.score == 88 && csv.scoreSource == .micro && csv.totalLeak == true)
    #expect(ScoreSnapshot(archive: old)?.matchesSavedReport(report) == true)
    #expect(ScoreSnapshot(archive: report)?.source == .micro)
    let air = Night(day: date.advanced(-1), minutes: 300, score: 82, scoreName: AirSenseScore.label)
    #expect(Measure.score.average([air, night]) == nil)
    #expect(Trend.summary(.score).comparison(night, relativeTo: air) == nil)
}

@Test func idleHomeSyncAndHistoryFilterDoNotDisplaceTheMostRecentlyUsedMachine() throws {
    var book = MachineLibrary()
    let home = Archive(source: AirSenseSummary.source, created: date.advanced(2).value, zone: "GMT", nights: [
        Night(day: date.advanced(-1), minutes: 470), Night(day: date.advanced(1), minutes: 0),
        Night(day: date.advanced(2), minutes: 0, provisional: true)
    ])
    try book.add(home, pairing: UUID())
    try book.add(travelReport(microNight()))
    let air = book.machines[0].id, micro = book.machines[1].id
    book.selected = air
    let check = MissingReports(book)
    #expect(check.lastUsed == micro)
    #expect(check.recorded(for: micro) == [date.advanced(-1), date])
    #expect(check.recorded(for: air) == [date.advanced(-1), date, date.advanced(1)])
    var rule = AlertRule(.missing)
    rule.weekdays = [2, 3]
    let due = rule.missingDates(book.current, now: date.value, calendar: Day.calendar, recorded: check.recorded(for: micro))
    #expect(due.map(\.expected) == [date.advanced(1)])
    #expect(book.selected == air)
    book.remove(micro)
    #expect(MissingReports(book).lastUsed == air)
    book.remove(air)
    #expect(MissingReports(book).lastUsed == nil)
}

@Test func laterTimedSessionWinsOnASharedReportingDay() throws {
    func night(_ offset: Int, _ minutes: Int) -> Night {
        let start = date.value.addingTimeInterval(Double(offset) * 60)
        return Night(day: date, minutes: minutes, timeline: [
            .init(kind: .therapyStart, time: start),
            .init(kind: .therapyStop, time: start.addingTimeInterval(Double(minutes) * 60))
        ])
    }
    var book = MachineLibrary()
    try book.add(travelReport(night(530, 60)))
    try book.add(Archive(source: AirSenseSummary.source, created: date.value, zone: "GMT", nights: [night(0, 420)]))
    #expect(MissingReports(book).lastUsed == book.machines.first?.id)
}

@Test func homeRadiusFallsBackNearBoundaryAndIsDeletedWithEitherMachine() throws {
    var book = MachineLibrary()
    try book.add(Archive(source: AirSenseSummary.source, created: date.value, zone: "GMT", nights: [Night(day: date, minutes: 230)]))
    try book.add(travelReport(microNight()))
    let area = MachineArea(home: book.machines[0].id, travel: book.machines[1].id, latitude: 0, longitude: 0, meters: 5000)
    #expect(area.valid(in: book))
    #expect(area.machine(distance: 1000, accuracy: 250) == area.home)
    #expect(area.machine(distance: 5300, accuracy: 100) == area.travel)
    #expect(area.machine(distance: 5050, accuracy: 100) == nil)
    #expect(area.machine(distance: 4950, accuracy: 100) == nil)
    #expect(area.machine(distance: 5000, accuracy: 0) == area.home)
    #expect(area.machine(distance: .nan, accuracy: 100) == nil)
    #expect(area.machine(distance: 100, accuracy: -1) == nil)
    let older = try JSONDecoder().decode(Notebook.self, from: Data(#"{"entries":[],"supplies":[]}"#.utf8))
    #expect(older.machineArea == nil)
    for id in [area.home, area.travel] {
        var local = Notebook(machineArea: area)
        local.removeMachines([UUID()])
        #expect(local.machineArea == area)
        local.removeMachines([id])
        #expect(local.machineArea == nil)
    }
    book.remove(area.home)
    #expect(!area.valid(in: book))
}
