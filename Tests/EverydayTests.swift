import Foundation
import Testing
@testable import TherapyCore

private let day = Day("2026-12-20")!

private func archiveForTests(_ nights: [Night]) -> Archive {
    Archive(source: AirSenseSummary.source, created: day.value, zone: "GMT", nights: nights)
}

@Test func breakAllowanceDefaultsToFiveMinutesAndRespectsSavedChoices() throws {
    let name = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    #expect(SessionTiming.grace(in: defaults) == 300)
    for seconds in [0, 60, 600, 900, 1800] {
        defaults.set(seconds, forKey: "session.grace")
        #expect(SessionTiming.grace(in: defaults) == seconds)
    }
}

@Test func morningWindowUsesActualStopBeforeGrace() throws {
    let stop = day.value.addingTimeInterval(55 * 60)
    let start = stop.addingTimeInterval(-180 * 60)
    var filter = SessionFilter()
    filter.reset(true, at: start)
    #expect(filter.observe(false, at: stop, minimum: 0, grace: 600) == nil)
    let resume = stop.addingTimeInterval(120)
    #expect(filter.observe(true, at: resume, minimum: 0, grace: 600) == nil)
    #expect(filter.since == start && filter.stoppedAt == nil)
    let final = resume.addingTimeInterval(60)
    #expect(filter.observe(false, at: final, minimum: 0, grace: 600) == nil)
    let saved = try JSONEncoder().encode(filter)
    var restored = try JSONDecoder().decode(SessionFilter.self, from: saved)
    let confirmation = final.addingTimeInterval(600)
    let end = restored.ending(at: confirmation)
    #expect(restored.observe(false, at: confirmation, minimum: 0, grace: 600) == false)
    #expect(end.stop == final && end.start == start)
    #expect(end.duration == TimeInterval(181 * 60))
    #expect(!WakeWindow(minimumMinutes: 182).matches(end, calendar: Day.calendar))
    #expect(WakeWindow().matches(end, calendar: Day.calendar))
    let delayed = SessionEnd(start: start, stop: confirmation)
    #expect(!WakeWindow().matches(delayed, calendar: Day.calendar))
}

@Test func wakeFilterWrapsAtMidnightAndRejectsUnknownOrShortSessions() {
    let rule = WakeWindow(from: 22 * 60, until: 7 * 60, minimumMinutes: 180)
    func accepts(_ hour: Int, minutes: Int) -> Bool {
        let stop = day.value.addingTimeInterval(Double(hour - 12) * 3600)
        return rule.matches(SessionEnd(start: stop.addingTimeInterval(-60 * Double(minutes)), stop: stop), calendar: Day.calendar)
    }
    #expect(accepts(22, minutes: 180))
    #expect(accepts(0, minutes: 185))
    #expect(!accepts(6, minutes: 179))
    #expect(!accepts(7, minutes: 520))
    #expect(!rule.matches(nil))
    let unknown = SessionEnd(start: nil, stop: day.value)
    #expect(!rule.matches(unknown))
}

@Test func independentSchedulesKeepDifferentDaysReadingsAndIdentifiers() throws {
    var a = AlertRule(.summary)
    a.extraID = UUID()
    a.weekdays = Set(2...6)
    a.fields = [.ahi]
    a.timing = .ended
    a.wakeWindow = WakeWindow()
    var b = AlertRule(.summary)
    b.extraID = UUID()
    b.weekdays = [1, 7]
    b.fields = [.duration]
    let saved = try JSONDecoder().decode([AlertRule].self, from: JSONEncoder().encode([a, b]))
    #expect(saved == [a, b])
    #expect(Set([a.key, b.key, AlertRule(.summary).key]).count == 3)
    #expect(a.afterEvent(at: day.value, calendar: Day.calendar) == nil)
    #expect(b.clockDates(after: day.value, calendar: Day.calendar).count == 2)
    let row = Night(day: day, minutes: 255, ahi: 2)
    #expect(!b.text(nights: [row]).body.contains("AHI"))
    #expect(!a.text(nights: [row]).body.contains("Usage"))
}

@Test func missingReportChecksLocalReportingDateAndIgnoresEmptyPlaceholder() {
    var reminder = AlertRule(.missing)
    reminder.weekdays = [2]
    let placeholder = Night(day: day, minutes: 0, provisional: true)
    let report = archiveForTests([placeholder])
    let pending = reminder.missingDates(report, now: day.value, calendar: Day.calendar)
    #expect(pending.map(\.expected) == [day])
    let available = archiveForTests([Night(day: day, minutes: 200)])
    #expect(reminder.missingDates(available, now: day.value, calendar: Day.calendar).isEmpty)
    #expect(reminder.missingDates(available, now: day.advanced(1).value, calendar: Day.calendar).first?.expected == day.advanced(7))
    var sample = available
    sample.isSample = true
    #expect(reminder.missingDates(sample, now: day.value, calendar: Day.calendar).isEmpty)
}

