import Foundation
import Testing
@testable import TherapyCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

private let details = AppDetails(version: "1.0", build: "6", system: "iPhone · iOS 18.0")
private let context = ReportContext(screen: .airSense, issue: .pairing)

@Test func productionSupportRequiresTheOfficialArchive() {
    let bundle = "com.swiftyspiffy.OpenSnooze"
    let team = "42P2RC3MX3"
    #expect(SupportAPI.permitsProduction(bundleID: bundle, team: team, action: "install"))
    #expect(!SupportAPI.permitsProduction(bundleID: bundle, team: team, action: "build"))
    #expect(!SupportAPI.permitsProduction(bundleID: "org.example.fork", team: team, action: "install"))
    #expect(!SupportAPI.permitsProduction(bundleID: bundle, team: "OTHERTEAM", action: "install"))
    #expect(!SupportAPI.permitsProduction(bundleID: bundle, team: nil, action: nil))
}

@Test @MainActor func developmentBuildsNeverSubmitOrChangeStoredConsent() async {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let fresh = AppSupport(details: details, defaults: defaults)
    #expect(!fresh.canSubmit)
    #expect(fresh.consent == .declined)
    fresh.chooseMetrics(true)
    #expect(defaults.object(forKey: "metricsChoice") == nil)

    defaults.set(AppSupport.Consent.allowed.rawValue, forKey: "metricsChoice")
    let restored = AppSupport(details: details, defaults: defaults)
    #expect(restored.consent == .declined)
    restored.chooseMetrics(false)
    restored.chooseMetrics(true)
    restored.count(.launches)
    await restored.flush()
    #expect(restored.consent == .declined)
    #expect(defaults.string(forKey: "metricsChoice") == AppSupport.Consent.allowed.rawValue)
    let draft = FeedbackDraft(category: .problem, context: context, app: details, screens: [])
    await #expect(throws: SupportAPI.Failure.unavailable) { try await restored.submit(draft.report) }
}

@Test func supportRequestsNeedANameAndSendOnlyTheRequestedDetails() {
    for request in [SupportRequest.machine, .software] {
        var draft = FeedbackDraft(category: .idea, context: .init(screen: .welcome),
                                  app: details, screens: [.welcome], request: request)
        draft.requestedName = " \n "
        draft.message = " Optional note "
        #expect(!draft.canSend)
        draft.requestedName = " Example "
        #expect(draft.canSend)
        let report = draft.report
        #expect(report.category == .idea)
        #expect(report.message == "\(request.rawValue)\nExample\nOptional note")
        #expect(report.app == nil && report.context == nil && report.recentScreens == nil)
        #expect(report.email == nil && report.logs == nil && report.developerLogs == nil)
        draft.message = ""
        #expect(draft.report.message == "\(request.rawValue)\nExample")
    }
}

@Test func coffeeLinkRequiresTheUSAppStore() {
    #expect(AppSupport.coffeeURL(storefront: "USA")?.absoluteString == "https://buymeacoffee.com/swiftyspiffy")
    for code in [nil, "", "US", "usa", "en_US", "FRA", "DEU", "JPN", "BRA", "RUS", "CAN", "GBR", "ZZZ"] {
        #expect(AppSupport.coffeeURL(storefront: code) == nil)
    }
}

private actor Recorder {
    private(set) var requests: [URLRequest] = []

    func receive(_ request: URLRequest) -> (Data, HTTPURLResponse) {
        requests.append(request)
        return (Data(), HTTPURLResponse(url: request.url!, statusCode: 204, httpVersion: nil, headerFields: nil)!)
    }

    nonisolated var api: SupportAPI { SupportAPI { await self.receive($0) } }
}

private func json(_ request: URLRequest) throws -> [String: Any] {
    #expect(request.httpMethod == "POST")
    #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
    #expect(request.value(forHTTPHeaderField: "User-Agent") == "OpenSnooze")
    #expect(request.value(forHTTPHeaderField: "Accept-Language") == "en")
    #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
    #expect(!request.httpShouldHandleCookies)
    let body = try #require(request.httpBody)
    return try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
}

