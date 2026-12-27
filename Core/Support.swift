import Foundation
import Observation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// Only fixed labels can enter diagnostics. Never pass error text, report fields,
// file names, URLs, machine identifiers or Bluetooth messages into these types.
enum AppScreen: String, Codable, Sendable {
    case welcome = "Welcome", night = "Nightly report", history = "History"
    case equipment = "Equipment", library = "Settings", milestones = "Milestones"
    case events = "Events", calendar = "Calendar", sleep = "Sleep stages"
    case files = "Import from Files", review = "Review import", pdf = "Share PDF"
    case airSense = "AirSense 11", micro = "Transcend Micro", server = "HMS-CPAP"
    case airMini = "AirMini"
    case home = "Smart home"
    case alerts = "Notifications", about = "About", privacy = "Privacy"
}

enum AppIssue: String, Codable, Sendable {
    case open = "Could not open saved report"
    case read = "Could not read file"
    case format = "Unsupported file or invalid records"
    case large = "File too large"
    case save = "Could not save report"
    case remove = "Could not remove report"
    case partial = "Some records were missing"
    case widget = "Widget sharing failed"
    case reminder = "Could not schedule reminder"
    case permission = "Permission unavailable"
    case notification = "Could not send notification"
    case home = "Smart home sharing failed"
    case bluetooth = "Bluetooth connection failed"
    case bluetoothOff = "Bluetooth is off"
    case disconnected = "Connection lost"
    case code = "Code rejected or expired"
    case savedPairing = "Saved pairing rejected"
    case scan = "Device search failed"
    case pairing = "Pairing failed"
    case key = "Could not access saved pairing"
    case deviceRead = "Could not read machine data"
    case server = "Could not load server report"
    case address = "Server address not accepted"
    case live = "Could not check live status"
    case sleep = "Could not load sleep stages"

    static func file(_ error: Error) -> Self {
        switch error {
        case Transfer.Problem.tooLarge, MyAirImport.Problem.tooLarge: .large
        case is Transfer.Problem, is MyAirAccount.Problem, is MyAirPDF.Problem, is MyAirImport.Problem, is TranscendLog.Problem, is AirMiniLog.Problem, is DecodingError: .format
        default: .read
        }
    }
}

struct ReportContext: Codable, Hashable, Sendable, Identifiable {
    let screen: AppScreen
    var issue: AppIssue?
    var id: Self { self }
}

struct AppDetails: Codable, Equatable, Sendable {
    let version: String
    let build: String
    let system: String
}

enum FeedbackKind: String, Codable, CaseIterable, Sendable {
    case problem, idea, question, other
}

enum SupportRequest: String, Sendable {
    case machine = "Machine request"
    case software = "Software or file format request"
}

struct FeedbackAttachment: Encodable, Identifiable, Sendable {
    enum Kind: String, Encodable, Sendable { case jpeg, mp4 }
    static let limit = 10
    static let videoLimit = 2
    static let seconds = 15.0
    static let videoBytes = 12_000_000

    let id = UUID()
    let kind: Kind
    let data: Data

    private enum CodingKeys: CodingKey { case kind, data }
}

struct FeedbackReport: Encodable, Sendable {
    let category: FeedbackKind
    let message: String
    let email: String?
    let context: ReportContext?
    let app: AppDetails?
    let recentScreens: [AppScreen]?
    let logs: [DiagnosticLog]?
    let developerLogs: [DeveloperEntry]?
    let attachments: [FeedbackAttachment]?
}

// The preview and the upload use exactly the same selection.
struct FeedbackDraft {
    var category: FeedbackKind
    let request: SupportRequest?
    var requestedName = ""
    var message = ""
    var powerReport: String?
    var wantsReply = false
    var email = ""
    var includeContext: Bool
    var includeApp: Bool
    var includeScreens = false
    var includeActivity = false
    var logs = [DiagnosticLog]()
    var includeDeveloperLogs = false
    var developerLogs = [DeveloperEntry]()
    var attachments = [FeedbackAttachment]()
    let context: ReportContext
    let app: AppDetails
    let screens: [AppScreen]

    var canAddVideo: Bool { attachments.filter { $0.kind == .mp4 }.count < FeedbackAttachment.videoLimit }

    mutating func add(_ item: FeedbackAttachment) -> Bool {
        guard attachments.count < FeedbackAttachment.limit, item.kind != .mp4 || canAddVideo else { return false }
        attachments.append(item)
        return true
    }

