import Foundation
import Testing
@testable import TherapyCore

private let start = Day("2026-01-01")!

private func report(_ nights: [Night], device: String = "Home") -> Archive {
    Archive(source: device, created: Date(), zone: "America/Los_Angeles", nights: nights, device: device)
}

@Test func dashboardRemembersPinsHiddenItemsAndReadingOrder() throws {
    var layout = DashboardLayout()
    layout.order.swapAt(1, 2)
    layout.hide(.events)
    layout.pin(.mask)
    layout.hide(.score)
    layout.pin(.score)
    let saved = DashboardLayout.load(try JSONEncoder().encode(layout))
    #expect(saved == layout)
    #expect(saved.visible.prefix(4) == [.score, .mask, .seal, .usage])
    let groups = saved.groups(for: Night(day: start, minutes: 50), sample: true)
    #expect(groups == [[.score], [.mask, .seal, .usage], [.timeline], [.milestones]])
    #expect(!saved.visible.contains(.events))
    #expect(!saved.hidden.contains(.score))
}

@Test func dashboardAlwaysKeepsAnAvailableCard() throws {
    var layout = DashboardLayout()
    for item in NightCard.allCases where item != .sleep && item != .signals && item != .details {
        layout.hide(item)
    }
    let groups = layout.groups(for: Night(day: start, minutes: 0), sample: true)
    #expect(groups == [[.milestones]])
    #expect(!layout.canHide(.milestones))
    #expect(DashboardLayout.load(Data([0])) == DashboardLayout())
    layout.order.append(.score)
    #expect(DashboardLayout.load(try JSONEncoder().encode(layout)) == DashboardLayout())
}

@Test func milestonesUseCompletedNightsAndRememberPastRuns() {
    var nights = (0..<7).map { Night(day: start.advanced($0), minutes: 480) }
    nights += [Night(day: start.advanced(7), minutes: 0), Night(day: start.advanced(8), minutes: 360),
               Night(day: start.advanced(9), minutes: 480, score: 100, provisional: true)]
    let badges = Milestones(archive: report(nights))
    #expect(badges.nights == 8)
    #expect(badges.longest == 7)
    #expect(badges.earned[.week] == start.advanced(6))
    #expect(badges.earned[.perfect] == nil)
    #expect(badges.latest == start.advanced(8))
    #expect(badges.recognition(nights[9]) == nil)
}

@Test func milestonesRespectThresholdsAndGaps() {
    let nights = (0..<100).map { Night(day: start.advanced($0 * 2), minutes: 300) }
    let badges = Milestones(archive: report(nights))
    #expect(badges.earned[.first] == start)
    #expect(badges.earned[.hours] == nights[19].day)
    #expect(badges.earned[.month] == nights[29].day)
    #expect(badges.earned[.hundred] == nights[99].day)
    #expect(badges.earned[.week] == nil)
}

@Test func travelBadgeUsesRealMachineEvenWhenItsReportIsShorter() throws {
    var book = MachineLibrary()
    try book.add(report([Night(day: start, minutes: 390)]))
    try book.add(report([Night(day: start, minutes: 70)], device: "Transcend Micro"))
    let combined = try #require(book.current)
    let all = Milestones(archive: combined, book: book)
    #expect(all.earned[.travel] == start)
    #expect(all.minutes == 390)
    #expect(all.nights == 1)
    book.selected = book.machines.first?.id
    let home = try #require(book.current)
    #expect(Milestones(archive: home, book: book).earned[.travel] == nil)
    let mini = report([Night(day: start, minutes: 230)], device: AirMiniDashboard.device)
    #expect(Milestones(archive: mini).earned[.travel] == start)
}

@Test func bestScoresOnlyCompareEquivalentReports() {
    let nights = [
        Night(day: start, minutes: 230, score: 80),
        Night(day: start.advanced(1), minutes: 290, score: 80),
        Night(day: start.advanced(2), minutes: 340, score: 96, scoreName: "Estimated"),
        Night(day: start.advanced(3), minutes: 250, score: 85)
    ]
    let badges = Milestones(archive: report(nights))
    #expect(badges.records == [nights[3].day])
    #expect(!badges.celebrate(nights[0], today: start))
    #expect(!badges.celebrate(nights[3], today: start.advanced(2)))
    #expect(badges.celebrate(nights[3], today: start.advanced(4)))
    #expect(!badges.celebrate(nights[3], today: start.advanced(5)))
}

@Test func calendarFitsAResizableWindowWithoutCrowdingTheReport() throws {
    for width: CGFloat in [1024, 1080, 1194, 1366, 1920] {
        let size = CGSize(width: width, height: 600)
        let rail = try #require(ReportLayout.calendarWidth(in: size, largeText: false))
        #expect(rail >= 7 * 44 + 24)
        #expect(rail <= 390)
        let report = ReportLayout(size: CGSize(width: width - rail - 1, height: size.height), compactColumns: true)
        #expect(report.mode == .columns)
        #expect(report.first.width >= 340)
    }
    #expect(ReportLayout.calendarWidth(in: CGSize(width: 1023, height: 700), largeText: false) == nil)
}

@Test func dashboardAdaptsToPadWindowsAndAccessibility() throws {
    let wide = CGSize(width: 1194, height: 758)
    let rail = try #require(ReportLayout.calendarWidth(in: wide, largeText: false))
    #expect(rail >= 7 * 44)
    let report = ReportLayout(size: CGSize(width: wide.width - rail - 1, height: wide.height))
    #expect(report.mode == .columns)
    #expect(report.first.width >= 340)
    #expect(ReportLayout.calendarWidth(in: wide, largeText: true) == nil)
    #expect(ReportLayout.calendarWidth(in: CGSize(width: 820, height: 1024), largeText: false) == nil)
    #expect(ReportLayout.calendarWidth(in: CGSize(width: 1100, height: 375), largeText: false) == nil)
    #expect(ReportLayout(size: wide, singlePage: true).mode == .continuous)
    let history = ReportLayout(size: wide, wideChart: true)
    let secondary = try #require(history.second)
    #expect(history.first.width > secondary.width)
    #expect(secondary.width >= 370)
    let fold = ReportLayout.Division(frame: CGRect(x: 520, y: 0, width: 10, height: 758),
                                    before: 8, after: 8, active: true)
    let folded = ReportLayout(size: wide, division: fold, singlePage: true, wideChart: true)
    #expect(folded.first.maxX == 512)
    #expect(folded.second?.minX == 538)
}

@Test func dashboardKeepsPinnedTilesWithScoreAndProtectsGuidance() {
    var layout = DashboardLayout()
    layout.pin(.usage)
    let night = Night(day: start, minutes: 440, score: 95, ahi: 8)
    let groups = layout.groups(for: night, sample: false)
    #expect(DashboardLayout.splitIndex(groups) == 3)
    #expect(DashboardLayout.splitIndex([[.score]]) == 1)
    let collection = Milestones(archive: report([night]))
    #expect(collection.earned[.first] == start)
    #expect(collection.recognition(night) == nil)
    #expect(!collection.celebrate(night, today: start))
    #expect(night.scoreMessage == night.scoreGuidance)
}