@Test @MainActor func metricsRequireConsentAndCannotBackfill() async throws {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let recorder = Recorder()
    let support = AppSupport(details: details, defaults: defaults, api: recorder.api)
    #expect(support.consent == .undecided)
    support.viewed(.sleep)
    support.count(.errors)
    await support.flush()
    support.chooseMetrics(false)
    support.count(.samplesOpened)
    await support.flush()
    #expect(await recorder.requests.isEmpty)
    let next = AppSupport(details: details, defaults: defaults, api: recorder.api)
    #expect(next.consent == .declined)
    next.chooseMetrics(true)
    next.count(.samplesOpened)
    next.didConnectMachine(isSample: false)
    next.didSaveImport(isSample: true)
    next.didSaveImport(isSample: false)
    next.count(.errors)
    next.count(.errors)
    await next.flush()
    let requests = await recorder.requests
    #expect(requests.count == 1)
    let request = try #require(requests.first)
    #expect(request.url?.absoluteString == "https://opensnooze.app/api/metrics")
    let payload = try json(request)
    #expect(Set(payload.keys) == ["version", "build", "counts"])
    #expect(payload["version"] as? String == details.version)
    #expect(payload["build"] as? String == details.build)
    let counts = try #require(payload["counts"] as? [String: Int])
    #expect(counts == ["launches": 1, "samplesOpened": 1, "importsSaved": 1, "errors": 2])
    let restored = AppSupport(details: details, defaults: defaults, api: recorder.api)
    #expect(restored.consent == .allowed)
    restored.count(.errors)
    restored.chooseMetrics(false)
    await restored.flush()
    #expect(await recorder.requests.count == 1)
    restored.chooseMetrics(true)
    await restored.flush()
    let last = try #require(await recorder.requests.last)
    #expect(try json(last)["counts"] as? [String: Int] == ["launches": 1])
}

@Test @MainActor func previousConsentDoesNotExpandAndDeclinesAreRespected() async throws {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let recorder = Recorder()
    defaults.set("allowed", forKey: "metricsChoice")
    let support = AppSupport(details: details, defaults: defaults, api: recorder.api)
    #expect(support.consent == .undecided)
    support.viewed(.history)
    support.encountered(.bluetooth)
    await support.flush()
    #expect(await recorder.requests.isEmpty)
    support.chooseMetrics(false)
    #expect(AppSupport(details: details, defaults: defaults, api: recorder.api).consent == .declined)
    support.chooseMetrics(true)
    support.viewed(.sleep)
    support.viewed(.events)
    support.viewed(.airSense)
    support.viewed(.micro)
    support.viewed(.night, counting: .scoreViews)
    support.encountered(.code)
    support.encountered(.pairing)
    await support.flush()
    let first = try #require(await recorder.requests.first)
    let payload = try json(first)
    #expect(Set(payload.keys) == ["version", "build", "counts"])
    #expect(payload["counts"] as? [String: Int] == ["launches": 1, "connectionViews": 2, "scoreViews": 1,
                                               "errors": 2, "pairingErrors": 2])
}

@Test func requestingAReplyPreservesSelectedDetails() throws {
    var draft = FeedbackDraft(category: .problem, context: context, app: details, screens: [.history])
    draft.includeScreens = true
    draft.includeActivity = true
    draft.includeDeveloperLogs = true
    _ = draft.add(.init(kind: .jpeg, data: Data([1,2,3])))
    #expect(!draft.wantsReply && draft.report.email == nil)
    draft.wantsReply = true
    #expect(!draft.canSend)
    draft.email = " tester@example.invalid "
    #expect(!draft.canSend)
    draft.message = "Please help"
    #expect(draft.canSend)
    let snapshot = draft.report
    draft.wantsReply = false
    #expect(draft.report.email == nil && draft.report.attachments != nil && draft.report.context == context)
    #expect(snapshot.email == "tester@example.invalid" && snapshot.context == context)
    #expect(snapshot.app == details && snapshot.recentScreens == [.history])
    #expect(snapshot.attachments?.first?.data == Data([1,2,3]))
}

