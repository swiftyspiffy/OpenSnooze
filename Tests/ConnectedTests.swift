import Foundation
import Testing
@testable import TherapyCore

private let day = Day("2026-12-20")!

private func example(_ source: String = "AirSense", nights: [Night]) -> Archive {
    Archive(source: source, created: day.value, zone: "GMT", nights: nights, device: source)
}

private func timed(_ minutes: Int, start: Int = 0, ahi: Double = 2) -> Night {
    let time = day.value.addingTimeInterval(Double(start) * 60)
    return Night(day: day, minutes: minutes, score: 80, ahi: ahi, leak: 5, timeline: [
        Moment(kind: .maskOn, time: time), Moment(kind: .maskOff, time: time.addingTimeInterval(Double(minutes) * 60))
    ])
}

@Test func upgradesLocalReportsWithTheirProvenance() throws {
    let pair = UUID()
    let old = example(AirSenseSummary.source, nights: [timed(120)])
    let data = try JSONEncoder().encode(AirSenseReport(historyID: pair, archive: old))
    var book = try MachineLibrary.decode(data)
    #expect(book.current == old)
    try book.add(example(AirSenseSummary.source, nights: [timed(80)]), pairing: pair)
    #expect(book.machines.count == 1)
    #expect(book.current == old)
    try book.add(old, pairing: UUID())
    #expect(book.machines.count == 2)
    #expect(book.current?.nights.first?.minutes == 120)
    #expect(try MachineLibrary.decode(JSONEncoder().encode(book)) == book)
    let legacy = try MachineLibrary.decode(JSONEncoder().encode(old))
    #expect(legacy.current == old)
    #expect(legacy.machines.first?.pairing == nil)
}

@Test func existingAirSenseRecordsGainScoresWithoutLosingWidgetSharing() throws {
    let unscored = Night(day: day, minutes: 406, ahi: 1.5, leak: 18, pairs: 3)
    let record = example(AirSenseSummary.source, nights: [unscored])
    let published = try #require(ScoreSnapshot(archive: record))
    let profile = MachineProfile(name: "Home", pairing: UUID(), archive: record)
    struct OldLibrary: Encodable { let machines: [MachineProfile]; let selected: UUID }
    let data = try JSONEncoder().encode(OldLibrary(machines: [profile], selected: profile.id))
    let loaded = try MachineLibrary.decode(data)
    let upgraded = try #require(loaded.current)
    #expect(loaded.selected == profile.id)
    #expect(loaded.machines.first?.pairing == profile.pairing)
    #expect(upgraded.nights.first?.score == 96)
    #expect(published.matchesSavedReport(upgraded))
    #expect(ScoreSnapshot(archive: upgraded)?.score == 96)
    #expect(try MachineLibrary.decode(JSONEncoder().encode(loaded)) == loaded)
    #expect(try Transfer.read(Transfer.backup(record)) == upgraded)
    var changed = upgraded
    changed.nights[0].scoreName = "Imported score"
    #expect(!published.matchesSavedReport(changed))
    changed.nights[0] = Night(day: day.advanced(1), minutes: 406, score: 96, scoreName: AirSenseScore.label)
    #expect(!published.matchesSavedReport(changed))
    var blank = upgraded
    blank.nights.append(Night(day: day.advanced(1), minutes: 0, provisional: true))
    let priorBlank = try #require(ScoreSnapshot(archive: example(AirSenseSummary.source, nights: [blank.nights[1]])))
    #expect(priorBlank.matchesSavedReport(blank))
    #expect(ScoreSnapshot(archive: blank)?.score == 96)
}

@Test func travelAndHomeNightsCoexistWithoutMixingLeakMeasurements() throws {
    var book = MachineLibrary()
    let earlier = Night(day: day.advanced(-1), minutes: 410, leak: 32, totalLeak: true)
    let trip = example("Transcend Micro", nights: [earlier])
    try book.add(trip)
    try book.add(example(nights: [timed(400)]))
    let combined = try #require(book.current)
    #expect(combined.nights.map(\.minutes) == [410, 400])
    #expect(combined.nights.map(\.origin) == ["Transcend Micro", "AirSense"])
    #expect(Measure.leak.average(combined.nights) == nil)
    #expect(Trend.totalLeak.average(combined.nights) == 32)
    #expect(Trend.summary(.leak).average(combined.nights) == 5)
    #expect(try Transfer.read(Transfer.backup(combined)) == combined)
    let csv = try Transfer.read(Transfer.csv(combined))
    #expect(csv.nights.map(\.leakLabel) == ["Total leak", "Leak"])
    book.selected = book.machines[0].id
    #expect(book.current == trip)
    book.remove(book.machines[0].id)
    #expect(book.selected == nil && book.current?.nights.first?.minutes == 400)
}

