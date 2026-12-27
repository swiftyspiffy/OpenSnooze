import Foundation
import Testing
@testable import TherapyCore

private let date = Day("2026-12-22")!

@Test func personalRangeUsesOnlyEarlierCompletedUsesAndSeparatesLeakTypes() throws {
    var nights = (1...40).reversed().map { offset in
        Night(day: date.advanced(-offset), minutes: 300 + offset, leak: Double(offset), totalLeak: offset > 20)
    }
    nights.append(Night(day: date, minutes: 650, leak: 500))
    nights.append(Night(day: date.advanced(1), minutes: 10))
    let usual = try #require(UsualRange(.summary(.usage), before: date, in: nights))
    #expect(usual.count == 30)
    #expect(usual.median == 315.5)
    #expect(usual.lower == 308 && usual.upper == 323)
    #expect(UsualRange(.totalLeak, before: date, in: nights)?.median == 30.5)
    #expect(UsualRange(.summary(.leak), before: date, in: nights)?.median == 10.5)
    nights[39].provisional = true
    #expect(UsualRange(.summary(.leak), before: date, in: nights)?.count == 19)
    #expect(UsualRange(.summary(.usage), before: date, in: Array(nights.suffix(7))) == nil)
    #expect(UsualRange(.summary(.events), before: date, in: nights) == nil)
}

@Test func changesIgnorePartialNightsSmallDifferencesAndAbsentMeasurements() {
    let nights = (1...12).reversed().map { Night(day: date.advanced(-$0), minutes: 400, ahi: 1, leak: 10) }
    let night = Night(day: date, minutes: 455, ahi: 1.1, leak: 25, totalLeak: true)
    let changes = NightChange.highlights(night, in: nights)
    #expect(changes.map(\.id) == [.summary(.usage)])
    #expect(changes.first?.delta == 55)
    var partial = night
    partial.provisional = true
    #expect(NightChange.highlights(partial, in: nights).isEmpty)
    #expect(NightChange.highlights(Night(day: date, minutes: 0), in: nights).isEmpty)
}

@Test func bedtimeHandlesCrossMidnightAndLegacyRules() throws {
    var rule = AlertRule(.bedtime)
    rule.minute = 30
    let before = date.value.addingTimeInterval(11 * 3600)
    let after = date.value.addingTimeInterval(12.5 * 3600)
    #expect(rule.bedtimeToSkip(activeAt: before, calendar: Day.calendar) == after)
    #expect(rule.bedtimeToSkip(activeAt: after, calendar: Day.calendar) == nil)
    #expect(rule.bedtimeToSkip(activeAt: date.value, calendar: Day.calendar) == nil)
    rule.weekdays = [Day.calendar.component(.weekday, from: before)]
    #expect(rule.bedtimeToSkip(activeAt: before, calendar: Day.calendar) == nil)
    rule.weekdays = Set(1...7)
    rule.quietDuringTherapy = nil
    let old = try JSONDecoder().decode(AlertRule.self, from: JSONEncoder().encode(rule))
    #expect(old.bedtimeToSkip(activeAt: before, calendar: Day.calendar) == nil)
}

@Test func spareCountOnlyChangesOnDistinctDatesAndStaysNonnegative() throws {
    var part = SupplyLog(machine: UUID(), part: "Hose", dates: [date])
    let legacy = try JSONDecoder().decode(SupplyLog.self, from: JSONEncoder().encode(part))
    #expect(!legacy.isLow)
    part.spares = 2
    part.replace(on: date, useSpare: true)
    #expect(part.spares == 2)
    part.replace(on: date.advanced(1), useSpare: false)
    #expect(part.spares == 2)
    part.replace(on: date.advanced(2), useSpare: true)
    #expect(part.spares == 1 && part.isLow)
    part.replace(on: date.advanced(3), useSpare: true)
    part.replace(on: date.advanced(4), useSpare: true)
    #expect(part.spares == 0)
    #expect(part.usage(in: [Night(day: date, minutes: 100), Night(day: date.advanced(4), minutes: 20)]) == 20)
}

private func localMachine() -> MachineProfile {
    let t = date.value.addingTimeInterval(-5 * 3600)
    let night = Night(day: date, minutes: 240, timeline: [
        Moment(kind: .therapyStart, time: t.addingTimeInterval(-14520)),
        Moment(kind: .maskOff, time: t.addingTimeInterval(-7320)),
        Moment(kind: .maskOn, time: t.addingTimeInterval(-7200)),
        Moment(kind: .therapyStop, time: t)
    ])
    return MachineProfile(name: "Home", pairing: UUID(), archive:
        Archive(source: AirSenseSummary.source, created: date.value, zone: "GMT", nights: [night]))
}