@Test func routesAreOptInFailClosedAndHidePairingAndName() throws {
    let report = archiveForTests([Night(day: day, minutes: 430)])
    let profile = MachineProfile(name: "Private bedroom", pairing: UUID(), archive: report)
    let route = MachineRoute(key: profile.routeKey, type: profile.modelType)
    let alternate = MachineRoute(key: profile.routeKey, type: profile.modelType)
    let event = try #require(HomeEvent(archive: report, fields: [.usage]))
    var settings = HomeSettings()
    #expect(event.routed(settings, key: profile.routeKey)?.machine_id == nil)
    settings.machines = [route]
    #expect(event.routed(settings, key: nil) == nil)
    #expect(event.routed(settings, key: "other") == nil)
    let sent = try #require(event.routed(settings, key: profile.routeKey))
    #expect(sent.machine_id == route.token.uuidString)
    #expect(sent.machine_type == "airsense_11")
    let encoded = String(decoding: try JSONEncoder().encode(sent), as: UTF8.self)
    #expect(!encoded.contains(profile.routeKey))
    #expect(!encoded.contains(profile.name))
    settings.machines = [alternate]
    #expect(event.routed(settings, key: profile.routeKey)?.machine_id != sent.machine_id)
    settings.machines?[0].nights = false
    #expect(event.routed(settings, key: profile.routeKey) == nil)
    #expect(HomeEvent(.started).routed(settings, key: profile.routeKey) != nil)
    settings.machines?[0].sessions = false
    #expect(HomeEvent(.ended).routed(settings, key: profile.routeKey) == nil)
    settings.machines?[0].readings = false
    #expect(HomeEvent(connected: true).routed(settings, key: profile.routeKey) == nil)
}

@Test func retriesAndDeliveryFingerprintsAreIsolatedByMachine() throws {
    let a = MachineRoute(key: "a", type: "airsense_11")
    let b = MachineRoute(key: "b", type: "hms_cpap")
    let settings = HomeSettings(machines: [a, b])
    let event = try #require(HomeEvent(archive: archiveForTests([Night(day: day, minutes: 400)]), fields: [.usage]))
    let first = try #require(event.routed(settings, key: "a"))
    let second = try #require(event.routed(settings, key: "b"))
    var box = Outbox()
    for update in [first, second, first] { box.enqueue(update, now: day.value) }
    #expect(box.items.count == 2)
    for key in ["a", "b"] {
        let event = try #require(HomeEvent(.started).routed(settings, key: key))
        box.enqueue(event, now: day.value)
    }
    let end = try #require(HomeEvent(.ended).routed(settings, key: "a"))
    box.enqueue(end, now: day.value)
    #expect(box.items.count == 4)
    #expect(box.items.first { $0.event.event_type == .started }?.event.machine_id == b.token.uuidString)
    let hash = try #require(Outbox.fingerprint(first))
    var restored = Outbox(byMachine: [a.token.uuidString: hash])
    restored.enqueue(first, now: day.value)
    restored.enqueue(second, now: day.value)
    #expect(restored.items.count == 1)
    #expect(restored.items.first?.event.machine_id == b.token.uuidString)
}

@MainActor @Test func localDestinationAndSkipReasonStayOutOfFeedback() throws {
    let history = ActivityHistory()
    history.log(.skipped, route: .assistant, destination: "private-channel", skipReason: .wake, subject: .ended)
    let local = try #require(history.records.first)
    #expect(local.destination == "private-channel")
    #expect(local.skipReason == .wake)
    let feedback = String(decoding: try JSONEncoder().encode(local.diagnostic), as: UTF8.self)
    #expect(!feedback.contains("private-channel"))
    #expect(!feedback.contains("skipReason"))
}

@Test func journalComparesOnlyLoggedCompletedNightsAndClearsEmptyEntries() throws {
    var log = Notebook()
    let nights = [Night(day: day, minutes: 410), Night(day: day.advanced(1), minutes: 370),
                  Night(day: day.advanced(2), minutes: 530), Night(day: day.advanced(3), minutes: 10, provisional: true)]
    log.save(JournalEntry(day: day, tags: ["Travel"]))
    log.save(JournalEntry(day: day.advanced(1), note: "At home"))
    log.save(JournalEntry(day: day.advanced(3), tags: ["Travel"]))
    let result = log.tagged("Travel", in: nights)
    #expect(result.first.map(\.minutes) == [410])
    #expect(result.second.map(\.minutes) == [370])
    log.save(JournalEntry(day: day, note: "   "))
    #expect(log.entries.count == 2)
    #expect(try JSONDecoder().decode(Notebook.self, from: JSONEncoder().encode(log)) == log)
}