@Test func inspectingAndResyncingMicroKeepsNewerAirSenseNight() throws {
    let home = example(AirSenseSummary.source, nights: [
        Night(day: day, minutes: 0), Night(day: day.advanced(1), minutes: 433),
        Night(day: day.advanced(2), minutes: 0, provisional: true)
    ])
    let travel = example(TranscendLog.source, nights: [
        Night(day: day.advanced(-1), minutes: 390), Night(day: day, minutes: 404)
    ])
    var book = MachineLibrary()
    try book.add(home, pairing: UUID())
    try book.add(travel)
    let micro = book.machines[1].id
    let equipment = try #require(book.viewing(micro))
    #expect(equipment.current?.latestUsable?.day == day)
    #expect(equipment.reminderScope == micro.uuidString + "-")
    #expect(book.reminderScope.isEmpty)
    #expect(book.selected == nil)

    let repeatRead = try book.preview(travel, target: micro)
    #expect(repeatRead.unchanged == 2)
    let saved = try MachineLibrary.decode(JSONEncoder().encode(repeatRead.book))
    #expect(saved.selected == nil)
    #expect(saved.current?.latestUsable?.day == day.advanced(1))
    #expect(saved.current?.latestUsable?.minutes == 433)
    #expect(saved.current?.nights.first { $0.day == day }?.minutes == 404)
    #expect(try equipment.preview(travel, target: micro).book.selected == micro)
}

@Test func switchingMachineFiltersFollowsLatestOrKeepsABrowsedNight() throws {
    let earlier = day.advanced(-1)
    let trip = example(TranscendLog.source, nights: [Night(day: earlier, minutes: 390), Night(day: day, minutes: 404)])
    var book = MachineLibrary()
    try book.add(trip)
    try book.add(example(AirSenseSummary.source, nights: [
        Night(day: day.advanced(1), minutes: 433), Night(day: day.advanced(2), minutes: 0, provisional: true)
    ]), pairing: UUID())
    let all = try #require(book.current)
    let latest = trip.nightSelection(for: day)
    #expect(all.night(forSelection: latest)?.day == day.advanced(1))
    #expect(trip.night(forSelection: all.nightSelection(for: day.advanced(1)))?.day == day)
    #expect(all.night(forSelection: trip.nightSelection(for: earlier))?.day == earlier)
    #expect(all.night(forSelection: day.iso)?.day == day)
    #expect(all.night(forSelection: day.advanced(-7).iso)?.day == day.advanced(1))
    #expect(all.night(forSelection: day.advanced(2).iso)?.provisional == true)
}

@Test func sameDayOnlyCombinesProvenSeparateSessions() throws {
    var book = MachineLibrary()
    try book.add(example(nights: [timed(120, ahi: 1)]))
    try book.add(example("Micro", nights: [timed(60, start: 140, ahi: 4)]))
    let split = try #require(book.current?.nights.first)
    #expect(split.minutes == 180 && split.ahi == 2)
    #expect(split.score == nil && split.leak == nil)
    #expect(split.intervals.count == 2)
    try book.add(example("Other", nights: [timed(180, start: 10)]))
    #expect(book.current?.nights.first?.minutes == 180)
    #expect(book.current?.nights.first?.origin == "Other · longest report")
    try book.add(example("Import", nights: [Night(day: day, minutes: 209)]))
    #expect(book.current?.nights.first?.minutes == 209)
}

@Test func separateMachinesOfSameKindAndPartialUpdates() throws {
    var book = MachineLibrary()
    var one = timed(40)
    one.provisional = true
    try book.add(example(nights: [one]))
    try book.add(example(nights: [timed(55)]), newProfile: true)
    let id = book.machines[0].id
    book.rename(id, to: "Travel")
    try book.add(example(nights: [timed(95)]), to: id)
    #expect(book.machines[0].archive.nights.first?.minutes == 95)
    #expect(book.machines[1].archive.nights.first?.minutes == 55)
    #expect(book.current?.nights.first?.origin == "Travel · longest report")
}

@Test func summariesExcludeSamplesNamesPairingsAndEmptyPartialDates() throws {
    var report = example("Private device", nights: (-20...0).map { Night(day: day.advanced($0), minutes: 373) })
    report.nights.append(Night(day: day.advanced(1), minutes: 0, provisional: true))
    let snapshot = try #require(PersonalSnapshot(report))
    #expect(snapshot.rows.count == 14 && snapshot.week.count == 7)
    #expect(snapshot.latest.day == day)
    #expect(snapshot.weeklyAverage == "6h 13m")
    #expect(!String(decoding: try JSONEncoder().encode(snapshot), as: UTF8.self).contains("Private"))
    report.isSample = true
    #expect(PersonalSnapshot(report) == nil)
}

