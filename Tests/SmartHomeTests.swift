import Foundation
import Testing
@testable import TherapyCore

private func fixture() -> Archive {
    let last = Day("2026-10-18")!
    return Archive(source: "private origin", created: .now, zone: "America/Los_Angeles", nights: [
        Night(day: last.advanced(-1), minutes: 292, ahi: 9.9),
        Night(day: last, minutes: 411, score: 93, ahi: 1.4, leak: 8.5, pairs: 3, provisional: true),
        Night(day: last.advanced(1), minutes: 0, provisional: true)
    ], device: "private device", mask: "private mask")
}

private func jsonObject(_ data: Data) throws -> [String: Any] {
    try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
}

@MainActor @Test func onlyAnExplicitHomeAssistantCheckCanShowAPairingCode() async throws {
    let check = HomeEvent(simulating: .check)
    let code = try #require(HomePairingCode(route: .assistant, event: check, status: 202, header: "001234"))
    #expect(HomePairingCode(route: .webhook, event: check, status: 202, header: "001234") == nil)
    #expect(HomePairingCode(route: .assistant, event: check, status: 200, header: "001234") == nil)
    #expect(HomePairingCode(route: .assistant, event: .init(simulating: .started), status: 202, header: "001234") == nil)
    for invalid in ["1", "1234567", "12a456", "123 45"] {
        #expect(HomePairingCode(route: .assistant, event: check, status: 202, header: invalid) == nil)
    }
    let settings = HomeSettings(address: "https://example.org/api/webhook/secret")
    let home = HomeSharing(load: { settings }, persist: { _ in }) { _, _ in throw code }
    home.sendTest(.check)
    while home.testing { await Task.yield() }
    #expect(home.testResults[.check] == .pairing("001234"))
    #expect(home.problem == nil && home.status == nil && home.queued == 0)
    home.cancel()
    #expect(home.testResults.isEmpty)
}

@Test func homeAssistantRequiresAnExplicitReceipt() {
    let route = HomeRoute.assistant
    #expect(route.responseProblem(status: 204, mimeType: nil) == nil)
    for status in [200, 201, 202] {
        #expect(route.responseProblem(status: status, mimeType: nil) == .unconfirmed)
        #expect(HomeRoute.webhook.responseProblem(status: status, mimeType: nil) == nil)
    }
    for status in [408, 429, 503] {
        #expect(route.responseProblem(status: status, mimeType: nil) == .delivery)
    }
    #expect(route.responseProblem(status: 200, mimeType: "text/html") == .rejected)
    #expect(route.responseProblem(status: 403, mimeType: nil) == .rejected)
    #expect(ActivityDetail.failure(HomeProblem.unconfirmed) == .unconfirmed)
}

@MainActor @Test func unconfirmedHomeAssistantEventsAreNotReplayedOrReportedAsSent() async {
    let log = HomeLog()
    let settings = HomeSettings(address: "https://example.org/api/webhook/secret", sendStart: true)
    let home = HomeSharing(load: { settings }, persist: { _ in }) { _, message in
        await log.record(message)
        throw HomeProblem.unconfirmed
    }
    home.session(active: true)
    while home.busy { await Task.yield() }
    #expect(home.queued == 0 && home.status == nil && home.problem == .unconfirmed)
    home.resume(force: true)
    home.sendTest(.check)
    while home.testing { await Task.yield() }
    #expect(home.testResults[.check] == .failed(.unconfirmed))
    #expect(await log.events == [.started, .test])
    let record = ActivityHistory.shared.records.first { $0.destination == settings.channel && $0.kind == .failed }
    #expect(record?.title == "Delivery unconfirmed")
}

@Test func homeDestinationsConstrainProtocolsAndKeepSecretsOutOfErrors() throws {
    let local = "http://homeassistant.local:8123/api/webhook/private-key"
    #expect(throws: HomeProblem.insecure) { try HomeSettings(address: local).destination() }
    #expect(HomeSettings(address: local).unencrypted)
    _ = try HomeSettings(address: "https://hooks.nabu.casa/private-key").destination()
    _ = try HomeSettings(route: .webhook, address: "https://example.org/incoming?id=private-key").destination()
    _ = try HomeSettings(route: .mqtt, address: "mqtts://broker.example.org:8883").destination()
    #expect(throws: HomeProblem.insecure) { try HomeSettings(route: .mqtt, address: "mqtt://192.168.1.5", username: "home", password: "test").destination() }
    for address in ["https://example.org", "https://example.org/api/webhook/",
                    "https://example.org/api/webhook/trailing/slash", "http://example.org/api/webhook/private-key",
                    "http://10.2.3.4.example.org/api/webhook/private-key", "http://device.local.example.org/api/webhook/private-key",
                    "https://user:private-key@example.org/api/webhook/secret", "file:///api/webhook/private-key",
                    "https://example.org/api/webhook/secret#fragment"] {
        #expect(throws: HomeProblem.self) { try HomeSettings(address: address).destination() }
    }
    for address in ["mqtt://example.org", "mqtt://192.168.2.2:0", "mqtt://127.0.0.1:65536",
                    "mqtts://broker.example.org/topic", "https://broker.example.org", "mqtt://user:secret@host.local"] {
        #expect(throws: HomeProblem.self) { try HomeSettings(route: .mqtt, address: address).destination() }
    }
}

