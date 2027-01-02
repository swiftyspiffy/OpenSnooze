import Foundation
import Testing
@testable import TherapyCore

@Test @MainActor func bedsideLogsOneReleasePerHoldAndKeepsTheReasonAfterRelaunch() throws {
    let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appending(path: "activity.json")
    let history = ActivityHistory(file: file)
    var display = DisplayHolds()
    let window = UUID()
    var disabled = false
    func update(_ reason: ActivityDetail?) {
        if let next = display.setAwake(reason == nil, for: window, idleTimerDisabled: disabled,
                                       bedside: reason ?? .enabled, history: history) {
            disabled = next
        }
    }
    update(.screenOffSetting)
    #expect(history.records.isEmpty)
    update(nil)
    update(nil)
    #expect(disabled)
    update(.therapyUnknown)
    update(.appInactive)
    update(.bedsideClosed)
    #expect(!disabled)
    history.log(.connected)
    update(nil)
    update(.reconnectTimeout)
    let saved = ActivityHistory(file: file)
    let records = saved.records.filter(ActivityRecord.Filter.bedside.includes)
    #expect(records.map(\.kind) == [.bedsideReleased, .bedsideAwake, .bedsideReleased, .bedsideAwake])
    #expect(records.compactMap(\.detail) == [.reconnectTimeout, .therapyUnknown])
    #expect(saved.records.filter(ActivityRecord.Filter.errors.includes).map(\.detail) == [.reconnectTimeout, .therapyUnknown])
    let report = String(decoding: try JSONEncoder().encode(saved.diagnostics), as: UTF8.self)
    #expect(!report.contains(window.uuidString))
    #expect(report.contains("Therapy status unknown"))
}

@Test @MainActor func bedsideOnlyReleasesTheLastWindowAndRestoresTheOriginalTimer() {
    let history = ActivityHistory()
    let first = UUID(), second = UUID()
    var display = DisplayHolds()
    func update(_ window: UUID, _ reason: ActivityDetail?, disabled: Bool = true) -> Bool? {
        display.setAwake(reason == nil, for: window, idleTimerDisabled: disabled,
                         bedside: reason ?? .enabled, history: history)
    }
    #expect(update(first, nil, disabled: false) == true)
    #expect(update(second, nil) == true)
    #expect(update(first, .bedsideClosed) == nil)
    #expect(history.records.map(\.kind) == [.bedsideAwake])
    #expect(update(second, .seriousHeat) == false)
    #expect(update(second, .criticalHeat, disabled: false) == nil)
    #expect(history.records.map(\.kind) == [.bedsideReleased, .bedsideAwake])
    #expect(history.records.first?.detail == .seriousHeat)
    // If something else already disabled Auto-Lock, Bedside never restores it to on.
    #expect(update(first, nil) == true)
    #expect(update(first, .appInactive) == true)
    #expect(history.records.count == 2)
}

@Test @MainActor func bluetoothReadsShareTheTimerWithoutGeneratingBedsideEvents() {
    let history = ActivityHistory()
    var display = DisplayHolds()
    let reader = UUID(), bedside = UUID()
    #expect(display.setAwake(true, for: reader, idleTimerDisabled: false, history: history) == true)
    #expect(display.setAwake(true, for: bedside, idleTimerDisabled: true, bedside: .enabled, history: history) == true)
    #expect(display.setAwake(false, for: bedside, idleTimerDisabled: true, bedside: .bedsideClosed, history: history) == nil)
    #expect(display.setAwake(false, for: reader, idleTimerDisabled: true, history: history) == false)
    #expect(history.records.isEmpty)
}