@Test func replayUsesMachineAndWakeFiltersWithRealStopAndShortBreaks() throws {
    let machine = localMachine()
    let night = try #require(machine.archive.nights.first)
    let route = MachineRoute(key: machine.routeKey, type: machine.modelType)
    var settings = HomeSettings(sendNights: true, sendStart: true, sendEnd: true, machines: [route], wakeWindow: WakeWindow())
    func replay(_ grace: Int) -> RoutineReplay {
        RoutineReplay(machine: machine, night: night, settings: settings, minimum: 30, grace: grace, calendar: Day.calendar)
    }
    let included = replay(300)
    #expect(included.steps.map(\.decision) == [.forward, .shortBreak, .forward])
    #expect(included.report == .forward)
    #expect(included.steps.last?.date == date.value.addingTimeInterval(-5 * 3600 + 300))
    #expect(replay(0).steps.map(\.decision) == [.forward, .wakeFilter, .forward, .wakeFilter])
    settings.wakeWindow?.minimumMinutes = 241
    #expect(replay(300).steps.last?.decision == .wakeFilter)
    settings.wakeWindow?.minimumMinutes = 240
    settings.machines?[0].allowStart = false
    #expect(replay(300).steps.first?.decision == .excluded)
    #expect(replay(300).steps.last?.decision == .forward)
    settings.machines = []
    #expect(replay(0).steps.allSatisfy { $0.decision == .excluded })
    #expect(replay(0).report == .excluded)
    #expect(replay(0).readings.isEmpty)
}

@Test func unselectedTravelMachineCannotSendAndLegacySettingsStillWork() throws {
    let machine = localMachine()
    var route = MachineRoute(key: machine.routeKey, type: machine.modelType)
    route.sessions = false
    route.readings = false
    let encoded = try JSONEncoder().encode(route)
    let legacy = try JSONDecoder().decode(MachineRoute.self, from: encoded)
    var settings = HomeSettings(sendNights: true, sendStart: true, sendEnd: true, machines: [legacy])
    #expect(HomeEvent(.started).routed(settings, key: machine.routeKey) == nil)
    #expect(HomeEvent(.ended).routed(settings, key: machine.routeKey) == nil)
    settings.machines?[0].allowStart = true
    settings.machines?[0].allowLive = true
    #expect(HomeEvent(.started).routed(settings, key: machine.routeKey) != nil)
    #expect(HomeEvent(.ended).routed(settings, key: machine.routeKey) == nil)
    #expect(HomeEvent(.live).routed(settings, key: machine.routeKey) != nil)
    #expect(HomeEvent(.connection).routed(settings, key: machine.routeKey) == nil)
    for kind in [HomeEvent.Kind.started, .ended, .live, .connection, .night] {
        #expect(HomeEvent(kind).routed(settings, key: "travel") == nil)
        #expect(HomeEvent(kind).routed(settings, key: nil) == nil)
    }
    settings.machines = nil
    #expect(HomeEvent(.started).routed(settings, key: "travel") != nil)
}

@Test func machineAppearanceDoesNotChangeItsRoutingKeyOrOriginalArchive() throws {
    let profile = localMachine()
    var book = MachineLibrary()
    try book.add(profile.archive, pairing: profile.pairing)
    let first = try #require(book.machines.first)
    book.customize(first.id, name: "Bedroom", emblem: "house.fill", tint: "Iris")
    let restored = try MachineLibrary.decode(JSONEncoder().encode(book))
    let styled = try #require(restored.machines.first)
    #expect(styled.routeKey == first.routeKey)
    #expect(styled.name == "Bedroom" && styled.emblem == "house.fill" && styled.tintName == "Iris")
    #expect(styled.archive == first.archive)
}

@Test func replayDistinguishesTravelImportsFromLiveSessionSources() throws {
    var travel = localMachine()
    travel.pairing = nil
    travel.archive.source = "Transcend Micro"
    let night = try #require(travel.archive.nights.first)
    var settings = HomeSettings(sendNights: true, sendStart: true, sendEnd: true)
    func simulate() -> RoutineReplay {
        RoutineReplay(machine: travel, night: night, settings: settings, minimum: 0, grace: 0)
    }
    #expect(simulate().steps.map(\.decision) == [.reportsOnly, .reportsOnly, .reportsOnly, .reportsOnly])
    #expect(simulate().report == .forward)
    let home = localMachine()
    settings.machines = [MachineRoute(key: home.routeKey, type: home.modelType)]
    #expect(simulate().steps.allSatisfy { $0.decision == .excluded })
    #expect(simulate().report == .excluded)
    travel.archive.source = HMS.source
    settings.machines = [MachineRoute(key: "hms-live", type: "hms_cpap")]
    #expect(simulate().steps.allSatisfy { $0.decision == .forward })
    #expect(simulate().report == .excluded)
}