@Test func mixedFeedbackLimitsAndRemoval() {
    var draft = FeedbackDraft(category: .idea, context: context, app: details, screens: [])
    let clip = FeedbackAttachment(kind: .mp4, data: Data([1]))
    let photo = FeedbackAttachment(kind: .jpeg, data: Data([2]))
    #expect(draft.add(clip) == true)
    #expect(draft.add(clip) == true)
    #expect(draft.add(clip) == false)
    for _ in 0..<8 { #expect(draft.add(photo) == true) }
    #expect(draft.add(photo) == false)
    let reviewed = draft.report
    draft.attachments.removeFirst()
    #expect(draft.canAddVideo)
    #expect(draft.add(photo) == true)
    #expect(draft.add(clip) == false)
    #expect(reviewed.attachments?.filter { $0.kind == .mp4 }.count == 2)
    #expect(draft.attachments.count == 10)
}

@Test @MainActor func feedbackIsIndependentAndOptionalFieldsAreOmitted() async throws {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let recorder = Recorder()
    let support = AppSupport(details: details, defaults: defaults, api: recorder.api)
    support.chooseMetrics(false)
    for screen in [AppScreen.welcome, .night, .history, .library, .equipment, .airSense, .airSense] {
        support.viewed(screen)
    }
    #expect(support.screens.isEmpty)
    for kind in FeedbackKind.allCases {
        var draft = FeedbackDraft(category: kind, context: context, app: details, screens: support.screens)
        #expect(draft.canSend == (kind == .problem))
        #expect(draft.includeApp == (kind == .problem))
        #expect(draft.includeContext == (kind == .problem))
        #expect(!draft.includeScreens)
        draft.includeApp = false
        draft.includeContext = false
        draft.email = " \n "
        draft.message = "   "
        #expect(!draft.canSend)
        draft.message = " My suggestion  "
        #expect(draft.canSend)
        try await support.submit(draft.report)
        let last = try #require(await recorder.requests.last)
        #expect(last.url?.absoluteString == "https://opensnooze.app/api/feedback")
        let payload = try json(last)
        #expect(Set(payload.keys) == ["category", "message"])
        #expect(payload["message"] as? String == "My suggestion")
        #expect(payload["category"] as? String == kind.rawValue)
    }
    #expect(await recorder.requests.count == FeedbackKind.allCases.count)
}

@Test func bugReportUsesOnlyTheReviewedSnapshot() async throws {
    let recorder = Recorder()
    var draft = FeedbackDraft(category: .problem, context: context, app: details, screens: [.welcome, .airSense])
    let first = draft.report
    #expect(first.email == nil && first.attachments == nil && first.recentScreens == nil)
    draft.includeScreens = true
    _ = draft.add(.init(kind: .jpeg, data: Data([1, 2, 3])))
    draft.email = " tester@example.invalid "
    let preview = draft.report
    draft.message = "Unsaved changes"
    draft.includeScreens = false
    draft.attachments.removeAll()
    try await recorder.api.submit(preview)
    let request = try #require(await recorder.requests.first)
    let payload = try json(request)
    #expect(payload["email"] == nil)
    #expect(payload["message"] as? String == "")
    #expect(payload["attachments"] as? [[String: String]] == [["kind": "jpeg", "data": "AQID"]])
    #expect(payload["recentScreens"] as? [String] == ["Welcome", "AirSense 11"])
    #expect(payload["app"] as? [String: String] == ["version": "1.0", "build": "6", "system": details.system])
    #expect(payload["context"] as? [String: String] == ["screen": "AirSense 11", "issue": "Pairing failed"])
    let unknown = FeedbackDraft(category: .problem, context: .init(screen: .night), app: details, screens: [])
    #expect(!unknown.canSend)
    #expect(AppIssue.file(URLError(.badURL)) == .read)
    #expect(AppIssue.file(Transfer.Problem.tooLarge) == .large)
}

@Test func supportRequiresConfirmedDelivery() async throws {
    let report = FeedbackDraft(category: .problem, context: context, app: details, screens: []).report
    func response(_ status: Int, _ text: String = "", redirect: Bool = false) -> SupportAPI {
        SupportAPI { request in
            let url = redirect ? URL(string: "https://example.invalid/")! : request.url!
            return (Data(text.utf8), HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!)
        }
    }
    try await response(204).submit(report)
    await #expect(throws: SupportAPI.Failure.invalidReport) { try await response(400, "Unknown activity.").submit(report) }
    await #expect(throws: SupportAPI.Failure.invalidEmail) { try await response(400, "Enter a valid email address or leave it blank.").submit(report) }
    await #expect(throws: SupportAPI.Failure.rateLimited) { try await response(429).submit(report) }
    try await response(202, #"{"accepted":true}"#).submit(report)
    await #expect(throws: SupportAPI.Failure.unconfirmed) { try await response(200, "<html>").submit(report) }
    await #expect(throws: SupportAPI.Failure.unconfirmed) { try await response(200, #"{"accepted":false}"#).submit(report) }
    await #expect(throws: SupportAPI.Failure.unconfirmed) { try await response(204, redirect: true).submit(report) }
    await #expect(throws: SupportAPI.Failure.tooLarge) { try await response(413).submit(report) }
    await #expect(throws: SupportAPI.Failure.unavailable) { try await response(302).submit(report) }
    await #expect(throws: SupportAPI.Failure.unavailable) { try await response(503).submit(report) }
    let offline = SupportAPI { _ in throw URLError(.notConnectedToInternet) }
    await #expect(throws: URLError.self) { try await offline.submit(report) }
}

@Test @MainActor func firstSavedImportRequestsOneReviewEvenAcrossLaunches() {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let recorder = Recorder()
    func launch() -> AppSupport { AppSupport(details: details, defaults: defaults, api: recorder.api) }
    let support = launch()
    support.chooseMetrics(false)
    support.didSaveImport(isSample: true)
    #expect(!support.takeReviewRequest())
    support.didSaveImport(isSample: false)
    #expect(support.reviewPending)
    let reopened = launch()
    #expect(reopened.takeReviewRequest())
    #expect(!reopened.takeReviewRequest())
    let later = launch()
    later.didConnectMachine(isSample: false)
    later.didSaveImport(isSample: false)
    #expect(!later.reviewPending)
    #expect(!later.takeReviewRequest())
}

@Test @MainActor func firstConnectionCanRequestReviewWithoutSavedNights() {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    func launch() -> AppSupport { AppSupport(details: details, defaults: defaults, api: nil) }

    let support = launch()
    support.didConnectMachine(isSample: true)
    #expect(!support.takeReviewRequest())
    support.didConnectMachine(isSample: false)
    #expect(support.reviewPending)
    let reopened = launch()
    #expect(reopened.takeReviewRequest())
    reopened.didConnectMachine(isSample: false)
    reopened.didSaveImport(isSample: false)
    #expect(!reopened.takeReviewRequest())
    #expect(!launch().reviewPending)
}

@Test @MainActor func nearbySetupNeedsAFirstForegroundSuccessWithRealReports() {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let support = AppSupport(details: details, defaults: defaults, api: nil)
    support.didSyncNearby(first: true, inSetup: false, hasSavedReports: true)
    support.didSyncNearby(first: false, inSetup: true, hasSavedReports: true)
    support.didSyncNearby(first: true, inSetup: true, hasSavedReports: false)
    #expect(!support.reviewPending)
    support.didSyncNearby(first: true, inSetup: true, hasSavedReports: true)
    #expect(support.takeReviewRequest())
    support.didSaveImport(isSample: false)
    #expect(!support.takeReviewRequest())
}

@Test @MainActor func testFlightDoesNotSpendTheFirstStoreReview() {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let beta = AppSupport(details: details, defaults: defaults, api: nil)
    beta.didSaveImport(isSample: false)
    #expect(!beta.takeReviewRequest(isBeta: true))
    let store = AppSupport(details: details, defaults: defaults, api: nil)
    #expect(!store.reviewPending)
    store.didConnectMachine(isSample: false)
    #expect(store.takeReviewRequest())
    #expect(!store.takeReviewRequest())
}

@Test @MainActor func connectingAndSavingShareOneRequestAndRespectPriorInstalls() {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    func launch() -> AppSupport { AppSupport(details: details, defaults: defaults, api: nil) }

    let support = launch()
    support.didSaveImport(isSample: false)
    support.cancelPendingReview()
    #expect(!launch().reviewPending)
    support.didConnectMachine(isSample: false)
    support.didSaveImport(isSample: false)
    #expect(support.takeReviewRequest())
    #expect(!support.takeReviewRequest())
    #expect(defaults.bool(forKey: "firstImportReviewRequested"))
    #expect(!defaults.bool(forKey: "firstImportReviewPending"))

    // Even a stale pending flag from a previous version cannot cause a duplicate.
    defaults.set(true, forKey: "firstImportReviewPending")
    let updated = launch()
    updated.didConnectMachine(isSample: false)
    #expect(!updated.reviewPending)
    #expect(!updated.takeReviewRequest())
}

@Test @MainActor func everyFeedbackTopicIncludesOnlyTheFullReviewedLogWhenSelected() async throws {
    let history = ActivityHistory()
    for _ in 1..<ActivityHistory.limit { history.log(.status, .baseline) }
    history.log(.retry, route: .assistant, subject: .connected,
                error: URLError(.timedOut, userInfo: [NSURLErrorFailingURLStringErrorKey: "https://private.example/secret"]), delay: 5)
    let snapshot = history.diagnostics
    history.log(.disconnected)
    let recorder = Recorder()
    for kind in FeedbackKind.allCases {
        var draft = FeedbackDraft(category: kind, context: context, app: details, screens: [.library])
        draft.message = "Check delivery"
        draft.logs = snapshot
        #expect(draft.report.logs == nil)
        draft.includeActivity = true
        let report = draft.report
        draft.includeActivity = false
        #expect(draft.report.logs == nil)
        try await recorder.api.submit(report)
        let request = try #require(await recorder.requests.last)
        let payload = try json(request)
        let logs = try #require(payload["logs"] as? [[String: Any]])
        #expect(logs.count == ActivityHistory.limit)
        let entry = try #require(logs.first)
        #expect(entry["kind"] as? String == "Waiting to resend")
        #expect(entry["at"] as? String == snapshot[0].at && snapshot[0].at.hasSuffix("Z"))
        #expect(entry["detail"] as? String == "Timed out")
        #expect(entry["route"] as? String == "Home Assistant" && entry["subject"] as? String == "Connected")
        #expect(entry["network"] as? Int == -1001 && entry["delay"] as? Int == 5)
        #expect(logs.last?["kind"] as? String == "AirSense status")
        #expect(!logs.contains { $0["id"] != nil })
        #expect(!String(decoding: request.httpBody ?? Data(), as: UTF8.self).contains("secret"))
    }
}

@Test @MainActor func bedsideFeedbackSurvivesRelaunchWithoutADeveloperRecording() async throws {
    let dir = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: dir) }
    let file = dir.appending(path: "activity.json")
    let history = ActivityHistory(file: file)
    history.log(.bedsideAwake)
    #expect(ActivityHistory(file: file).records.first?.kind == .bedsideAwake)
    history.log(.bedsideReleased, .therapyUnknown)

    let reopened = ActivityHistory(file: file)
    let recorder = Recorder()
    for kind in [FeedbackKind.problem, .other] {
        var draft = FeedbackDraft(category: kind, context: context, app: details, screens: [])
        draft.message = "Screen went dark overnight"
        let withoutLogs = await draft.snapshot(activity: reopened.diagnostics, developer: [])
        #expect(withoutLogs.logs == nil)
        draft.includeActivity = true
        let reviewed = await draft.snapshot(activity: reopened.diagnostics, developer: [])
        try await recorder.api.submit(reviewed)
        let request = try #require(await recorder.requests.last)
        let payload = try json(request)
        #expect(payload["developerLogs"] == nil)
        let logs = try #require(payload["logs"] as? [[String: Any]])
        #expect(logs.compactMap { $0["kind"] as? String } == [ActivityKind.bedsideReleased.rawValue, ActivityKind.bedsideAwake.rawValue])
        #expect(logs.first?["detail"] as? String == "Therapy status unknown")
        #expect(logs.last?["at"] as? String == "1970-01-01T00:00:00.000Z")
        #expect(logs.allSatisfy { Set($0.keys).isSubset(of: ["kind", "detail", "at"]) })
    }
    reopened.clear()
    #expect(ActivityHistory(file: file).records.isEmpty)
}