@Test func beforeAfterUsesActualNightsAndKeepsLeakTypesSeparate() {
    var nights = (-20...20).map { Night(day: day.advanced($0 * 2), minutes: 240, leak: 12, totalLeak: $0 < 0) }
    nights[19].provisional = true
    nights[21] = Night(day: day.advanced(2), minutes: 0)
    let comparison = NightGroups.change(day, nights: nights)
    #expect(comparison.first.count == 14 && comparison.second.count == 14)
    #expect(comparison.first.last?.day == day.advanced(-4))
    #expect(comparison.second.first?.day == day)
    #expect(comparison.label(.leak) == nil)
    #expect(comparison.label(.usage) != nil)
    let filter = SupplyLog(machine: UUID(), part: "Filter", dates: [day.advanced(-6), day])
    #expect(filter.usage(in: nights) == 20 * 240)
    #expect(filter.usage(in: []) == nil)
}

private actor SentEvents {
    private(set) var items: [HomeEvent] = []
    func record(_ message: HomeMessage) {
        if case .event(let event) = message { items.append(event) }
    }
}

@MainActor @Test func wakingRuleOnlyFiltersStopsAndRespectsDestinationOptIn() async throws {
    let route = MachineRoute(key: "home", type: "airsense_11")
    let settings = HomeSettings(address: "https://example.org/api/webhook/test", sendStart: true, sendEnd: true,
                                machines: [route], wakeWindow: WakeWindow(from: 0, until: 0, minimumMinutes: 120))
    let log = SentEvents()
    let home = HomeSharing(load: { settings }, persist: { _ in }) { _, message in await log.record(message) }
    home.session(active: true, key: "travel")
    home.session(active: true, key: "home")
    while home.busy { await Task.yield() }
    home.session(active: false, key: "home", end: SessionEnd(start: day.value, stop: day.value.addingTimeInterval(120)))
    home.session(active: false, key: "home")
    while home.busy { await Task.yield() }
    #expect(await log.items.map(\.event_type) == [.started])
    home.session(active: false, key: "home", end: SessionEnd(start: day.value, stop: day.value.addingTimeInterval(7200)))
    while home.busy { await Task.yield() }
    let sent = await log.items
    #expect(sent.map(\.event_type) == [.started, .ended])
    #expect(sent.allSatisfy { $0.machine_id == route.token.uuidString })
    var edited = settings
    edited.nickname = "Downstairs"
    #expect(home.save(edited))
    #expect(home.settings?.machines?.first?.token == route.token)
    edited.address = "https://example.org/api/webhook/another"
    #expect(home.save(edited))
    let newToken = try #require(home.settings?.machines?.first?.token)
    #expect(newToken != route.token)
}

@Test func existingPreferencesDecodeWithoutOptingIntoSharingOrWakeFiltering() throws {
    let original = HomeSettings(address: "https://example.org/api/webhook/old", sendEnd: true)
    let data = try JSONEncoder().encode(original)
    let restored = try JSONDecoder().decode(HomeSettings.self, from: data)
    #expect(restored.machines == nil && restored.wakeWindow == nil && restored.sendEnd)
    let start = try #require(HomeEvent(.started).routed(restored, key: "local"))
    #expect(start.machine_id == nil && start.machine_type == nil)
    let screens = BedsideScreens()
    let old = try JSONEncoder().encode(screens)
    let current = BedsideScreens.load(old)
    #expect(current == screens)
}

@Test func undoReplacementRestoresDateAndSpareWithoutOverwritingLaterChanges() throws {
    let day = try #require(Day("2026-12-20"))
    let part = SupplyLog(machine: UUID(), part: "Filter", dates: [day], spares: 2)
    var next = part
    next.replace(on: day.advanced(1), useSpare: true)
    let change = try #require(SupplyLog.Replacement(before: part, after: next))
    var book = Notebook(supplies: [next])
    #expect(book.supplies.first?.spares == 1)
    change.undo(in: &book)
    #expect(book.supplies == [part])
    next.spares = 5
    book.supplies = [next]
    change.undo(in: &book)
    #expect(book.supplies == [next])
    #expect(SupplyLog.Replacement(before: part, after: part) == nil)
}