    init(category: FeedbackKind, context: ReportContext, app: AppDetails, screens: [AppScreen],
         request: SupportRequest? = nil) {
        self.request = request
        self.category = request == nil ? category : .idea
        self.context = context
        self.app = app
        self.screens = screens
        includeContext = self.category == .problem
        includeApp = self.category == .problem
    }

    // Preserve intervals between events without sharing wall-clock times.
    // The server accepts RFC 3339, so represent offsets from the Unix epoch.
    mutating func attachLogs(_ activity: [DiagnosticLog], _ developer: [DeveloperEntry]) {
        logs = includeActivity ? Array(activity.lazy.filter { $0.kind != .feedback }.prefix(ActivityHistory.limit)) : []
        developerLogs = includeDeveloperLogs ? Array(developer.lazy.filter { $0.step != .feedback }.prefix(DeveloperLog.limit)) : []
        var numbers = [Int: Int]()
        for index in developerLogs.indices.reversed() {
            guard let key = developerLogs[index].operation else { continue }
            if numbers[key] == nil { numbers[key] = numbers.count + 1 }
            developerLogs[index].operation = numbers[key]
        }
        let style = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        let times = (logs.map(\.at) + developerLogs.map(\.at)).compactMap { try? style.parse($0) }
        guard let first = times.min() else { logs = []; developerLogs = []; return }
        func relative(_ raw: String) -> String {
            let date = (try? style.parse(raw)) ?? first
            return Date(timeIntervalSince1970: date.timeIntervalSince(first)).ISO8601Format(style)
        }
        for i in logs.indices { logs[i].at = relative(logs[i].at) }
        for i in developerLogs.indices { developerLogs[i].at = relative(developerLogs[i].at) }
    }

    // The exact value shown for review is also the value retried on failure.
    // Parsing and rebasing up to 4,000 timestamps stays off the main actor.
    func snapshot(activity: [DiagnosticLog], developer: [DeveloperEntry]) async -> FeedbackReport {
        await Task.detached(priority: .userInitiated) {
            var copy = self
            copy.attachLogs(activity, developer)
            return copy.report
        }.value
    }

    static func elapsed(_ value: String) -> String {
        guard let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(value) else { return "—" }
        let ms = Int((date.timeIntervalSince1970 * 1000).rounded())
        return String(format: "+%02d:%02d:%02d.%03d", ms / 3600000, ms / 60000 % 60, ms / 1000 % 60, ms % 1000)
    }

    private var name: String { requestedName.trimmingCharacters(in: .whitespacesAndNewlines) }

    var report: FeedbackReport {
        let contact = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = request.map { [$0.rawValue, name, note].filter { !$0.isEmpty }.joined(separator: "\n") } ?? note
        let message = [body, powerReport ?? ""].filter { !$0.isEmpty }.joined(separator: "\n\n")
        return FeedbackReport(category: category, message: message,
                              email: wantsReply && !contact.isEmpty ? contact : nil, context: includeContext ? context : nil,
                              app: includeApp ? app : nil, recentScreens: includeScreens ? screens : nil,
                              logs: includeActivity ? logs.filter { $0.kind != .feedback } : nil,
                              developerLogs: includeDeveloperLogs && !developerLogs.isEmpty ? developerLogs.filter { $0.step != .feedback } : nil,
                              attachments: attachments.isEmpty ? nil : attachments)
    }

    var canSend: Bool {
        if wantsReply {
            guard report.email != nil else { return false }
            if request == nil && message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return false }
        }
        if report.message.unicodeScalars.count > 5000 { return false }
        if request != nil { return !name.isEmpty }
        return !report.message.isEmpty || (category == .problem && report.context?.issue != nil)
    }
}

// The only vocabulary the metrics endpoint accepts. Never derive keys from
// a screen title, a machine, an error description, or user input.
enum AppCount: String, CaseIterable, Sendable {
    case launches, samplesOpened, importsSaved, errors
    case welcomeViews, reportViews, historyViews, calendarViews, equipmentViews, settingsViews
    case connectionViews, importReviews, exportViews, automationViews, notificationViews
    case milestoneViews, aboutViews, privacyViews, scoreViews, metricViews, detailViews
    case fileErrors, formatErrors, storageErrors, bluetoothErrors, pairingErrors
    case connectionErrors, syncErrors, sharingErrors, notificationErrors, permissionErrors, widgetErrors