@Test @MainActor func legacyLogKeepsItsTimeAndRouteAndCanBeCleared() throws {
    let dir = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: dir) }
    let file = dir.appending(path: "activity.json")
    struct Legacy: Encodable { var id = UUID(); var date = Date(timeIntervalSince1970: 100); var kind = "Delivery failed"; var route = "MQTT" }
    try LocalFile.save([Legacy()], to: file)
    let history = ActivityHistory(file: file)
    #expect(history.diagnostics.first?.at == "1970-01-01T00:01:40.000Z")
    #expect(history.diagnostics.first?.route == .mqtt)
    history.log(.response, route: .assistant, subject: .connected, http: 503)
    history.flush()
    let reloaded = ActivityHistory(file: file)
    #expect(reloaded.diagnostics == history.diagnostics && reloaded.records.count == 2)
    reloaded.clear()
    #expect(ActivityHistory(file: file).records.isEmpty)
}

@Test @MainActor func rapidDiagnosticsPersistInOrderWithoutRevivingClearedEvents() throws {
    let dir = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: dir) }
    let file = dir.appending(path: "activity.json")
    let history = ActivityHistory(file: file)
    history.log(.connected)
    for _ in 0..<100 { history.log(.sync, .ready) }
    history.log(.disconnected)
    history.flush()
    let reloaded = ActivityHistory(file: file)
    #expect(reloaded.records.map(\.id) == history.records.map(\.id))
    for _ in 0..<50 { history.log(.watch, .succeeded) }
    history.clear()
    #expect(ActivityHistory(file: file).records.isEmpty)
}