@Test func sparseWeeklyUsageDoesNotTurnMissingNightsIntoZero() throws {
    let snapshot = try #require(PersonalSnapshot(example(nights: [
        Night(day: day.advanced(-3), minutes: 0), timed(480)
    ])))
    #expect(snapshot.week.compactMap { $0 }.count == 2)
    #expect(snapshot.weeklyAverage == "4h 0m")
}

@Test func filtersChecksBreaksAndLateConfirmations() throws {
    var filter = SessionFilter()
    func see(_ value: Bool?, _ seconds: Int) -> Bool? {
        filter.observe(value, at: day.value.addingTimeInterval(Double(seconds)), minimum: 30, grace: 300)
    }
    #expect(see(false, 0) == nil)
    #expect(see(true, 10) == nil)
    #expect(see(false, 20) == nil && filter.since == nil)
    #expect(see(true, 40) == nil)
    #expect(see(true, 70) == true)
    #expect(see(false, 75) == nil)
    #expect(see(true, 95) == nil)
    #expect(filter.since == day.value.addingTimeInterval(40))
    #expect(see(false, 500) == nil)
    filter = try JSONDecoder().decode(SessionFilter.self, from: JSONEncoder().encode(filter))
    #expect(see(false, 800) == false)
    #expect(see(false, 820) == nil)
    #expect(see(true, 900) == nil)
    #expect(see(true, 1900) == nil)
    #expect(see(nil, 1950) == nil)
    #expect(see(false, 2000) == nil)
}

@Test func bedsideClockSurvivesBriefDropsAcrossNoonWithoutReplayingRoutines() throws {
    let start = try Date("2025-01-02T05:20:00-08:00", strategy: .iso8601)
    let end = try Date("2025-01-02T12:05:00-08:00", strategy: .iso8601)
    var filter = SessionFilter()
    filter.reset(false, at: start.addingTimeInterval(-20))
    #expect(filter.observe(true, at: start, minimum: 0, grace: 0) == true)
    for offset: TimeInterval in [400, 23_996] {
        let drop = start.addingTimeInterval(offset)
        let resume = drop.addingTimeInterval(2)
        filter.reset(true, at: resume, interruptedAt: drop)
        #expect(filter.observe(true, at: resume, minimum: 0, grace: 0) == nil)
        #expect(filter.since == start)
    }
    #expect(filter.observe(false, at: end, minimum: 0, grace: 0) == false)
    #expect(filter.since == nil)
}

@Test func bedsideClockResetsOnUncertainOrEndedSessions() {
    let start = day.value
    let drop = start.addingTimeInterval(420)
    var filter = SessionFilter()
    filter.reset(true, at: start)
    #expect(SessionFilter.isBriefDrop(drop, now: drop.addingTimeInterval(2)))
    #expect(!SessionFilter.isBriefDrop(drop, now: drop.addingTimeInterval(-1)))
    let later = drop.addingTimeInterval(SessionFilter.reconnectGrace)
    #expect(!SessionFilter.isBriefDrop(drop, now: later))
    filter.reset(true, at: later, interruptedAt: drop)
    #expect(filter.since == later)
    filter.reset(false, at: later.addingTimeInterval(5), interruptedAt: later)
    #expect(filter.since == nil)
    filter.reset(true, at: later.addingTimeInterval(10))
    #expect(filter.since == later.addingTimeInterval(10))
    filter.reset(nil, at: later.addingTimeInterval(15), interruptedAt: later.addingTimeInterval(12))
    #expect(filter.since == nil)
}

@Test func recoveryOnlyWhileIdleAndWithPermission() {
    var monitor = AirSenseMonitor()
    let now = day.value.addingTimeInterval(3600)
    monitor.observe(false, continuous: false, now: now)
    #expect(!monitor.needsRecovery(now: now))
    monitor.setAutomatic(true)
    #expect(monitor.needsRecovery(now: now))
    monitor.recovered(example(AirSenseSummary.source, nights: [timed(40)]), now: now)
    #expect(!monitor.needsRecovery(now: now))
    #expect(monitor.needsRecovery(now: now.addingTimeInterval(901)))
    monitor.observe(true, continuous: true, now: now)
    #expect(!monitor.needsRecovery(now: now.addingTimeInterval(901)))
}