@Test func qrPairingAcceptsOnlyHomeAssistantAddressesAndLeavesSharingOff() throws {
    #expect(HomeSettings.pairingAddress(from: "http://192.0.2.1:8123/api/webhook/code") == nil)
    let local = "https://ha.example.org/api/webhook/" + String(repeating: "ab", count: 32)
    let address = try #require(HomeSettings.pairingAddress(from: " \(local)\n"))
    #expect(address == local)
    let draft = HomeSettings(address: address)
    #expect(!draft.unencrypted)
    #expect(!draft.sendStart && !draft.sendEnd && !draft.sendNights)
    #expect(draft.sendLive != true && draft.sendConnection != true)
    for url in ["https://ha.example.org/api/webhook/ABC-123_456", "https://hooks.nabu.casa/abc-def"] {
        #expect(HomeSettings.pairingAddress(from: url) == url)
    }
    for code in ["", "WIFI:T:WPA;S:test;;", "https://example.org", "http://example.org/api/webhook/key",
                 "https://user:pass@example.org/api/webhook/key", "https://ha.example.org/api/webhook/",
                 "https://ha.example.org/api/webhook/a%2Fb", local + "/more", local + "?extra=1",
                 local + "#fragment", local + "\n" + local, local + String(repeating: "x", count: 2048)] {
        #expect(HomeSettings.pairingAddress(from: code) == nil)
    }
}

@Test func latestNightSharesOnlyChosenReadingsAndReportingDate() throws {
    var archive = fixture()
    let event = try #require(HomeEvent(archive: archive, fields: [.usage, .ahi]))
    let settings = HomeSettings(address: "https://example.org/api/webhook/private-key")
    let request = try event.request(to: settings)
    #expect(request.httpMethod == "POST")
    #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
    let data = try #require(request.httpBody)
    let payload = try jsonObject(data)
    #expect(Set(payload.keys) == Set(["version", "event_type", "time", "date", "partial", "usage_minutes", "ahi"]))
    #expect(payload["date"] as? String == "2026-10-18")
    #expect(payload["event_type"] as? String == "night_saved")
    #expect(payload["partial"] as? Bool == true)
    #expect(payload["usage_minutes"] as? Int == 411)
    #expect(payload["ahi"] as? Double == 1.4)
    #expect(!String(decoding: data, as: UTF8.self).contains("private"))
    #expect(HomeEvent(archive: archive, fields: []) == nil)
    archive.isSample = true
    #expect(HomeEvent(archive: archive, fields: [.usage]) == nil)
}

@Test func totalLeakNeverBecomesMaskLeakAndMissingIsNotZero() throws {
    var archive = fixture()
    archive.nights[1].totalLeak = true
    archive.nights[1].ahi = nil
    archive.nights[1].pairs = 0
    let event = try #require(HomeEvent(archive: archive, fields: Set(HomeMetric.allCases)))
    let payload = try jsonObject(JSONEncoder().encode(event))
    #expect(payload["total_leak_l_min"] as? Double == 8.5)
    #expect(payload["leak_l_min"] == nil)
    #expect(payload["ahi"] == nil)
    #expect(payload["mask_count"] as? Int == 0)
    #expect(payload["score"] as? Int == 93)
}