@Test @MainActor func developerRecordingIsTimedBoundedAndClearable() throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appending(path: "developer.json")
    let log = DeveloperLog(file: file)
    log.log(.screen, .ready, screen: .history)
    #expect(log.entries.isEmpty)
    let now = Date.now
    log.start(.short, now: now)
    log.log(.decode, .succeeded, count: 14, since: .now, now: now.addingTimeInterval(899))
    log.log(.screen, .ready, screen: .history, now: now.addingTimeInterval(900))
    log.flush()
    let loaded = DeveloperLog(file: file)
    #expect(loaded.entries == log.entries && loaded.entries.count == 2)
    #expect(loaded.isRecording(at: now.addingTimeInterval(899)))
    #expect(!loaded.isRecording(at: now.addingTimeInterval(900)))
    loaded.stop()
    loaded.log(.file, .failed)
    #expect(loaded.entries.first?.detail == .disabled)
    loaded.clear()
    #expect(DeveloperLog(file: file).entries.isEmpty)
    let memory = DeveloperLog()
    memory.start(.overnight)
    for i in 0...DeveloperLog.limit { memory.log(.match, .pending, count: i) }
    #expect(memory.rolled && memory.entries.count == DeveloperLog.limit)
    #expect(memory.entries.first?.count == DeveloperLog.limit && memory.entries.last?.count == 1)
}