    static func view(_ screen: AppScreen) -> Self? {
        switch screen {
        case .welcome: .welcomeViews
        case .night: .reportViews
        case .history: .historyViews
        case .equipment: .equipmentViews
        case .library: .settingsViews
        case .calendar: .calendarViews
        case .milestones: .milestoneViews
        case .airSense, .micro, .airMini, .server: .connectionViews
        case .review: .importReviews
        case .pdf: .exportViews
        case .home: .automationViews
        case .alerts: .notificationViews
        case .about: .aboutViews
        case .privacy: .privacyViews
        case .sleep, .events, .files: nil
        }
    }

    static func failure(_ issue: AppIssue) -> Self {
        switch issue {
        case .read, .large: .fileErrors
        case .format, .partial: .formatErrors
        case .open, .save, .remove, .key: .storageErrors
        case .bluetooth, .bluetoothOff, .scan: .bluetoothErrors
        case .pairing, .code, .savedPairing: .pairingErrors
        case .disconnected, .live, .address: .connectionErrors
        case .deviceRead, .server, .sleep: .syncErrors
        case .home: .sharingErrors
        case .notification, .reminder: .notificationErrors
        case .permission: .permissionErrors
        case .widget: .widgetErrors
        }
    }
}

private struct MetricBatch: Encodable, Sendable {
    let version: String
    let build: String
    let counts: [String: Int]
}

struct SupportAPI: Sendable {
    enum Failure: Error { case unavailable, tooLarge, unconfirmed, invalidEmail, invalidReport, rateLimited }
    private struct Receipt: Decodable { let accepted: Bool }
    private let upload: @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

    init(upload: @escaping @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)) {
        self.upload = upload
    }

    // Xcode archives use the install action. A normal Run (even in Release)
    // or a fork using its own team or bundle ID should never submit to us.
    static func permitsProduction(bundleID: String?, team: String?, action: String?) -> Bool {
        bundleID == "com.swiftyspiffy.OpenSnooze" && team == "42P2RC3MX3" && action == "install"
    }

    static let appDefault: Self? = {
        #if DEBUG || SWIFT_PACKAGE || targetEnvironment(simulator) || !os(iOS)
        return nil
        #else
        let app = Bundle.main
        guard permitsProduction(bundleID: app.bundleIdentifier,
                                team: app.object(forInfoDictionaryKey: "OpenSnoozeTeam") as? String,
                                action: app.object(forInfoDictionaryKey: "OpenSnoozeBuildAction") as? String)
        else { return nil }
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 35
        // Keep voluntary support messages and anonymous counts in separate
        // connection pools. Neither session stores credentials or cookies.
        let metrics = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 180
        let feedback = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        return Self { request in
            let session = request.url?.lastPathComponent == "metrics" ? metrics : feedback
            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse else { throw Failure.unconfirmed }
            return (data, response)
        }
        #endif
    }()

    func submit(_ report: FeedbackReport) async throws {
        try await post(report, to: "feedback")
    }

    fileprivate func send(_ batch: MetricBatch) async throws {
        try await post(batch, to: "metrics")
    }

    private func post(_ payload: some Encodable, to route: String) async throws {
        var request = URLRequest(url: URL(string: "https://opensnooze.app/api/")!.appendingPathComponent(route))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("OpenSnooze", forHTTPHeaderField: "User-Agent")
        request.setValue("en", forHTTPHeaderField: "Accept-Language")
        request.httpShouldHandleCookies = false
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        request.httpBody = try encoder.encode(payload)
        try Task.checkCancellation()
        let (data, response) = try await upload(request)
        guard response.url == request.url else { throw Failure.unconfirmed }
        if response.statusCode == 400 && route == "feedback" {
            if String(decoding: data.prefix(128), as: UTF8.self).hasPrefix("Enter a valid email address") {
                throw Failure.invalidEmail
            }
            throw Failure.invalidReport
        }
        if response.statusCode == 429 { throw Failure.rateLimited }
        if response.statusCode == 413 { throw Failure.tooLarge }
        guard (200..<300).contains(response.statusCode) else { throw Failure.unavailable }
        // A parking page or a catch-all HTML response is not a delivery receipt.
        guard response.statusCode == 204 || (try? JSONDecoder().decode(Receipt.self, from: data))?.accepted == true
        else { throw Failure.unconfirmed }
    }
}

@MainActor @Observable final class AppSupport {
    // This is a plain external link. No other storefront is opted into a payment program.
    nonisolated static func coffeeURL(storefront: String?) -> URL? {
        guard storefront == "USA" else { return nil }
        return URL(string: "https://buymeacoffee.com/swiftyspiffy")
    }