@MainActor @Test func machineFilterCancelsOppositeRetryOnlyForItsOwnMachine() async {
    var route = MachineRoute(key: "bedroom", type: "airsense_11")
    route.allowEnd = false
    let settings = HomeSettings(address: "https://example.org/api/webhook/test", sendStart: true, sendEnd: true, machines: [route])
    let home = HomeSharing(load: { settings }, persist: { _ in }) { _, _ in throw HomeProblem.delivery }
    home.session(active: true, key: "bedroom")
    while home.busy { await Task.yield() }
    #expect(home.queued == 1)
    home.session(active: false, key: "travel")
    home.session(active: false, key: nil)
    #expect(home.queued == 1)
    home.session(active: false, key: "bedroom")
    #expect(home.queued == 0)
}

@Test func calendarReplaySendsOnlyRealSessionTimesToTheChosenHome() throws {
    let machine = localMachine()
    let night = try #require(machine.archive.nights.first)
    let route = MachineRoute(key: machine.routeKey, type: machine.modelType)
    var settings = HomeSettings(address: "https://example.org/api/webhook/secret", machines: [route])
    let history = try #require(SessionHistory(profile: machine, night: night, settings: settings, live: false,
                                              minimum: 0, grace: 0, now: date.value))
    let request = try history.request(to: settings)
    #expect(request.httpMethod == "POST")
    #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == history.event_id.uuidString)
    let body = try #require(request.httpBody)
    let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
    #expect(Set(json.keys) == ["version", "event_type", "source", "event_id", "historical", "replay_live",
                               "sessions", "machine_id", "machine_type", "time"])
    #expect(json["event_type"] as? String == "session_history")
    #expect(json["historical"] as? Bool == true)
    #expect(json["replay_live"] as? Bool == false)
    #expect(json["machine_id"] as? String == route.token.uuidString)
    #expect(!String(decoding: body, as: UTF8.self).contains(machine.routeKey))
    #expect(history.sessions.map(\.start) == night.intervals.map { $0.start.ISO8601Format() })
    #expect(history.sessions.map(\.end) == night.intervals.map { $0.end.ISO8601Format() })
    #expect(history.receipt(status: 204) == .saved)
    #expect(history.receipt(status: 200) == .unconfirmed)
    #expect(history.receipt(status: 403) == .unconfirmed)
    #expect(history.receipt(status: 208) == .alreadyRequested)
    settings.address = "http://example.org/api/webhook/secret"
    #expect(throws: HomeProblem.insecure) { try history.request(to: settings) }
    settings.route = .webhook
    #expect(throws: HomeProblem.address) { try history.request(to: settings) }
    #expect(SessionHistory.route(machine, settings) == nil)
}

@Test func liveReplayRespectsConsentTravelAndSessionFilters() throws {
    var machine = localMachine()
    let night = try #require(machine.archive.nights.first)
    let route = MachineRoute(key: machine.routeKey, type: machine.modelType)
    var settings = HomeSettings(machines: [route])
    func payload(live: Bool = true, minimum: Int = 0) -> SessionHistory? {
        SessionHistory(profile: machine, night: night, settings: settings, live: live,
                       minimum: minimum, grace: 0, now: date.value)
    }
    #expect(payload() == nil)
    settings.sendStart = true
    #expect(payload() == nil)
    settings.sendEnd = true
    #expect(payload()?.replay_live == true)
    #expect(payload()?.receipt(status: 204) == .replayed)
    #expect(payload()?.receipt(status: 403) == .disabled)
    #expect(payload()?.receipt(status: 409) == .conflict)
    #expect(payload(minimum: 36000) == nil)
    settings.wakeWindow = WakeWindow(minimumMinutes: 600)
    #expect(payload() == nil)
    #expect(payload(live: false) != nil)
    settings.wakeWindow = nil
    settings.machines?[0].allowEnd = false
    #expect(payload() == nil)
    #expect(payload(live: false) == nil)
    settings.machines = []
    #expect(payload() == nil)
    settings.machines = nil
    #expect(payload()?.machine_id == nil)
    machine.archive.isSample = true
    #expect(payload(live: false) == nil)
    machine.archive.isSample = false
    machine.archive.source = "Transcend Micro"
    #expect(payload() == nil)
    #expect(payload(live: false) != nil)
    machine.archive.source = MyAirAccount.source
    #expect(payload(live: false) == nil)
}

@Test func replayNeverEstimatesAStopOrInventsAnInterval() throws {
    var night = try #require(localMachine().archive.nights.first)
    #expect(SessionHistory.intervals(night, now: date.value).count == 2)
    #expect(SessionHistory.intervals(night, now: date.advanced(-1).value).isEmpty)
    night.importedScope = .pdfChart
    #expect(SessionHistory.intervals(night, now: date.value).isEmpty)
    night.importedScope = nil
    night.timeline?.removeLast()
    #expect(SessionHistory.intervals(night, now: date.value).isEmpty)
    night.timeline = nil
    #expect(SessionHistory.intervals(night, now: date.value).isEmpty)
}