@Test @MainActor func developerFeedbackOnlyUploadsReviewedFieldsWhenSelected() async throws {
    let recorder = Recorder()
    let log = DeveloperLog()
    log.start(.hour)
    log.log(.screen, .ready, screen: .history)
    log.log(.clock, .succeeded, count: 1, since: .now)
    log.log(.decode, .partial, count: 100_001)
    var draft = FeedbackDraft(category: .problem, context: context, app: details, screens: [])
    draft.message = "Example"
    draft.developerLogs = log.entries
    #expect(draft.report.developerLogs == nil)
    draft.includeDeveloperLogs = true
    let review = draft.report
    log.log(.feedback, .requested)
    draft.includeDeveloperLogs = false
    draft.includeActivity = true
    #expect(draft.report.developerLogs == nil)
    try await recorder.api.submit(review)
    let request = try #require(await recorder.requests.first)
    let payload = try json(request)
    #expect(payload["logs"] == nil)
    let steps = try #require(payload["developerLogs"] as? [[String: Any]])
    #expect(steps.count == 4)
    #expect(steps[0]["count"] == nil)
    #expect(Set(steps[1].keys) == ["at", "step", "detail", "count", "elapsedMS"])
    #expect(steps[1]["step"] as? String == "AirSense · Verify clock difference")
    #expect(steps[2]["screen"] as? String == "History")
    #expect(steps[3]["step"] as? String == "App · Recording")
}