@Test func liveUnitsIgnoreInvalidAndUnavailableReadings() throws {
    let reading = try #require(LiveReadings([["MaskPressure-100hz": [0, 12.5], "Leak-50hz": [0.25],
                                             "RespiratoryRate": [true], "TidalVolume": [0.4], "MinuteVentilation": [NSNull()]]]))
    #expect(reading.leak == 15 && reading.pressure == 12.5 && reading.tidal == 400)
    #expect(reading.rate == nil && reading.ventilation == nil)
    #expect(LiveReadings([["Leak-50hz": [false, -0.5] as [Any]]]) == nil)
    let message = HomeMessage.event(.init(live: reading))
    let settings = HomeSettings(route: .mqtt, address: "mqtts://broker.example.org", sendLive: true)
    let publication = try message.publication(for: settings)
    #expect(publication.topic == settings.baseTopic + "/live" && !publication.retain)
    let payload = try JSONDecoder().decode(HomeEvent.self, from: publication.body)
    #expect(payload.live_leak_l_min == 15 && payload.leak_l_min == nil)
    let setup = try HomeMessage.addSensors.publication(for: settings)
    #expect(String(decoding: setup.body, as: UTF8.self).contains("pressure_cm_h2o"))
}

private actor EventLog {
    var events = [HomeEvent]()
    func append(_ message: HomeMessage) {
        if case .event(let event) = message { events.append(event) }
    }
}

@MainActor @Test func retrySurvivesRelaunchAndKeepsTheSameID() async throws {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appending(path: "queue.json")
    let settings = HomeSettings(address: "https://example.org/api/webhook/secret", fields: [.ahi], sendNights: true)
    let log = EventLog()
    var first: HomeSharing? = HomeSharing(load: { settings }, persist: { _ in }, file: url) { _, message in
        await log.append(message)
        throw HomeProblem.delivery
    }
    let report = example(nights: [timed(410)])
    first?.installed(report)
    while first?.busy == true { await Task.yield() }
    #expect(first?.queued == 1)
    first = nil
    let second = HomeSharing(load: { settings }, persist: { _ in }, file: url) { _, message in await log.append(message) }
    #expect(second.queued == 1)
    second.resume(force: true)
    while second.busy { await Task.yield() }
    #expect(second.queued == 0)
    second.installed(report)
    #expect(!second.busy)
    let events = await log.events
    #expect(events.count == 2 && events.first?.event_id != nil)
    #expect(events.first?.event_id == events.last?.event_id)
    #expect(events.last?.usage_minutes == nil && events.last?.ahi == 2)
    let stored = try String(contentsOf: url, encoding: .utf8)
    #expect(!stored.contains("secret") && !stored.contains("ahi"))
}

@MainActor @Test func consentChangesDiscardRetriesAndManualSendsNeverReplay() async throws {
    let settings = HomeSettings(address: "https://example.org/api/webhook/secret", sendNights: true, sendStart: true)
    let home = HomeSharing(load: { settings }, persist: { _ in }) { _, _ in throw HomeProblem.delivery }
    home.send(.event(.init(.test)))
    while home.busy { await Task.yield() }
    #expect(home.queued == 0)
    home.session(active: true)
    while home.busy { await Task.yield() }
    #expect(home.queued == 1)
    home.session(active: false)
    #expect(home.queued == 0)
    home.installed(example(nights: [timed(300)]))
    while home.busy { await Task.yield() }
    #expect(home.queued == 1)
    var revised = settings
    revised.fields = [.score]
    #expect(home.save(revised))
    #expect(home.queued == 0)
}

@MainActor @Test func expiredSessionEventsStayDiscardedOnRelaunch() throws {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appending(path: "queue.json")
    var queue = Outbox()
    queue.enqueue(HomeEvent(.started), now: .now.addingTimeInterval(-91))
    try LocalFile.save(queue, to: url)
    let settings = HomeSettings(address: "https://example.org/api/webhook/secret", sendStart: true)
    let home = HomeSharing(load: { settings }, persist: { _ in }, file: url) { _, _ in Issue.record("Replayed a stale routine") }
    home.resume()
    #expect(!home.busy && home.queued == 0)
}

@MainActor @Test func activityNamesAreOptionalAndBounded() {
    let history = ActivityHistory()
    for _ in 0...ActivityHistory.limit { history.log(.sent, route: .mqtt) }
    #expect(history.records.count == ActivityHistory.limit && history.diagnostics.count == history.records.count)
    #expect(history.diagnostics.allSatisfy { $0.kind == .sent && $0.route == .mqtt })
    history.clear()
    #expect(history.records.isEmpty)
}

