import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Testing
@testable import TherapyCore

@Test func coverAndNarrowWindowsUseOneReadingOrder() {
    let size = CGSize(width: 375, height: 718)
    let cover = ReportLayout(size: size)
    #expect(cover.mode == .continuous)
    #expect(cover.second == nil)
    #expect(cover.first == CGRect(origin: .zero, size: size))
    let narrow = ReportLayout(size: CGSize(width: 520, height: 665))
    #expect(narrow.mode == .continuous)
    let largeText = ReportLayout(size: CGSize(width: 744, height: 617), largeText: true)
    #expect(largeText.mode == .continuous)
}

@Test func welcomeAdaptsToPhoneAndTabletWindows() {
    let phone = WelcomeLayout(size: CGSize(width: 390, height: 763), largeText: false)
    #expect(!phone.pairedGroups(.continuous))
    #expect(!phone.splitActions(.continuous))
    let short = WelcomeLayout(size: CGSize(width: 612, height: 350), largeText: false)
    #expect(ReportLayout(size: short.size).mode == .continuous)
    let mode = ReportLayout(size: short.size, compactColumns: true).mode
    #expect(mode == .columns)
    #expect(short.splitActions(mode))
    #expect(short.rowHeight(mode) >= 44)
    #expect(ReportLayout(size: short.size, largeText: true, compactColumns: true).mode == .continuous)

    let pad = WelcomeLayout(size: CGSize(width: 1032, height: 1320), largeText: false)
    #expect(pad.stacked)
    #expect(pad.pairedGroups(ReportLayout(size: pad.size, singlePage: pad.stacked).mode))
    #expect(!WelcomeLayout(size: pad.size, largeText: true).pairedGroups(.continuous))
    let wide = WelcomeLayout(size: CGSize(width: 1376, height: 980), largeText: false)
    #expect(!wide.stacked)
    #expect(!wide.splitActions(.columns))
    #expect(wide.rowHeight(.columns) > phone.rowHeight(.continuous))
}

@Test func welcomeKeepsActionsAndGroupsClearOfTheFold() {
    let inside = WelcomeLayout(size: CGSize(width: 680, height: 858), largeText: false)
    let fold = ReportLayout.Division(frame: CGRect(x: 0, y: 405, width: 680, height: 0),
                                     before: 8, after: 8, active: true)
    let pages = ReportLayout(size: inside.size, division: fold, singlePage: inside.stacked)
    #expect(pages.mode == .rows)
    #expect(inside.pairedGroups(pages.mode))
    #expect(inside.splitActions(pages.mode))
    #expect(inside.artHeight(pages.mode) < pages.first.height / 2)
    #expect(inside.rowHeight(pages.mode) * 3 < (pages.second?.height ?? 0))
    let book = WelcomeLayout(size: CGSize(width: 858, height: 680), largeText: false)
    #expect(!book.pairedGroups(.columns))
    #expect(book.splitActions(.columns))
    #expect(!book.compactSources(.columns))
}

@Test func bookLayoutHonorsOffCenterHingeAndMargins() throws {
    let size = CGSize(width: 782, height: 610)
    let crease = CGRect(x: 341, y: -100, width: 12, height: 860)
    let layout = ReportLayout(size: size, division: .init(frame: crease, before: 7, after: 13, active: true))
    let second = try #require(layout.second)
    #expect(layout.mode == .columns)
    #expect(layout.first.maxX == 334)
    #expect(second.minX == 366)
    #expect(second.maxX == size.width)
    #expect(layout.first.height == second.height)
    #expect(!layout.first.intersects(crease) && !second.intersects(crease))
}

@Test func tabletopUsesSeparateScrollableSurfaces() throws {
    let size = CGSize(width: 620, height: 786)
    let crease = CGRect(x: -10, y: 374, width: 660, height: 0)
    let layout = ReportLayout(size: size, division: .init(frame: crease, before: 10, after: 12, active: true))
    let bottom = try #require(layout.second)
    #expect(layout.mode == .rows)
    #expect(layout.first.maxY == 364)
    #expect(bottom.minY == 386)
    #expect(bottom.maxY == size.height)
    #expect(bottom.width == layout.first.width)
}

