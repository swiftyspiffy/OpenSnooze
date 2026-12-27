import Foundation
import Testing
@testable import TherapyCore

private func powerSample(_ second: Int, _ level: Int?, supply: String = "U", foreground: Bool = true) -> BedsidePower.Sample {
    .init(second: second, level: level, supply: supply, brightness: 12, thermal: 0, lowPower: false, tent: true,
          dim: true, awake: true, foreground: foreground, cpuMS: second * 4, peakMB: 110)
}

@Test func overnightPowerSurvivesRelaunchAndFitsFeedback() throws {
    var log = BedsidePower()
    for i in 0...720 { log.append(powerSample(i * 60, 100 - i / 15)) }
    #expect(log.summary.contains("4.0 points/hour"))
    #expect(log.report.contains("43200,52,U"))
    #expect(log.report.contains("0,100,U"))
    #expect(log.report.utf8.count <= 3900)
    #expect(try JSONDecoder().decode(BedsidePower.self, from: JSONEncoder().encode(log)) == log)
    var draft = FeedbackDraft(category: .other, context: .init(screen: .about),
                              app: .init(version: "1", build: "25", system: "iOS"), screens: [])
    draft.powerReport = log.report
    #expect(draft.canSend)
    #expect(draft.report.message == log.report)
    draft.wantsReply = true
    draft.email = "person@example.org"
    #expect(!draft.canSend)
    draft.message = "Test note"
    #expect(draft.report.message == "Test note\n\n" + log.report)
    draft.wantsReply = false
    draft.message = String(repeating: "e", count: 4900)
    #expect(!draft.canSend)
}

@Test func excludeChargingUnknownAndSuspendedPeriods() {
    var log = BedsidePower()
    for i in 0...30 { log.append(powerSample(i * 60, 85 - i / 10)) }
    log.append(powerSample(1860, 90, supply: "C"))
    log.append(powerSample(1920, 99, supply: "F"))
    log.append(powerSample(1980, nil))
    log.append(powerSample(2040, 95, foreground: false))
    log.append(powerSample(3600, 88))
    #expect(log.summary.contains("30 min • 3 points used • 6.0 points/hour"))
    #expect(log.summary.contains("gaps 1560s"))
    #expect(log.report.contains("1860,90,C"))
}

@Test func mixedScoresAndExportMetadata() throws {
    let day = try #require(Day("2025-01-01"))
    let a = Night(day: day, minutes: 400, score: 93, scoreName: "Imported score")
    let b = Night(day: day.advanced(1), minutes: 348, score: 88, ahi: 2.3, scoreName: "Estimated score",
                  noonAdjustment: .init(weightedRates: true))
    let report = Archive(source: "Local", created: .now, zone: "GMT", nights: [a,b])
    #expect(Measure.score.average([a,b]) == nil)
    #expect(Trend.summary(.score).average([a,b]) == nil)
    #expect(Measure.score.average([b]) == 88)
    let restored = try Transfer.read(Transfer.csv(report))
    #expect(restored.nights.last?.readingScope == .weightedNoon)
    #expect(restored.nights.last?.scoreSource == .estimated)
    let event = try #require(HomeEvent(archive: restored, fields: [.score]))
    #expect(event.score_source == .estimated && event.reading_scope == .weightedNoon)
    let time = try #require(HomeEvent(archive: restored, fields: [.usage]))
    #expect(time.score_source == nil && time.reading_scope == nil)
}

@Test func noSupportTimestampsInExportedLogs() throws {
    var draft = FeedbackDraft(category: .problem, context: .init(screen: .about),
                              app: .init(version: "1", build: "25", system: "iOS"), screens: [])
    draft.includeActivity = true
    draft.includeDeveloperLogs = true
    let stamp = "2026-12-22T23:58:00.000Z"
    let entry = DeveloperEntry(at: stamp, step: .feedback, detail: .succeeded, screen: nil, count: nil, elapsedMS: nil)
    let later = DeveloperEntry(at: "2026-12-23T00:03:00.000Z", step: .screen, detail: .ready, screen: .night, count: nil, elapsedMS: nil)
    let history = ActivityRecord(id: UUID(), date: try Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(stamp), kind: .started, route: nil)
    let feedback = ActivityRecord(id: UUID(), date: .now, kind: .feedback, route: nil)
    draft.attachLogs([feedback.diagnostic,history.diagnostic],[later,entry])
    #expect(draft.report.logs?.count == 1)
    #expect(draft.report.developerLogs?.count == 1)
    #expect(FeedbackDraft.elapsed(try #require(draft.report.developerLogs?.first?.at)) == "+00:05:00.000")
    #expect(!String(decoding: try JSONEncoder().encode(draft.report), as: UTF8.self).contains("2026-"))
}

@Test func sampleScoresFollowProductionFormula() throws {
    for night in Archive.example().nights where night.minutes > 0 {
        let points = try #require(AirSenseScore(minutes: night.minutes, leak: night.leak, ahi: night.ahi, pairs: night.pairs))
        #expect(night.score == points.total)
        #expect(night.sealPoints == points.seal && night.maskPoints == points.mask)
    }
}

@Test func clearSharingKeepsDestinationButInvalidatesQueue() {
    var home = HomeSettings(address: "https://example.org/api/webhook/demo", sendNights: true, sendStart: true, sendEnd: true,
                            sendLive: true, sendConnection: true, revision: UUID())
    let original = home
    home.disableSharing()
    #expect(home.revision != original.revision)
    #expect(home.address == original.address && home.channel == original.channel)
    #expect(!home.sendNights && !home.sendStart && !home.sendEnd && home.sendLive == false && home.sendConnection == false)
}

@Test func openSnoozeEstimatesHaveTheirOwnAttribution() throws {
    let day = try #require(Day("2026-03-07"))
    let saved = Night(day: day, minutes: 348, score: 88, scoreName: "Estimated score")
    let archive = Archive(source: AirSenseSummary.source, created: .now, zone: "GMT", nights: [saved])
    let restored = try Transfer.read(Transfer.csv(archive))
    #expect(ScoreSnapshot(archive: restored)?.source?.label == "OpenSnooze estimate")
    #expect(restored.nights.first?.scoreSource == .estimated)
    #expect(ScoreSource.myAir.label != ScoreSource.estimated.label)
    #expect(ChartGuide(trend: .summary(.usage), archive: archive, nights: [saved])?.title.contains("OpenSnooze") == true)
    #expect(Archive.example().nights.allSatisfy { $0.scoreSource == .estimated })
}
