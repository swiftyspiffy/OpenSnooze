import Foundation
import Testing
@testable import TherapyCore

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
        BedsideSnapshot(now: date.addingTimeInterval(age), since: date, status: "", warning: warning,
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
                                   since: noon.addingTimeInterval(-7 * 3600), status: "", warning: true)
    #expect(snapshot.elapsed == .seconds(25558))
    #expect(snapshot.therapyTime(seconds: true) == "7:05:58")
    #expect(snapshot.therapyTime(seconds: false) == "7:05")
    #expect(BedsideSnapshot(now: noon, since: nil, status: "", warning: false).elapsed == nil)
    #expect(BedsideSnapshot(now: noon, since: noon.addingTimeInterval(1), status: "", warning: false).elapsed == nil)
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