@Test @MainActor func routineLifecycleIsNotStoredAsActivity() {
    let history = ActivityHistory()
    for kind in [ActivityKind.launched, .foreground, .background, .unlocked] { history.log(kind) }
    for kind in [ActivityKind.file, .export, .lock, .qr, .feedback, .sleep] {
        history.log(kind, .requested)
        history.log(kind, .succeeded)
        history.log(kind, .cancelled)
    }
    #expect(history.records.isEmpty)
    history.log(.connected)
    history.log(.sleep, .failed, issue: .sleep)
    #expect(history.records.map(\.kind) == [.sleep, .connected])
}

@Test @MainActor func recentDiagnosticsAreVolatileBoundedAndSeparateFromSavedRecordings() throws {
    let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: dir) }
    let file = dir.appending(path: "debug.json")
    let log = DeveloperLog(file: file)
    let start = Date.now
    log.log(.miniOCR, .invalidReport, now: start)
    log.flush()
    #expect(!FileManager.default.fileExists(atPath: file.path))
    #expect(log.entries.isEmpty)
    #expect(log.recentEntries(at: start.addingTimeInterval(7199)).count == 1)
    #expect(log.recentEntries(at: start.addingTimeInterval(7200)).isEmpty)
    for i in 0...DeveloperLog.limit {
        log.log(.sd, .ready, count: i, now: start.addingTimeInterval(1))
    }
    let recent = log.recentEntries(at: start.addingTimeInterval(2))
    #expect(recent.count == DeveloperLog.limit && recent.last?.count == 1)
    log.start(.hour)
    let transfer = log.begin(.review, count: 1)
    log.finish(transfer, .ready)
    log.stop()
    log.log(.checkIn, .rejected)
    log.flush()
    let restored = DeveloperLog(file: file)
    #expect(restored.recentEntries().isEmpty)
    #expect(restored.entries == log.entries)
    #expect(!restored.entries.contains { $0.step == .checkIn || $0.step == .sd })
    let next = restored.begin(.install)
    #expect(restored.recentEntries().first?.operation != log.entries.first { $0.step == .review }?.operation)
    restored.clear()
    restored.finish(next, .saved)
    #expect(restored.entries.isEmpty && restored.recentEntries().isEmpty)
    #expect(DeveloperLog(file: file).entries.isEmpty)
}