@MainActor @Test func destinationsKeepIndependentOptInsAndQueueFailures() async throws {
    let log = EventLog()
    let address = "https://example.org/api/webhook/legacy"
    let legacy = """
        {"route":"Home Assistant","address":"\(address)","username":"","password":"",
         "fields":["AHI"],"sendNights":true,"sendStart":false,"sendEnd":false,"channel":"abc"}
        """
    let one = try JSONDecoder().decode(HomeSettings.self, from: Data(legacy.utf8))
    #expect(one.sendLive == nil && one.sendConnection == nil)
    let two = HomeSettings(route: .mqtt, address: "mqtts://broker.example.org", fields: [.usage], sendNights: true)
    let failed = HomeSharing(load: { one }, persist: { _ in }) { _, message in
        await log.append(message)
        throw HomeProblem.delivery
    }
    let success = HomeSharing(load: { two }, persist: { _ in }) { _, message in await log.append(message) }
    for sender in [failed, success] { sender.installed(example(nights: [timed(240)])) }
    while failed.busy || success.busy { await Task.yield() }
    #expect(failed.queued == 1 && success.queued == 0)
    let events = await log.events
    #expect(events.count == 2)
    #expect(events.contains { $0.usage_minutes == 240 && $0.ahi == nil })
    #expect(events.contains { $0.usage_minutes == nil && $0.ahi == 2 })
    failed.cancel()
}

@MainActor @Test func liveDeliveryIsOptInThrottledAndDoesNotQueue() async throws {
    let log = EventLog()
    var settings = HomeSettings(route: .mqtt, address: "mqtts://broker.example.org")
    let home = HomeSharing(load: { settings }, persist: { _ in }) { _, message in
        await log.append(message)
        throw HomeProblem.delivery
    }
    let sample = try #require(LiveReadings([["RespiratoryRate": [15]]]))
    home.live(sample)
    #expect(!home.busy)
    settings.sendLive = true
    #expect(home.save(settings))
    home.live(sample)
    while home.busy { await Task.yield() }
    home.live(sample)
    #expect(!home.busy && home.queued == 0)
    #expect(await log.events.count == 1)
}

@Test func changedNightSupersedesPartialAndKeepsSelectedDataOnly() throws {
    let now = Date.now
    var queue = Outbox()
    var record = timed(100)
    record.provisional = true
    let partial = try #require(HomeEvent(archive: example(nights: [record]), fields: [.usage]))
    let final = try #require(HomeEvent(archive: example(nights: [timed(300)]), fields: [.usage]))
    queue.enqueue(partial, now: now)
    queue.enqueue(final, now: now)
    #expect(queue.items.count == 1)
    let item = try #require(queue.items.first)
    #expect(item.event.usage_minutes == 300 && item.event.partial == false)
    #expect(item.expires == now.addingTimeInterval(86400))
    let request = try item.event.request(to: HomeSettings(address: "https://example.org/api/webhook/test"))
    #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == item.event.event_id?.uuidString)
}

private func airHistory(_ days: Range<Int>) -> Archive {
    let nights = days.map { offset in
        let date = day.advanced(offset)
        return Night(day: date, minutes: 360, ahi: 1.5, leak: 5, pairs: 1, timeline: [
            Moment(kind: .maskOn, time: date.value),
            Moment(kind: .maskOff, time: date.value.addingTimeInterval(21600))
        ], provisional: false)
    }
    return example(AirSenseSummary.source, nights: nights)
}

@Test func rollingAirSenseHistorySurvivesPairingAndBackupChanges() throws {
    let first = UUID(), second = UUID()
    var book = try MachineLibrary.decode(JSONEncoder().encode(airHistory(0..<14)))
    let original = book.machines[0].id
    let legacy = try book.add(airHistory(0..<14), pairing: first)
    #expect(legacy == .legacy)
    let repaired = try book.add(airHistory(1..<15), pairing: second)
    #expect(repaired == .newPairing)
    #expect(book.backupMatches(try Transfer.validated(airHistory(0..<14))).first?.id == original)
    try book.add(airHistory(0..<14))
    try book.add(airHistory(2..<16), pairing: second)
    #expect(book.machines.count == 1)
    #expect(book.machines.first?.id == original && book.machines.first?.pairing == second)
    #expect(book.current?.nights.count == 16)
}

@Test func repairsBuild14DuplicateWithoutLosingSelectionSamplesOrOlderDates() throws {
    let current = UUID()
    var early = airHistory(0..<14)
    early.nights[2].traces = [Trace(name: "Leak", unit: "L/min", points: [.init(time: early.nights[2].day.value, value: 2)])]
    let one = MachineProfile(name: "Bedside", pairing: UUID(), archive: early)
    let two = MachineProfile(name: AirSenseSummary.source + " 2", pairing: current, archive: airHistory(1..<15))
    struct Previous: Encodable { let machines: [MachineProfile]; let selected: UUID }
    var book = try MachineLibrary.decode(JSONEncoder().encode(Previous(machines: [one, two], selected: two.id)))
    let fixed = try book.consolidate(activePairing: current)
    #expect(fixed)
    #expect(book.selected == one.id && book.machines.count == 1)
    #expect(book.machines.first?.pairing == current && book.machines.first?.name == "Bedside")
    #expect(book.current?.nights.count == 15)
    #expect(book.current?.nights[2].traces == early.nights[2].traces)
    let again = try book.consolidate(activePairing: current)
    #expect(!again)
    #expect(try MachineLibrary.decode(JSONEncoder().encode(book)) == book)
}