@Test func cameraInsetsOnlyAffectedPageAndFlatHingeDoesNotWasteMargins() throws {
    let size = CGSize(width: 790, height: 641)
    let fold = ReportLayout.Division(frame: CGRect(x: 395, y: 0, width: 0, height: 641), before: 20, after: 20, active: false)
    let camera = CGRect(x: 598, y: -6, width: 42, height: 47)
    let layout = ReportLayout(size: size, division: fold, occlusions: [camera])
    let second = try #require(layout.second)
    #expect(layout.mode == .columns)
    #expect(layout.first.minY == 0 && second.minY == 41)
    #expect(layout.first.maxX == second.minX)
    #expect(!second.intersects(camera))
    let tablet = ReportLayout(size: CGSize(width: 1100, height: 820))
    #expect(tablet.first.width == 550 && tablet.second?.width == 550)
}

@Test func partialWindowUsesTheLargerSideOfTheHinge() {
    let size = CGSize(width: 484, height: 680)
    let inside = ReportLayout.Division(frame: CGRect(x: 42, y: 0, width: 4, height: 750), before: 8, after: 8, active: true)
    let layout = ReportLayout(size: size, division: inside)
    #expect(layout.second == nil)
    #expect(layout.first.minX == 54 && layout.first.maxX == 484)
    let outside = ReportLayout.Division(frame: CGRect(x: 500, y: 0, width: 1, height: 700), before: 6, after: 6, active: true)
    #expect(ReportLayout(size: size, division: outside).first == CGRect(origin: .zero, size: size))
}

@Test func linkedSignalCursorRespectsSessionBreaks() {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    let pressure = Trace(name: "Pressure", unit: "cmH₂O", points: [
        .init(time: start, value: 6), .init(time: start.addingTimeInterval(60), value: 8),
        .init(time: start.addingTimeInterval(600), value: 9)
    ])
    #expect(pressure.sample(at: start.addingTimeInterval(48))?.value == 8)
    #expect(pressure.sample(at: start.addingTimeInterval(120)) == nil)
    #expect(pressure.sample(at: start.addingTimeInterval(600))?.value == 9)
    #expect(pressure.sample(at: start.addingTimeInterval(-500)) == nil)
    #expect(Trace(name: "Oxygen", unit: "%", points: []).sample(at: start) == nil)
    let leak = Trace(name: "Total leak", unit: "L/min", points: [.init(time: start, value: 20)])
    #expect(leak.sample(at: start.addingTimeInterval(140))?.value == 20)
    #expect(leak.sample(at: start.addingTimeInterval(280)) == nil)
}

@Test func smallOverflowUsesOnlyAvailableMargins() {
    let regular = ScrollMargins()
    #expect(regular.fitted(overflow: -125, current: regular) == regular)
    #expect(regular.fitted(overflow: 0, current: regular) == regular)
    #expect(regular.fitted(overflow: 10, current: regular) == ScrollMargins(top: 13, bottom: 13))
    #expect(regular.fitted(overflow: 20, current: regular) == ScrollMargins(top: 8, bottom: 8))
    #expect(regular.fitted(overflow: 21, current: regular) == regular)
    #expect(regular.fitted(overflow: 350, current: regular) == regular)
}