@Test func mqttDiscoveryIsStableAndHealthDataIsNeverRetained() throws {
    let settings = HomeSettings(route: .mqtt, address: "mqtts://example.org", username: "account", password: "secret")
    let restored = try JSONDecoder().decode(HomeSettings.self, from: JSONEncoder().encode(settings))
    #expect(restored == settings)
    #expect(restored.baseTopic != HomeSettings().baseTopic)
    let setup = try HomeMessage.addSensors.publication(for: restored)
    #expect(setup.retain)
    #expect(setup.topic == settings.discoveryTopic)
    let discovery = try jsonObject(setup.body)
    let sensors = try #require(discovery["components"] as? [String: [String: Any]])
    #expect(sensors.count == 9)
    #expect(Set(sensors.values.compactMap { $0["unique_id"] as? String }).count == sensors.count)
    #expect(sensors["session"]?["platform"] as? String == "event")
    #expect(sensors["ahi"]?["state_topic"] as? String == settings.baseTopic + "/night")
    let text = String(decoding: setup.body, as: UTF8.self)
    #expect(!text.contains("account") && !text.contains("secret") && !text.contains("example.org"))
    let remove = try HomeMessage.removeSensors.publication(for: restored)
    #expect(remove.retain && remove.topic == setup.topic && remove.body.isEmpty)
    let event = try #require(HomeEvent(archive: fixture(), fields: [.usage]))
    let publication = try HomeMessage.event(event).publication(for: settings)
    #expect(!publication.retain && publication.topic == settings.baseTopic + "/night")
    for kind in [HomeEvent.Kind.started, .ended, .test] {
        let message = try HomeMessage.event(HomeEvent(kind)).publication(for: settings)
        #expect(!message.retain)
        #expect(message.topic == settings.baseTopic + (kind == .test ? "/test" : "/session"))
        #expect(Set(try jsonObject(message.body).keys) == Set(["version", "time", "event_type"]))
    }
}

private actor HomeLog {
    var events = [HomeEvent.Kind]()
    func record(_ message: HomeMessage) {
        if case .event(let event) = message { events.append(event.event_type) }
    }
}

@MainActor @Test func smartHomeStartsOffRespectsEventChoicesAndForgets() async throws {
    let log = HomeLog()
    var stored: HomeSettings?
    let home = HomeSharing(load: { nil }, persist: { stored = $0 }) { _, message in await log.record(message) }
    var destination = HomeSettings(address: "https://example.org/api/webhook/private-key")
    #expect(home.save(destination))
    home.session(active: true)
    home.installed(fixture())
    #expect(!home.busy)
    destination.sendNights = true
    destination.sendEnd = true
    #expect(home.save(destination))
    #expect(stored == destination)
    var sample = fixture()
    sample.isSample = true
    home.installed(sample)
    home.session(active: true)
    #expect(!home.busy)
    home.installed(fixture())
    home.session(active: false)
    while home.busy { await Task.yield() }
    #expect(await log.events == [.night, .ended])
    home.session(active: false)
    #expect(home.save(nil))
    home.installed(fixture())
    await Task.yield()
    #expect(stored == nil && !home.busy && home.settings == nil)
    #expect(await log.events == [.night, .ended])
}

@MainActor @Test func homeSendErrorsHideDestinationAndWaitBeforeRetry() async {
    let log = HomeLog()
    var destination = HomeSettings(address: "https://example.org/api/webhook/private-key")
    destination.sendNights = true
    let home = HomeSharing(load: { destination }, persist: { _ in }) { settings, message in
        await log.record(message)
        throw NSError(domain: settings.address, code: -1)
    }
    home.installed(fixture())
    while home.busy { await Task.yield() }
    #expect(home.problem == .delivery)
    #expect(home.problem?.localizedDescription.contains("private-key") == false)
    #expect(await log.events == [.night])
}

@Test func simulatedEventsCoverEveryRouteAndNeverContainSavedReadings() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let examples = HomeTest.allCases.map { HomeEvent(simulating: $0, now: now) }
    #expect(Set(examples.map(\.event_type)) == Set(HomeEvent.Kind.allCases))
    #expect(Set(examples.compactMap(\.event_id)).count == examples.count)
    #expect(Set(examples.compactMap(\.connected)) == [true, false])
    #expect(Set(examples.compactMap(\.partial)) == [true, false])
    let assistant = HomeSettings(address: "https://example.org/api/webhook/private-key")
    let webhook = HomeSettings(route: .webhook, address: "https://example.org/private-flow")
    let broker = HomeSettings(route: .mqtt, address: "mqtts://example.org", username: "private-user", password: "private-pass")
    for event in examples {
        #expect(event.simulated == true && event.time == now.ISO8601Format())
        let message = try HomeMessage.event(event).publication(for: broker)
        #expect(!message.retain)
        let topic = switch event.event_type {
        case .test: "test"
        case .connection: "connection"
        case .live: "live"
        case .started, .ended: "session"
        case .night: "night"
        }
        #expect(message.topic == broker.baseTopic + "/" + topic)
        for destination in [assistant, webhook] {
            let request = try event.request(to: destination)
            #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == event.event_id?.uuidString)
            let body = try #require(request.httpBody)
            #expect(try JSONDecoder().decode(HomeEvent.self, from: body) == event)
            #expect(try JSONDecoder().decode(HomeEvent.self, from: message.body) == event)
            #expect(!String(decoding: body, as: UTF8.self).contains("private"))
        }
        if event.event_type == .night {
            #expect(event.date == Day(local: now).advanced(-1).iso)
            #expect((event.leak_l_min == nil) != (event.total_leak_l_min == nil))
            #expect(event.usage_minutes != nil && event.mask_count != nil && event.ahi != nil)
        } else {
            #expect(event.summary.isEmpty && event.date == nil && event.partial == nil)
        }
        let live = [event.pressure_cm_h2o, event.live_leak_l_min, event.respiratory_rate,
                    event.tidal_volume_ml, event.minute_ventilation_l_min].compactMap { $0 }
        #expect(live.count == (event.event_type == .live ? 5 : 0))
    }
    let actual = try #require(HomeEvent(archive: fixture(), fields: [.usage]))
    #expect(try jsonObject(JSONEncoder().encode(actual))["simulated"] == nil)
}