@Test func refusesAmbiguousOrConflictingHistoryEvenOnSameModel() throws {
    let original = airHistory(0..<14)
    var conflict = original
    conflict.nights[6].ahi = 9
    var noTimes = original
    for i in noTimes.nights.indices { noTimes.nights[i].timeline = nil }
    var otherZone = original
    otherZone.zone = "America/Los_Angeles"
    for fresh in [conflict, noTimes, otherZone, airHistory(13..<27)] {
        var book = MachineLibrary()
        let active = UUID()
        try book.add(original, pairing: UUID())
        try book.add(fresh, pairing: active)
        let fixed = try book.consolidate(activePairing: active)
        #expect(!fixed && book.machines.count == 2)
    }
    var book = MachineLibrary()
    let current = UUID()
    try book.add(original, pairing: current)
    try book.add(original, newProfile: true)
    let fixed = try book.consolidate(activePairing: current)
    #expect(!fixed && book.machines.count == 2)
}

@MainActor @Test func enablingConnectionSharingPublishesOnlyKnownLinkAndRefreshesIt() async throws {
    let log = EventLog()
    var settings = HomeSettings(address: "https://example.org/api/webhook/secret", sendStart: true, sendEnd: true)
    let home = HomeSharing(load: { settings }, persist: { _ in }) { _, message in await log.append(message) }
    home.connection(true)
    #expect(!home.busy && home.queued == 0)
    settings.sendConnection = true
    #expect(home.save(settings))
    while home.busy { await Task.yield() }
    home.connection(true)
    #expect(!home.busy)
    home.connection(true, refresh: true, now: Date.now.addingTimeInterval(30))
    while home.busy { await Task.yield() }
    home.connection(false)
    while home.busy { await Task.yield() }
    settings.sendConnection = false
    #expect(home.save(settings))
    home.connection(true)
    let events = await log.events
    #expect(events.map(\.connected) == [true, true, false])
    #expect(events.allSatisfy { $0.event_type == .connection && $0.event_id != nil })
}

@MainActor @Test func linkChangesReplaceOnlyPendingLinkAndPreserveSessionRetries() async throws {
    let log = EventLog()
    let settings = HomeSettings(address: "https://example.org/api/webhook/secret", sendStart: true, sendEnd: true, sendConnection: true)
    let home = HomeSharing(load: { settings }, persist: { _ in }) { _, message in
        await log.append(message)
        if await log.events.count <= 3 { throw URLError(.timedOut) }
    }
    home.session(active: true)
    while home.busy { await Task.yield() }
    home.connection(false)
    while home.busy { await Task.yield() }
    #expect(home.queued == 2)
    home.connection(true)
    while home.busy { await Task.yield() }
    #expect(home.queued == 2)
    home.resume(force: true)
    while home.busy { await Task.yield() }
    let events = await log.events
    #expect(home.queued == 0 && events.count == 5)
    #expect(events.suffix(2).map(\.event_type) == [.started, .connection])
    #expect(events[0].event_id == events[3].event_id)
    #expect(events[2].event_id == events[4].event_id && events[4].connected == true)
}

@MainActor @Test func neverReplaysOldBluetoothLinkAfterProcessRestart() throws {
    let dir = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: dir) }
    let url = dir.appending(path: "pending.json")
    var queue = Outbox()
    queue.enqueue(.init(connected: true), now: .now)
    try LocalFile.save(queue, to: url)
    let settings = HomeSettings(address: "https://example.org/api/webhook/secret", sendConnection: true)
    let home = HomeSharing(load: { settings }, persist: { _ in }, file: url) { _, _ in Issue.record("Stale Bluetooth state") }
    home.resume()
    #expect(!home.busy && home.queued == 0)
}

@Test func sharedScoresRetainSourceWithoutCopyingFreeText() throws {
    for (name, source) in [("Estimated score", ScoreSource.estimated), ("CpapDash index", .dashboard),
                           ("AirMini score", .mini), ("Private label", .imported)] {
        let archive = example("Other", nights: [Night(day: day, minutes: 130, score: 75, scoreName: name, provisional: true)])
        let widget = try #require(ScoreSnapshot(archive: archive))
        let watch = try #require(PersonalSnapshot(archive))
        #expect(widget.source == source && widget.partial == true)
        #expect(watch.latest.source == source && watch.latest.partial)
        let encoded = try JSONEncoder().encode(watch)
        #expect(!String(decoding: encoded, as: UTF8.self).contains("Private label"))
        let data = try JSONEncoder().encode(widget)
        var old = try #require(JSONSerialization.jsonObject(with: data) as? [String:Any])
        old["partial"] = nil
        old["source"] = nil
        let legacy = try JSONDecoder().decode(ScoreSnapshot.self, from: JSONSerialization.data(withJSONObject: old))
        #expect(legacy.matchesSavedReport(archive))
    }
}