@Test @MainActor func reviewedOperationsAreLocalToOneSubmissionAndFrozenForRetry() async throws {
    let log = DeveloperLog()
    _ = log.begin(.launch)
    let first = log.begin(.review)
    let second = log.begin(.write)
    log.finish(first, .ready, count: 0)
    let error = URLError(.timedOut, userInfo: [NSLocalizedDescriptionKey: "PRIVATE", NSURLErrorFailingURLStringErrorKey: "https://private.invalid"])
    log.finish(second, .failure(error), issue: .save)
    log.log(.feedback, .failed)
    var draft = FeedbackDraft(category: .problem, context: context, app: details, screens: [.sleep])
    draft.message = "Synthetic"
    let events = Array(log.recentEntries().dropLast())
    let off = await draft.snapshot(activity: [], developer: events)
    #expect(off.developerLogs == nil && off.logs == nil && off.recentScreens == nil)
    draft.includeDeveloperLogs = true
    let review = await draft.snapshot(activity: [], developer: events)
    let rows = try #require(review.developerLogs)
    #expect(rows.map(\.operation) == [2, 1, 2, 1])
    #expect(rows.first?.issue == .save && rows.first?.detail == .timedOut)
    #expect(rows.first?.isProblem == true && rows[1].count == 0)
    #expect(rows.allSatisfy { $0.at.hasPrefix("1970-01-01T") && $0.step != .feedback })
    log.log(.sleep, .failed)
    draft.includeDeveloperLogs = false
    let edited = await draft.snapshot(activity: [], developer: log.recentEntries())
    #expect(edited.developerLogs == nil)
    let recorder = Recorder()
    try await recorder.api.submit(review)
    try await recorder.api.submit(review)
    let sent = await recorder.requests
    for request in sent {
        let data = try #require(request.httpBody)
        #expect(!String(decoding: data, as: UTF8.self).lowercased().contains("private"))
        let payload = try json(request)
        let logs = try #require(payload["developerLogs"] as? [[String: Any]])
        #expect(logs.count == 4 && logs.first?["operation"] as? Int == 2)
        #expect(payload["logs"] == nil && payload["email"] == nil)
    }
    draft.includeDeveloperLogs = true
    draft.wantsReply = true
    draft.email = "synthetic@example.org"
    let reply = await draft.snapshot(activity: [], developer: events)
    #expect(reply.email == "synthetic@example.org")
    #expect(reply.developerLogs == review.developerLogs && reply.logs == nil)
    #expect(reply.app == review.app && reply.context == review.context)
}

@Test @MainActor func repeatedStatusUpdatesPreserveFailuresAndStillTrackChanges() {
    let log = DeveloperLog()
    let start = Date.now
    log.log(.link, .failed, now: start)
    for i in 0..<2000 {
        log.log(.state, .unchanged, now: start.addingTimeInterval(Double(i)/100))
    }
    log.log(.state, .pending, now: start.addingTimeInterval(20))
    #expect(log.recentEntries(at: start.addingTimeInterval(21)).map(\.detail) == [.pending, .unchanged, .failed])
}

@Test func diagnosticsClassifyFailuresWithoutDescriptions() {
    #expect(ActivityDetail.failure(AirSenseCard.Problem.overlap) == .ambiguous)
    #expect(ActivityDetail.failure(AirSenseCard.Problem.size) == .tooLarge)
    #expect(ActivityDetail.failure(HMS.Failure.empty) == .noHistory)
    #expect(ActivityDetail.failure(TranscendLog.Problem.invalid) == .invalidReport)
    #expect(ActivityDetail.failure(MyAirAccount.Problem.damaged) == .malformed)
    #expect(ActivityDetail.failure(NearbyFailure.interrupted) == .interrupted)
    #expect(ActivityDetail.failure(CocoaError(.fileReadNoPermission)) == .denied)
    #expect(ActivityDetail.failure(CocoaError(.fileWriteOutOfSpace)) == .storage)
}