    // Reconfirm the wider scope with people who opted into the original four
    // counts. A previous refusal remains a refusal.
    enum Consent: String { case undecided, declined, allowed = "allowedFeatureCounts" }
    private let defaults: UserDefaults
    private let api: SupportAPI?
    var canSubmit: Bool { api != nil }
    let details: AppDetails
    private(set) var consent: Consent
    var screens: [AppScreen] {
        let log = DeveloperLog.shared
        guard log.isRecording() else { return [] }
        return log.entries.lazy.compactMap(\.screen).prefix(5).reversed()
    }
    // Keep the original import keys so updates never ask the same installation twice.
    private static let pendingKey = "firstImportReviewPending"
    private static let requestedKey = "firstImportReviewRequested"
    private(set) var reviewPending: Bool
    private var counts: [String: Int] = [:]
    private var delivery: Task<Void, Never>?

    init(details: AppDetails, defaults: UserDefaults = .standard, api: SupportAPI? = SupportAPI.appDefault) {
        self.details = details
        self.defaults = defaults
        self.api = api
        let saved = Consent(rawValue: defaults.string(forKey: "metricsChoice") ?? "")
        consent = api == nil ? .declined : (saved ?? .undecided)
        reviewPending = defaults.bool(forKey: Self.pendingKey) && !defaults.bool(forKey: Self.requestedKey)
        count(.launches)
    }

    func chooseMetrics(_ allowed: Bool) {
        guard canSubmit else { return }
        let choice: Consent = allowed ? .allowed : .declined
        guard choice != consent else { return }
        consent = choice
        defaults.set(choice.rawValue, forKey: "metricsChoice")
        delivery?.cancel()
        delivery = nil
        counts.removeAll()
        if allowed { count(.launches) }
    }

    func count(_ event: AppCount) {
        guard consent == .allowed else { return }
        counts[event.rawValue] = min(10_000, counts[event.rawValue, default: 0] + 1)
        guard delivery == nil else { return }
        delivery = Task { [weak self] in
            while self?.nextBatchNeeded == true {
                do { try await Task.sleep(for: .seconds(60)) } catch { return }
                await self?.flush()
                if Task.isCancelled { return }
            }
            self?.delivery = nil
        }
    }

    private var nextBatchNeeded: Bool { consent == .allowed && !counts.isEmpty }

    func flush() async {
        guard let api, nextBatchNeeded, !Task.isCancelled else { return }
        let batch = MetricBatch(version: details.version, build: details.build, counts: counts)
        counts.removeAll()
        // Best effort only. Never queue usage on disk or interrupt the user.
        try? await api.send(batch)
    }

    func encountered(_ issue: AppIssue) {
        DeveloperLog.shared.log(.problem, .failed, issue: issue)
        count(.errors)
        count(.failure(issue))
    }

    func viewed(_ screen: AppScreen, counting feature: AppCount? = nil) {
        if let event = feature ?? AppCount.view(screen) { count(event) }
        DeveloperLog.shared.log(.screen, .ready, screen: screen)
    }

    func didSaveImport(isSample: Bool) {
        guard !isSample else { return }
        count(.importsSaved)
        queueReview()
    }

    func didConnectMachine(isSample: Bool) {
        guard !isSample else { return }
        queueReview()
    }

    func didSyncNearby(first: Bool, inSetup: Bool, hasSavedReports: Bool) {
        guard first, inSetup, hasSavedReports else { return }
        queueReview()
    }

    private func queueReview() {
        guard !reviewPending, !defaults.bool(forKey: Self.requestedKey) else { return }
        reviewPending = true
        defaults.set(true, forKey: Self.pendingKey)
    }

    func cancelPendingReview() {
        reviewPending = false
        defaults.removeObject(forKey: Self.pendingKey)
    }

    func takeReviewRequest(isBeta: Bool = false) -> Bool {
        guard reviewPending, !defaults.bool(forKey: Self.requestedKey) else { return false }
        // TestFlight suppresses the sheet. Leave the first public success eligible.
        cancelPendingReview()
        guard !isBeta else { return false }
        defaults.set(true, forKey: Self.requestedKey)
        return true
    }

    func submit(_ report: FeedbackReport) async throws {
        guard let api else { throw SupportAPI.Failure.unavailable }
        let start = ContinuousClock.now
        DeveloperLog.shared.log(.feedback, .requested)
        do {
            try await api.submit(report)
            DeveloperLog.shared.log(.feedback, .succeeded, since: start)
            ActivityHistory.shared.log(.feedback, .succeeded)
        } catch {
            DeveloperLog.shared.log(.feedback, .failure(error), since: start)
            ActivityHistory.shared.log(.feedback, error: error)
            throw error
        }
    }
}