@Test func bedsideDesignsSaveIndependently() throws {
    var library = BedsideScreens.load(Data())
    let original = library.current
    #expect(library.screens.map(\.style) == BedsideScreen.Style.allCases)
    #expect(library.screens.allSatisfy { $0.valid })
    library.add(original)
    #expect(library.current.name == "Moonrise 2")
    let id = library.selected
    library.step(forward: true)
    #expect(library.current == original)
    library.step(forward: false)
    #expect(library.selected == id)
    #expect(id != original.id)
    library.current.name = "At home"
    library.current.dial = .mono
    library.current.sky = .aurora
    library.current.tint = 0xFFFFFF
    library.current.position = .bottom
    library.current.motion = false
    library.current.seconds = false
    library.current.move(.clock, up: true)
    library.current.move(.clock, up: true)
    library.current.move(.clock, up: true)
    #expect(library.current.items.first?.kind == .clock)
    library.current.move(.moon, up: false)
    #expect(library.current.items[2].kind == .moon)
    library.current.items[0].side = .trailing
    library.current.items[0].size = .small
    library.current.items[0].color = 0xFFD6A3
    library.current.show(.readings)
    library.current.toggleMetric(.tidal)
    let loaded = BedsideScreens.load(try JSONEncoder().encode(library))
    #expect(loaded == library)
    #expect(loaded.current.id == id)
    #expect(loaded.screens[0] == original)
    #expect(BedsideScreens.load(Data()).current == original)
    library.resetCurrent()
    #expect(library.current.name == "At home")
    #expect(library.current.id == id)
    #expect(library.current.items == original.items)
    #expect(library.current.metrics == original.metrics)
    library.removeCurrent()
    #expect(!library.screens.contains { $0.id == id })
    #expect(library.current.id == library.selected)
    for _ in 0...5 { library.removeCurrent() }
    #expect(library.screens == [original])
}

@Test func bedsideRetainsATimeAndAReading() {
    var screen = BedsideScreen(style: .live)
    for kind in BedsideScreen.Kind.allCases { screen.hide(kind) }
    #expect(screen.items.map(\.kind) == [.elapsed])
    #expect(screen.split == 1)
    screen.show(.clock)
    screen.show(.clock)
    screen.hide(.elapsed)
    screen.hide(.clock)
    #expect(screen.items.map(\.kind) == [.clock])
    for metric in screen.metrics { screen.toggleMetric(metric) }
    #expect(screen.metrics == [.rate])
    #expect(screen.valid)
    for kind in BedsideScreen.Kind.allCases {
        screen.show(kind)
        if screen.items.count > 1 {
            #expect(screen.split > 0 && screen.split < screen.items.count)
        }
    }
}

@Test func bedsideRecoversFromBadPreferences() throws {
    let defaults = BedsideScreens.load(Data())
    var library = defaults
    library.selected = UUID()
    #expect(BedsideScreens.load(try JSONEncoder().encode(library)) == defaults)
    library.screens[0].items.append(.init(.clock))
    #expect(BedsideScreens.load(try JSONEncoder().encode(library)) == defaults)
    library.screens.removeAll()
    #expect(BedsideScreens.load(try JSONEncoder().encode(library)) == defaults)
}

@Test func bedsideUsesOnlyFreshReadingsAndPreservesMissingValues() throws {
    let date = Date()
    let sample = try #require(LiveReadings([["MaskPressure-100hz": [8.4], "Leak-50hz": [0.0],
        "TidalVolume": [0.48], "MinuteVentilation": [6.2]]], now: date))
    #expect(BedsideScreen.Metric.allCases.map { $0.value(in: sample) } == [8.4, 0, nil, 480, 6.2])
    func snapshot(_ age: Double, warning: Bool = false, hint: String? = nil) -> BedsideSnapshot {
        BedsideSnapshot(now: date.addingTimeInterval(age), clock: SessionClock(since: date), status: "", warning: warning,
                        sample: sample, readingHint: hint)
    }
    #expect(snapshot(20).freshReadings == sample)
    #expect(snapshot(21).freshReadings == nil)
    #expect(snapshot(-1).freshReadings == nil)
    #expect(snapshot(2, warning: true).freshReadings == nil)
    #expect(snapshot(2, hint: "Off").freshReadings == nil)
}