@Test func pagesSettleWithoutOscillatingOrHidingContent() {
    let margins = [ScrollMargins(), ScrollMargins(top: 12, bottom: 24),
                   ScrollMargins(top: 8, bottom: 12), ScrollMargins(top: 24, bottom: 24)]
    for preferred in margins {
        for extra in [-20.0, 0, 0.33, 1, 7.5, 10, 12, 16, 20, 24, 32, 45, 90] {
            let initial = CGFloat(extra)
            let fit = preferred.fitted(overflow: initial, current: preferred)
            let after = initial - (preferred.top - fit.top) - (preferred.bottom - fit.bottom)
            if initial > 0, initial <= 12 { #expect(after <= 0) }
            if fit != preferred {
                #expect(after <= 0 && after > -1)
                #expect(fit.top >= 4 && fit.bottom >= 4)
            }
            #expect(preferred.fitted(overflow: after, current: fit) == fit)
        }
    }
}

@Test func resizingAndContentChangesRestoreScrollSpace() {
    let preferred = ScrollMargins()
    let tight = preferred.fitted(overflow: 10, current: preferred)
    // The keyboard, larger text, or expanded details take more room.
    #expect(preferred.fitted(overflow: 240, current: tight) == preferred)
    // A wider window or fewer rows leave room for the original padding.
    #expect(preferred.fitted(overflow: -48, current: tight) == preferred)
    let smaller = preferred.fitted(overflow: -5, current: tight)
    #expect(smaller == preferred.fitted(overflow: 5, current: preferred))
}

@Test func historyExpandsOnlyWhenTheInnerPanelIsFlat() throws {
    let size = CGSize(width: 880, height: 605)
    let crease = CGRect(x: 436, y: 0, width: 0, height: 605)
    let flat = ReportLayout.Division(frame: crease, before: 12, after: 12, active: false)
    let bent = ReportLayout.Division(frame: crease, before: 12, after: 12, active: true)
    let history = ReportLayout(size: size, division: flat, expandFlatChart: true)
    #expect(history.expandedChart)
    #expect(history.second == nil)
    #expect(history.first.width == size.width)
    let book = ReportLayout(size: size, division: bent, expandFlatChart: true)
    #expect(!book.expandedChart)
    #expect(book.first.maxX == 424)
    #expect(book.second?.minX == 448)
    #expect(ReportLayout(size: size, division: flat).mode == .columns)
    #expect(!ReportLayout(size: size, expandFlatChart: true).expandedChart)
    let camera = CGRect(x: 740, y: 0, width: 40, height: 24)
    #expect(ReportLayout(size: size, division: flat, occlusions: [camera], expandFlatChart: true).first.minY == 24)
}

@Test func calendarNeedsEnoughRoomOnBothSidesOfABook() {
    let size = CGSize(width: 780, height: 616)
    func book(_ x: CGFloat) -> ReportLayout {
        let fold = CGRect(x: x, y: 0, width: 0, height: size.height)
        return ReportLayout(size: size, division: .init(frame: fold, before: 12, after: 12, active: true), singlePage: true)
    }
    #expect(book(390).canPinCalendar)
    #expect(!book(290).canPinCalendar)
    #expect(!book(500).canPinCalendar)
    #expect(!ReportLayout(size: size, singlePage: true).canPinCalendar)
}

@Test func transientActionsRemainOnTheInteractingSideOfTheFold() throws {
    for crease in [CGRect(x: 395, y: 0, width: 10, height: 800), CGRect(x: 0, y: 398, width: 800, height: 4)] {
        let division = ReportLayout.Division(frame: crease, before: 12, after: 16, active: true)
        let layout = ReportLayout(size: CGSize(width: 800, height: 800), division: division)
        let second = try #require(layout.second)
        #expect(layout.noticePane(at: .init(x: 10, y: 12)) == layout.first)
        #expect(layout.noticePane(at: .init(x: 723, y: 756)) == second)
        #expect(!layout.noticePane(at: nil).intersects(crease))
        #expect(!layout.noticePane(at: .init(x: 400, y: 400)).intersects(crease))
    }
    let cover = ReportLayout(size: CGSize(width: 370, height: 600))
    #expect(cover.noticePane(at: .init(x: 750, y: 730)) == cover.first)
}

@Test func tentClockRequiresLandscapeAndAPartiallyOpenHingeOnDuo() {
    #expect(!ReportLayout.useTent(compactHeight: true, partiallyOpen: false))
    #expect(ReportLayout.useTent(compactHeight: true, partiallyOpen: true))
    #expect(!ReportLayout.useTent(compactHeight: false, partiallyOpen: true))
    #expect(ReportLayout.useTent(compactHeight: true, partiallyOpen: nil))
    #expect(!ReportLayout.useTent(compactHeight: false, partiallyOpen: nil))
}

@MainActor @Test func historyReturnsToTheSameRowAcrossSuccessiveFolds() throws {
    let reading = ReportReading()
    let date = try #require(Day("2026-12-23"))
    reading.marks[.continuous] = [false: .night(date)]
    reading.marks[.columns] = [false: .trend]
    #expect(reading.move(from: .continuous, to: .columns) == .night(date))
    #expect(reading.move(from: .columns, to: .rows) == .night(date))
    #expect(reading.move(from: .rows, to: .continuous) == .night(date))
    reading.marks[.columns] = [false: .trend, true: .night(date)]
    reading.active[.columns] = false
    #expect(reading.move(from: .columns, to: .continuous) == .trend)
}

@MainActor @Test func foldingKeepsTheCurrentDashboardCardEvenWhenReordered() {
    let reading = ReportReading()
    let signal = ReportMark.card(.signals, secondary: true)
    reading.marks[.continuous] = [false: signal]
    #expect(reading.move(from: .continuous, to: .columns) == signal)
    #expect(reading.active[.columns] == true)
    let pinned = ReportMark.card(.signals, secondary: false)
    reading.marks[.continuous] = [false: pinned]
    #expect(reading.move(from: .continuous, to: .columns) == pinned)
    #expect(reading.active[.columns] == false)
}