@Test func PDFScopeReachesWatchWidgetsAndShortcuts() throws {
    let chart = Night(day: day.advanced(-1), minutes: 360, ahi: 1.2, importedScope: .pdfChart)
    let source = example(MyAirPDF.source, nights: [chart])
    let snapshot = try #require(PersonalSnapshot(source))
    let restored = try JSONDecoder().decode(PersonalSnapshot.self, from: JSONEncoder().encode(snapshot))
    #expect(restored.latest.duration == "Est. 6h 0m")
    #expect(restored.latest.ahiText == "Est. 1.2")
    #expect(restored.latest.readingNote?.contains("PDF") == true)
    #expect(ScoreSnapshot(archive: source)?.scope == .pdfChart)
    let mixed = try #require(PersonalSnapshot(example(nights: [chart, timed(420)])))
    #expect(mixed.weeklyAverage == "Est. 6h 30m")
    #expect(mixed.latest.duration == "7h 0m")
    #expect(mixed.latest.readingNote == nil)
    let old = Night(day: day.advanced(-8), minutes: 300, importedScope: .pdfChart)
    let recent = try #require(PersonalSnapshot(example(nights: [old, timed(420)])))
    #expect(recent.weeklyAverage == "7h 0m")
    #expect(recent.rows.first?.ahiText == "—")
}

@Test func noonScopeAndLegacyWidgetsRoundTrip() throws {
    for scope in [Night.ReadingScope.machineDay, .weightedNoon] {
        let report = example(nights: [Night(day: day, minutes: 374, ahi: 1.2, leak: 4, importedScope: scope)])
        let shared = try #require(PersonalSnapshot(report))
        #expect(shared.latest.scope == scope && shared.latest.readingNote != nil)
        #expect(shared.latest.estimated == false)
        #expect(ScoreSnapshot(archive: report)?.scope == scope)
    }
    let record = example(nights: [timed(390)])
    let personal = try #require(PersonalSnapshot(record))
    let score = try #require(ScoreSnapshot(archive: record))
    let data = try JSONEncoder().encode(personal)
    #expect(!String(decoding: data, as: UTF8.self).contains("scope"))
    #expect(try JSONDecoder().decode(PersonalSnapshot.self, from: data) == personal)
    #expect(try JSONDecoder().decode(ScoreSnapshot.self, from: JSONEncoder().encode(score)) == score)
}

@Test func PDFNotificationsDistinguishMeasuredAndEstimatedFields() {
    let chart = Night(day: day, minutes: 345, ahi: 2.1, importedScope: .pdfChart)
    let missing = Night(day: day, minutes: 345, importedScope: .pdfChart)
    let recorded = timed(375)
    var weekly = AlertRule(.weekly)
    weekly.fields = [.duration, .ahi]
    let message = weekly.text(nights: [recorded, missing])
    #expect(message.body.contains("Est. Usage"))
    #expect(!message.body.contains("Est. AHI"))
    var wake = AlertRule(.summary)
    wake.timing = .ended
    wake.fields = [.duration, .ahi]
    #expect(wake.text(nights: [chart]).body.contains("Est. AHI"))
    #expect(wake.text(nights: [chart]).body.contains("Est. 5h 45m"))
    #expect(!wake.text(nights: [recorded]).body.contains("Est."))
    wake.fields = []
    #expect(!wake.text(nights: [chart]).body.contains("Est."))
}

@Test func importPreviewRequiresAnUnambiguousTargetAndPreservesSelection() throws {
    var book = MachineLibrary()
    let original = example(nights: [timed(400)])
    try book.add(original)
    let first = try #require(book.machines.first?.id)
    book.selected = first
    try book.add(original, newProfile: true)
    let second = try #require(book.machines.last?.id)
    var incoming = original
    incoming.nights = [timed(410), Night(day: day.advanced(1), minutes: 222)]
    #expect(throws: Transfer.Problem.invalid) { try book.preview(incoming) }
    #expect(throws: Transfer.Problem.invalid) { try book.preview(incoming, target: UUID()) }
    let plan = try book.preview(incoming, target: second)
    #expect(plan.added == 1 && plan.updated == 1 && plan.unchanged == 0)
    #expect(plan.machine.id == second && plan.book.selected == first)
    #expect(plan.book.viewing(second)?.current?.nights == incoming.nights)
    #expect(plan.book.viewing(nil)?.selected == nil)
    #expect(plan.book.selected == first)
    #expect(plan.book.viewing(UUID()) == nil)
    #expect(book.machines.last?.archive == original)
    #expect(plan.book.machines.first?.archive == original)
    let repeated = try plan.book.preview(incoming, target: second)
    #expect(repeated.unchanged == 2 && repeated.added == 0 && repeated.updated == 0)
    let separate = try book.preview(incoming, newProfile: true)
    #expect(separate.book.machines.count == 3 && separate.added == 2)
    #expect(separate.machine.keepSeparate == true)
    let shorter = try plan.book.preview(original, target: second)
    #expect(shorter.unchanged == 1 && shorter.updated == 0)
    #expect(throws: Transfer.Problem.invalid) { try book.preview(original, target: second, dashboard: true) }
}