@Test func bedsideTimerUsesElapsedTimeAcrossNoonAndTruncatesPartialMinutes() {
    let noon = Date(timeIntervalSince1970: 12 * 3600)
    let snapshot = BedsideSnapshot(now: noon.addingTimeInterval(5 * 60 + 58),
                                   clock: SessionClock(since: noon.addingTimeInterval(-7 * 3600)), status: "", warning: true)
    #expect(snapshot.elapsed == .seconds(25558))
    #expect(snapshot.therapyTime(seconds: true) == "7:05:58")
    #expect(snapshot.therapyTime(seconds: false) == "7:05")
    #expect(BedsideSnapshot(now: noon, clock: nil, status: "", warning: false).elapsed == nil)
    #expect(BedsideSnapshot(now: noon, clock: SessionClock(since: noon.addingTimeInterval(1)), status: "", warning: false).elapsed == nil)
}

@Test func shortBreakFreezesTherapyTimeAndKeepsOriginalStart() throws {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    var filter = SessionFilter()
    filter.reset(false, at: start)
    func observe(_ active: Bool, _ seconds: TimeInterval) -> Bool? {
        filter.observe(active, at: start.addingTimeInterval(seconds), minimum: 0, grace: SessionTiming.defaultGrace)
    }
    func snapshot(_ seconds: TimeInterval) -> BedsideSnapshot {
        BedsideSnapshot(now: start.addingTimeInterval(seconds), clock: filter.clock, status: "", warning: false)
    }
    #expect(observe(true, 0) == true)
    #expect(observe(false, 3600) == nil)
    #expect(observe(false, 3720) == nil)
    #expect(snapshot(3800).therapyTime(seconds: true) == "1:00:00")
    #expect(filter.clock?.pausedAt == start.addingTimeInterval(3600))
    filter = try JSONDecoder().decode(SessionFilter.self, from: JSONEncoder().encode(filter))
    #expect(observe(true, 3802) == nil)
    #expect(filter.clock?.since == start)
    #expect(filter.clock?.pausedAt == nil)
    #expect(filter.clock?.timerStart == start.addingTimeInterval(202))
    #expect(snapshot(3802).therapyTime(seconds: true) == "1:00:00")
    #expect(snapshot(3862).therapyTime(seconds: true) == "1:01:00")

    // A second break, a restore and a brief radio drop keep the same timer.
    #expect(observe(false, 3862) == nil)
    #expect(observe(true, 3892) == nil)
    filter = try JSONDecoder().decode(SessionFilter.self, from: JSONEncoder().encode(filter))
    filter.reset(true, at: start.addingTimeInterval(3900), interruptedAt: start.addingTimeInterval(3898))
    #expect(snapshot(3952).therapyTime(seconds: true) == "1:02:00")
    #expect(observe(false, 3952) == nil)
    let end = filter.ending(at: start.addingTimeInterval(4252))
    #expect(end.start == start && end.stop == start.addingTimeInterval(3952))
    #expect(end.duration == 3720)
    #expect(observe(false, 4252) == false)
    #expect(filter.clock == nil)
    #expect(observe(true, 4300) == true)
    #expect(snapshot(4360).elapsed == .seconds(60))
}