@MainActor @Test func testsUseOnlyTheSelectedDestinationEvenWithSharingDisabled() async throws {
    let settings = HomeSettings(address: "https://example.org/api/webhook/secret", fields: [])
    let log = HomeLog()
    let home = HomeSharing(load: { settings }, persist: { _ in Issue.record("Test wrote settings") }) { route, message in
        #expect(route == settings)
        guard case .event(let event) = message, event.simulated == true else {
            Issue.record("Sent something other than an example")
            return
        }
        await log.record(message)
    }
    for test in HomeTest.allCases {
        home.sendTest(test)
        home.sendTest(test)
        #expect(home.testing)
        while home.testing { await Task.yield() }
        guard case .sent = home.testResults[test] else { Issue.record("No receipt"); return }
        #expect(home.queued == 0 && !home.busy && home.problem == nil && home.status == nil)
    }
    #expect(await log.events == HomeTest.allCases.map { HomeEvent(simulating: $0).event_type })
    #expect(home.settings == settings)
    home.cancel()
    #expect(home.testResults.isEmpty)
}

@MainActor @Test func failedTestsNeverReplayOrFlushTheRealOutbox() async throws {
    let log = HomeLog()
    let settings = HomeSettings(address: "https://example.org/api/webhook/secret", sendStart: true)
    let home = HomeSharing(load: { settings }, persist: { _ in }) { route, message in
        await log.record(message)
        throw NSError(domain: route.address, code: -1)
    }
    home.session(active: true)
    while home.busy { await Task.yield() }
    #expect(home.queued == 1)
    home.sendTest(.ended)
    while home.testing { await Task.yield() }
    #expect(home.testResults[.ended] == .failed(.delivery))
    #expect(home.queued == 1 && home.problem == .delivery)
    home.resume()
    #expect(!home.busy)
    #expect(home.save(nil))
    home.sendTest(.check)
    #expect(!home.testing)
    #expect(await log.events == [.started, .ended])
}

@MainActor @Test func editingConnectionsPreservesNamesAndIsolatesUndeliveredEvents() async throws {
    var settings = HomeSettings(address: "https://example.org/api/webhook/first", sendNights: true)
    var stored: HomeSettings?
    let home = HomeSharing(load: { settings }, persist: { stored = $0 }) { _, _ in throw HomeProblem.delivery }
    home.installed(fixture())
    while home.busy { await Task.yield() }
    #expect(home.queued == 1)
    settings.nickname = "Bedroom"
    try settings.validateUnique(in: [settings])
    #expect(home.save(settings))
    #expect(home.queued == 1 && stored?.label == "Bedroom")
    settings.address = "https://example.org/api/webhook/second"
    let conflict = HomeSettings(address: "  \(settings.address) ")
    #expect(throws: HomeProblem.duplicate) { try settings.validateUnique(in: [conflict]) }
    #expect(home.save(settings))
    #expect(home.queued == 0 && stored?.sendNights == true && stored?.baseTopic == settings.baseTopic)
    settings.address = "bad url"
    #expect(!home.save(settings))
    #expect(home.settings?.address == "https://example.org/api/webhook/second")
}

@Test @MainActor func insecureDestinationsStayEditableButNeverSend() throws {
    let old = HomeSettings(address: "http://homeassistant.local:8123/api/webhook/example", sendNights: true, sendStart: true)
    let home = HomeSharing(load: { old }, persist: { _ in }, transmit: { _, _ in
        Issue.record("Plaintext traffic must never be sent")
    })
    #expect(home.settings == old)
    #expect(home.problem == .insecure)
    home.session(active: true)
    home.installed(fixture())
    home.sendTest(.check)
    home.resume(force: true)
    #expect(home.queued == 0 && !home.busy)
    #expect(home.testResults[.check] == .failed(.insecure))
    var fixed = old
    fixed.address = "https://ha.example.org/api/webhook/example"
    #expect(home.save(fixed))
    #expect(home.settings?.sendStart == true && home.problem == nil)
}