@Test func watchReportKeyAndBlankPartialDays() throws {
    #expect(PersonalSnapshot.reportKey == "report")
    let nights = [Night(day: day.advanced(-2), minutes: 0), Night(day: day.advanced(-1), minutes: 0, provisional: true),
                  timed(420), Night(day: day.advanced(1), minutes: 0, provisional: true)]
    let report = example(nights: nights)
    #expect(Measure.usage.average(nights) == 210)
    #expect(Trend.summary(.usage).average(nights) == 210)
    #expect(report.latestUsable?.day == day)
    let snapshot = try #require(PersonalSnapshot(report))
    #expect(snapshot.rows.map(\.minutes) == [0, 420])
    #expect(snapshot.weeklyAverage == "3h 30m")
    #expect(try Transfer.read(Transfer.backup(report)) == report)

    var book = MachineLibrary()
    try book.add(report)
    try book.add(example("Travel", nights: [Night(day: day.advanced(1), minutes: 0)]))
    let combined = try #require(book.current)
    #expect(combined.latestUsable?.day == day.advanced(1))
    #expect(Measure.usage.average(combined.nights) == 140)
}

@Test func refreshFollowsLatestButRetainsOlderSelectionsAndCorrections() {
    let next = day.advanced(1)
    let latest = Night(day: next, minutes: 500)
    let updated = example(nights: [timed(350), latest])
    #expect(updated.refreshedNight(day, previousLatest: day) == latest)
    #expect(updated.refreshedNight(day, previousLatest: next)?.minutes == 350)
    #expect(updated.refreshedNight(day.advanced(-2), previousLatest: next) == latest)
    #expect(!updated.missingLastNight(now: next.advanced(1).value, after: 480))
    #expect(!updated.missingLastNight(now: next.advanced(2).value, after: 780))
    #expect(updated.missingLastNight(now: next.advanced(2).value, after: 480))
    let blank = example(nights: [Night(day: day, minutes: 0, provisional: true)])
    #expect(blank.missingLastNight(now: next.value, after: 480))
}

@Test func compareOnlyCompatibleReadingsAndNameExportsByDate() {
    let first = Night(day: day, minutes: 400, ahi: 2, leak: 5)
    var second = Night(day: day.advanced(1), minutes: 442, leak: 12, totalLeak: true)
    #expect(Trend.summary(.usage).comparison(second, relativeTo: first) == "+42 min")
    #expect(Trend.summary(.leak).comparison(second, relativeTo: first) == nil)
    #expect(Trend.summary(.events).comparison(second, relativeTo: first) == nil)
    second.importedScope = .pdfChart
    #expect(Trend.summary(.usage).comparison(second, relativeTo: first) == nil)
    #expect(Transfer.filename(from: day, through: second.day, extension: "pdf") == "OpenSnooze 2026-12-20 to 2026-12-21.pdf")
    #expect(Transfer.filename(from: day, through: day, extension: "json") == "OpenSnooze 2026-12-20.json")
}

@Test func activityFiltersIncludeOverlappingFailures() {
    let issue = ActivityRecord(id: UUID(), date: .now, kind: .pairing, route: nil, detail: .rejected)
    let home = ActivityRecord(id: UUID(), date: .now, kind: .response, route: .assistant, http: 503)
    let ok = ActivityRecord(id: UUID(), date: .now, kind: .synced, route: nil, detail: .saved)
    let records = [issue, home, ok]
    #expect(records.filter(ActivityRecord.Filter.errors.includes).map(\.id) == [issue.id, home.id])
    #expect(records.filter(ActivityRecord.Filter.bluetooth.includes).map(\.id) == [issue.id])
    #expect(records.filter(ActivityRecord.Filter.home.includes).map(\.id) == [home.id])
    #expect(records.filter(ActivityRecord.Filter.sync.includes).map(\.id) == [ok.id])
}