@Test func lateRestartWithoutStopConfirmationCannotJoinAnExpiredBreak() throws {
    let start = Date(timeIntervalSinceReferenceDate: 0)
    for delay in [300, 3600] {
        // Monitoring snapshots written before break tracking have no accumulated duration.
        var filter = try JSONDecoder().decode(SessionFilter.self, from: Data(#"{"reported":true,"since":0}"#.utf8))
        let stop = start.addingTimeInterval(1200)
        #expect(filter.observe(false, at: stop, minimum: 0, grace: 300) == nil)
        let restart = stop.addingTimeInterval(Double(delay))
        #expect(filter.observe(true, at: restart, minimum: 0, grace: 300) == nil)
        #expect(filter.clock == SessionClock(since: restart))
        #expect(filter.pending == nil && filter.due == nil)
    }
}

@Test func bedsideOpensOnceForConfirmedTherapyAcrossBreaksAndReconnects() {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    var filter = SessionFilter()
    var launch = BedsideLaunch()
    func session(_ connected: Bool = true, _ state: AirSenseState = .therapy) -> Date? {
        BedsideLaunch.session(filter, connected: connected, active: state.active)
    }
    filter.reset(false, at: start)
    #expect(filter.observe(true, at: start, minimum: 30, grace: 60) == nil)
    #expect(session() == nil)
    #expect(filter.observe(true, at: start.addingTimeInterval(30), minimum: 30, grace: 60) == true)
    #expect(session(false) == nil)
    for state in [AirSenseState.maskFit, .testDrive, .unknown, .standby, .idle] {
        #expect(session(true, state) == nil)
    }
    #expect(session() == start)
    #expect(launch.claim(session(), enabled: true) == true)
    #expect(launch.claim(session(true, .running), enabled: true) == false)
    #expect(filter.observe(false, at: start.addingTimeInterval(90), minimum: 30, grace: 60) == nil)
    #expect(session(true, .standby) == nil)
    #expect(filter.observe(true, at: start.addingTimeInterval(100), minimum: 30, grace: 60) == nil)
    #expect(launch.claim(session(), enabled: true) == false)
    filter.reset(true, at: start.addingTimeInterval(200), interruptedAt: start.addingTimeInterval(170))
    #expect(launch.claim(session(), enabled: true) == false)
    #expect(filter.observe(false, at: start.addingTimeInterval(220), minimum: 0, grace: 0) == false)
    #expect(filter.observe(true, at: start.addingTimeInterval(230), minimum: 0, grace: 0) == true)
    #expect(launch.claim(session(), enabled: true) == true)
}

@Test func bedsideOptOutAndManualVisitsDoNotReopenMidSession() {
    var launch = BedsideLaunch()
    let start = Date.now
    #expect(launch.claim(nil, enabled: true) == false)
    #expect(launch.claim(start, enabled: false) == false)
    #expect(launch.claim(start, enabled: true) == false)
    #expect(launch.claim(start.addingTimeInterval(3600), enabled: true) == true)
}

@Test func bedsideBrightnessIsRelativeAndBounded() {
    #expect(BedsideBrightness.level(from: 0.5, translation: -50, height: 400) == 0.75)
    #expect(BedsideBrightness.level(from: 0.5, translation: 50, height: 400) == 0.25)
    #expect(BedsideBrightness.level(from: 0.5, translation: 0, height: 0) == 0.5)
    #expect(BedsideBrightness.level(from: 0.5, translation: -200, height: 240) == 1)
    #expect(BedsideBrightness.level(from: 0.5, translation: 200, height: 240) == 0.08)
}

@Test func bedsideBrightnessKeepsTrackingAfterSidewaysDrift() {
    var drag = BedsideBrightness.Drag()
    drag.update(from: 0.5, translation: CGSize(width: 6, height: 50), height: 400)
    #expect(drag.level == 0.25)
    drag.update(from: 0.5, translation: CGSize(width: 90, height: 25), height: 400)
    #expect(drag.level == 0.375)
    drag.update(from: 0.5, translation: CGSize(width: 100, height: -50), height: 400)
    #expect(drag.level == 0.75)

    var horizontal = BedsideBrightness.Drag()
    horizontal.update(from: 0.5, translation: CGSize(width: 100, height: -50), height: 400)
    #expect(horizontal.level == nil)
}

@Test func bedsideBrightnessReversesImmediatelyAfterPassingEitherLimit() {
    var drag = BedsideBrightness.Drag()
    drag.update(from: 0.5, translation: CGSize(width: 0, height: 200), height: 400)
    #expect(drag.level == 0.08)
    drag.update(from: 0.5, translation: CGSize(width: 0, height: 150), height: 400)
    #expect(drag.level == 0.33)
    drag.update(from: 0.5, translation: CGSize(width: 0, height: -200), height: 400)
    #expect(drag.level == 1)
    drag.update(from: 0.5, translation: CGSize(width: 0, height: -150), height: 400)
    #expect(drag.level == 0.75)
}

@Test func bedsideCyclesSixColorsWithoutChangingLayoutOrOverrides() throws {
    var library = BedsideScreens()
    library.current.items[0].color = 0xFFD6A3
    library.current.show(.readings)
    let original = library
    var colors = Set<Int>()
    for _ in 0..<6 {
        library.current.cycleTint()
        colors.insert(library.current.tint)
        #expect(BedsideScreens.load(try JSONEncoder().encode(library)) == library)
    }
    #expect(colors.count == 6)
    #expect(library == original)
    library.current.tint = 0xFFADCF
    library.current.cycleTint()
    #expect(colors.contains(library.current.tint))
}

@Test func bedsideEditsReordersAndCyclesOnlySavedColors() throws {
    var library = BedsideScreens()
    let original = library.current
    library.add(original)
    library.current.items[0].color = original.tint
    library.current.saveColor(0x0123AB, adding: false)
    #expect(library.current.colors.first == 0x0123AB)
    library.current.saveColor(0x440022, adding: true)
    #expect(library.current.colors.last == 0x440022)
    #expect(library.current.tint == 0x440022)
    library.current.moveColor(forward: false)
    #expect(library.current.colors.suffix(2) == [0x440022, 0xFFFFFF])
    library.current.cycleTint()
    #expect(library.current.tint == 0xFFFFFF)
    library.current.removeColor()
    #expect(library.current.tint == 0x0123AB)
    #expect(!library.current.colors.contains(0xFFFFFF))
    #expect(library.screens.first == original)
    #expect(BedsideScreens.load(try JSONEncoder().encode(library)) == library)
    library.current.resetColors()
    #expect(library.current.colors == original.colors)
    #expect(library.current.items[0].color == original.tint)
    #expect(library.current.name != original.name)
}

@Test func bedsidePaletteProtectsTheLastColorAndSkipsDuplicates() {
    var screen = BedsideScreen(style: .quiet)
    let original = screen
    screen.saveColor(0xFFFFFF, adding: false)
    screen.saveColor(screen.tint, adding: true)
    screen.saveColor(-1, adding: false)
    screen.saveColor(0x1000000, adding: true)
    #expect(screen == original)
    for _ in 0..<10 { screen.removeColor() }
    let last = screen.tint
    screen.cycleTint()
    #expect(screen.colors == [last])
    #expect(screen.tint == last)
    screen.saveColor(0, adding: false)
    #expect(screen.colors == [0])
}

@Test func bedsideRetainsLegacySwatchesAcrossTapsAndReloads() throws {
    var library = BedsideScreens()
    library.current.tint = 0xFFADCF
    let data = try JSONEncoder().encode(library)
    #expect(!String(decoding: data, as: UTF8.self).contains("customColors"))
    library = BedsideScreens.load(data)
    let colors = library.current.colors
    for _ in colors {
        library.current.cycleTint()
        library = BedsideScreens.load(try JSONEncoder().encode(library))
        #expect(library.current.colors == colors)
    }
    #expect(library.current.tint == 0xFFADCF)
}

@Test func bedsideColorInputHandlesPartialValuesAndExactSRGB() {
    var color = BedsideColorInput(0x00FF10)
    #expect(color.hex == "#00FF10")
    #expect(color.channels == ["0", "255", "16"])
    for invalid in ["", "#12345", "##123456", "#ABCDEF80", "-00001", "00gg11"] {
        color.setHex(invalid)
        #expect(!color.valid)
        #expect(color.rgb == 0x00FF10)
    }
    color.setHex("  #01aBcD\n")
    #expect(color.valid && color.rgb == 0x01ABCD)
    #expect(color.channels == ["1", "171", "205"])
    for invalid in ["", "-1", "256", "1234", "A0"] {
        color.setChannel(0, to: invalid)
        #expect(!color.valid)
        #expect(color.rgb == 0x01ABCD)
    }
    color.setChannel(2, to: "0")
    #expect(!color.valid)
    color.setChannel(0, to: "255")
    #expect(color.valid && color.hex == "#FFAB00")
    color.setHex("000000")
    #expect(color.valid && color.rgb == 0)
    #expect(BedsideColorInput.needsLightInk(0))
    #expect(!BedsideColorInput.needsLightInk(0xFFFFFF))
}
