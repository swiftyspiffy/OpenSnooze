import Foundation
import Observation

// Fixed labels only. Keep these in sync with the feedback service's allowlist.
// Never log messages, URLs, credentials, device IDs, file names or readings.
enum ActivityKind: String, Codable, CaseIterable {
    case connected = "AirSense connected", reconnect = "Reconnecting to AirSense", disconnected = "AirSense disconnected"
    case started = "Session started", ended = "Session ended", resumed = "Short break skipped"
    case synced = "AirSense nights saved", recovered = "Checked for missed nights"
    case imported = "Report imported", readFailed = "Couldn’t read nights", error = "App problem"
    case sent = "Smart home update sent", retry = "Waiting to resend", failed = "Delivery failed", expired = "Old update skipped"
    case unavailable = "Live readings unavailable"
    case launched = "App launched", foreground = "App active", background = "App in background", unlocked = "Protected files available"
    case bluetooth = "AirSense Bluetooth", pairing = "AirSense pairing", monitor = "AirSense monitoring"
    case status = "AirSense status", stream = "AirSense live readings", sync = "AirSense sync"
    case history = "Machine history", library = "Saved reports", file = "File import", export = "Export"
    case home = "Smart home setup", queued = "Smart home update queued", sending = "Sending smart home update"
    case skipped = "Smart home update skipped", simulation = "Smart home test", response = "Smart home HTTP response"
    case micro = "Transcend Micro", mini = "AirMini", server = "HMS-CPAP", qr = "Setup scanner"
    case alerts = "Notifications", sleep = "Sleep stages", widget = "Widgets", watch = "Watch sync"
    case liveActivity = "Live Activity", lock = "App lock", feedback = "Feedback delivery"
    case bedsideAwake = "Bedside · Keeping screen awake", bedsideReleased = "Bedside · Auto-Lock allowed"
}

enum ActivityDetail: String, Codable, CaseIterable {
    case enabled = "Enabled", disabled = "Disabled", requested = "Requested", ready = "Ready"
    case succeeded = "Succeeded", failed = "Failed", cancelled = "Cancelled", denied = "Permission denied"
    case saved = "Saved", removed = "Removed", restored = "Restored", unavailable = "Unavailable"
    case scanning = "Searching", connecting = "Connecting", discovering = "Checking services"
    case subscribed = "Subscribed", verifying = "Verifying", code = "Waiting for code"
    case timedOut = "Timed out", interrupted = "Interrupted", rejected = "Rejected", malformed = "Unreadable response"
    case noHistory = "No history available", storage = "Storage unavailable", locked = "Waiting for unlock"
    case baseline = "Initial state only", pending = "Waiting for confirmation", brief = "Brief session skipped"
    case automatic = "Automatic read", manual = "Manual read", recovery = "Checking for missed nights"
    case unchanged = "No changes", partial = "Incomplete report", deferred = "Deferred", staged = "Waiting to import"
    case newMachine = "New machine", matched = "Matched saved machine", newPairing = "Matched after pairing change"
    case legacy = "Matched older report", duplicate = "Combined duplicate histories", separate = "Kept separate by request"
    case ambiguous = "Multiple possible matches", mismatch = "Different or unverified history", zone = "Different time zone"
    case offline = "Offline", dns = "Host lookup failed", unreachable = "Cannot reach server", lost = "Connection lost"
    case tls = "Secure connection failed", blocked = "Network policy blocked request", transport = "Transport failed"
    case invalid = "Invalid settings", html = "Unexpected HTML response", unconfirmed = "No receipt"
    case tooLarge = "Too large", rateLimited = "Rate limited", invalidReport = "Invalid report"
    case test = "Test", scheduled = "Scheduled", expired = "Expired", superseded = "Replaced by newer state"
    case screenOffSetting = "“Keep screen on” is off", bedsideClosed = "Bedside closed", customizeBedside = "Customize Bedside"
    case appInactive = "App inactive", appInBackground = "App in background"
    case seriousHeat = "Serious thermal state", criticalHeat = "Critical thermal state"
    case therapyUnknown = "Therapy status unknown", therapyStopped = "Therapy stopped", reconnectTimeout = "Reconnect timed out"

    static func failure(_ error: Error) -> Self {
        switch error {
        case let url as URLError:
            switch url.code {
            case .notConnectedToInternet: .offline
            case .cannotFindHost, .dnsLookupFailed: .dns
            case .cannotConnectToHost: .unreachable
            case .networkConnectionLost: .lost
            case .timedOut: .timedOut
            case .cancelled: .cancelled
            case .secureConnectionFailed, .serverCertificateUntrusted, .serverCertificateHasBadDate,
                 .serverCertificateNotYetValid, .serverCertificateHasUnknownRoot: .tls
            case .appTransportSecurityRequiresSecureConnection, .dataNotAllowed: .blocked
            default: .transport
            }
        case AirSenseCard.Problem.size, Transfer.Problem.tooLarge, MyAirImport.Problem.tooLarge,
             NearbyFailure.tooLarge, HMS.Failure.tooLarge: .tooLarge
        case Prisma.Problem.empty, AirSenseCard.Problem.empty, TranscendLog.Problem.empty, MyAirImport.Problem.empty, HMS.Failure.empty: .noHistory
        case AirSenseCard.Problem.overlap, MyAirAccount.Problem.duplicate, NearbyFailure.conflict: .ambiguous
        case is DecodingError, MyAirAccount.Problem.damaged, HMS.Failure.response: .malformed
        case is Transfer.Problem, is Prisma.Problem, is AirSenseCard.Problem, is TranscendLog.Problem, is AirMiniDashboard.Problem,
             is AirMiniLog.Problem, is MyAirImport.Problem, is MyAirPDF.Problem, is MyAirAccount.Problem: .invalidReport
        case HMS.Failure.address: .invalid
        case NearbyFailure.interrupted: .interrupted
        case NearbyFailure.unavailable: .unavailable
        case NearbyFailure.busy: .deferred
        case NearbyFailure.keyChanged, NearbyFailure.incompatible: .mismatch
        case NearbyFailure.invalid: .invalidReport
        case CocoaError.fileReadNoPermission, CocoaError.fileWriteNoPermission: .denied
        case CocoaError.fileNoSuchFile, CocoaError.fileReadNoSuchFile: .unavailable
        case CocoaError.fileWriteOutOfSpace, is EncodingError: .storage
        case AirSenseError.noHistory: .noHistory
        case AirSenseError.malformed: .malformed
        case AirSenseError.lostFragment: .interrupted
        case AirSenseError.code, AirSenseError.rejected, AirSenseError.refused, AirSenseError.pairing,
             HomeProblem.rejected: .rejected
        case AirSenseError.storage, HomeProblem.storage: .storage
        case HomeProblem.delivery: .transport
        case HomeProblem.unconfirmed: .unconfirmed
        case is HomeProblem: .invalid
        case is CancellationError: .cancelled
        case SupportAPI.Failure.unconfirmed: .unconfirmed
        case SupportAPI.Failure.invalidEmail, SupportAPI.Failure.invalidReport: .invalidReport
        case SupportAPI.Failure.rateLimited: .rateLimited
        case SupportAPI.Failure.tooLarge: .tooLarge
        case SupportAPI.Failure.unavailable: .unavailable
        default: .failed
        }
    }
}

enum DeliverySubject: String, Codable, CaseIterable {
    case connected = "Connected", disconnected = "Disconnected", started = "Session start", ended = "Session end"
    case night = "Night summary", live = "Live readings", test = "Test", add = "Add sensors", remove = "Remove sensors"

    init(_ message: HomeMessage) {
        switch message {
        case .addSensors: self = .add
        case .removeSensors: self = .remove
        case .event(let event):
            switch event.event_type {
            case .connection: self = event.connected == true ? .connected : .disconnected
            case .started: self = .started
            case .ended: self = .ended
            case .night: self = .night
            case .live: self = .live
            case .test: self = .test
            }
        }
    }
}

// A separate payload keeps local record IDs out of feedback, including legacy records.
struct DiagnosticLog: Encodable, Equatable, Sendable {
    var at: String
    let kind: ActivityKind
    let detail: ActivityDetail?
    let route: HomeRoute?
    let subject: DeliverySubject?
    let issue: AppIssue?
    let http: Int?
    let network: Int?
    let delay: Int?

    var summary: String {
        [route?.localizedTitle, subject?.localizedTitle, detail?.localizedTitle, issue?.localizedTitle,
         http.map { String(localized: "HTTP \($0)") }, network.map { String(localized: "URL error \($0)") }, delay.map { String(localized: "Retry in \($0)s") }]
            .compactMap { $0 }.joined(separator: " · ")
    }
}

struct ActivityRecord: Codable, Identifiable, Sendable {
    let id: UUID
    let date: Date
    let kind: ActivityKind
    let route: HomeRoute?
    var detail: ActivityDetail?
    var subject: DeliverySubject?
    var issue: AppIssue?
    var http: Int?
    var network: Int?
    var delay: Int?

    enum SkipReason: String, Codable {
        case wake = "Outside wake-up hours or session too short"
        case machine = "Machine or event excluded by your sharing choices"
    }
    var skipReason: SkipReason?
    var destination: String?

    enum Filter: CaseIterable {
        case all, errors, bluetooth, bedside, sync, home

        func includes(_ entry: ActivityRecord) -> Bool {
            switch self {
            case .all: return true
            case .errors:
                if entry.issue != nil || entry.network != nil || (entry.http ?? 0) >= 400 { return true }
                if [.error, .readFailed, .failed, .retry, .unavailable, .expired].contains(entry.kind) { return true }
                guard let detail = entry.detail else { return false }
                return [.failed, .denied, .timedOut, .interrupted, .rejected, .malformed, .storage, .offline, .dns,
                        .unreachable, .lost, .tls, .blocked, .transport, .invalid, .html, .unconfirmed, .tooLarge,
                        .rateLimited, .invalidReport, .unavailable, .expired, .seriousHeat, .criticalHeat,
                        .therapyUnknown, .reconnectTimeout].contains(detail)
            case .bluetooth:
                return [.connected, .reconnect, .disconnected, .bluetooth, .pairing, .monitor, .status,
                        .stream, .micro, .unavailable, .readFailed].contains(entry.kind)
            case .bedside: return entry.kind == .bedsideAwake || entry.kind == .bedsideReleased
            case .sync:
                return [.sync, .synced, .recovered, .readFailed, .watch, .history, .library, .imported, .micro].contains(entry.kind)
            case .home:
                return entry.route != nil || [.home, .queued, .sending, .sent, .skipped, .retry, .failed,
                                              .expired, .simulation, .response, .qr].contains(entry.kind)
            }
        }
    }

    var title: String {
        kind == .failed && detail == .unconfirmed ? String(localized: "Delivery unconfirmed") : kind.localizedTitle
    }

    var diagnostic: DiagnosticLog {
        .init(at: date.ISO8601Format(Date.ISO8601FormatStyle(includingFractionalSeconds: true)),
              kind: kind, detail: detail, route: route, subject: subject, issue: issue,
              http: http, network: network, delay: delay)
    }
}

@MainActor @Observable final class ActivityHistory {
    static let shared = ActivityHistory()
    nonisolated static let limit = 2_000
    private(set) var records = [ActivityRecord]()
    private(set) var storageError = false
    private let file: URL?
    private var needsLoad = false
    @ObservationIgnored private let writer = DispatchQueue(label: "OpenSnooze.activity", qos: .utility)
    @ObservationIgnored private var pendingWrite: DispatchWorkItem?

    init(file: URL? = nil) {
        #if os(iOS)
        self.file = file ?? URL.applicationSupportDirectory.appending(path: "Therapy/activity.json")
        #else
        self.file = file
        #endif
        load()
    }

    private func load() {
        guard let file else { return }
        do {
            let stored = try JSONDecoder().decode([ActivityRecord].self, from: Data(contentsOf: file))
            records = Array((records + stored).prefix(Self.limit))
            needsLoad = false
        } catch CocoaError.fileReadNoSuchFile { needsLoad = false }
        catch { needsLoad = true; storageError = true }
    }

    var diagnostics: [DiagnosticLog] { records.map(\.diagnostic) }

    func log(_ kind: ActivityKind, _ detail: ActivityDetail? = nil, route: HomeRoute? = nil,
             destination: String? = nil, skipReason: ActivityRecord.SkipReason? = nil, subject: DeliverySubject? = nil, issue: AppIssue? = nil, http: Int? = nil,
             error: Error? = nil, delay: Int? = nil) {
        if needsLoad { load() }
        let outcome = detail ?? error.map(ActivityDetail.failure)
        func event(_ step: DeveloperStep, _ fallback: ActivityDetail = .ready) {
            DeveloperLog.shared.log(step, outcome ?? fallback, issue: issue)
        }
        switch kind {
        case .launched: event(.launch, .requested); return
        case .foreground: event(.foreground); return
        case .background: event(.background, .deferred); return
        case .unlocked: event(.protectedFiles); return
        case .bluetooth, .reconnect, .connected, .disconnected:
            event(.link, kind == .connected ? .ready : kind == .disconnected ? .lost : .connecting)
        case .pairing: event(.pairing)
        case .monitor: event(.monitor)
        case .stream, .unavailable: event(.stream, kind == .unavailable ? .unavailable : .ready)
        case .sync, .recovered, .synced, .readFailed: event(.sync, kind == .readFailed ? .failed : .succeeded)
        case .history: event(.history)
        case .micro: event(.micro)
        case .mini: event(.mini)
        case .export: event(.export)
        case .widget: event(.widgets)
        case .watch: event(.watch)
        case .liveActivity: event(.liveActivity)
        case .bedsideAwake: event(.bedsideAwake, .enabled)
        case .bedsideReleased: event(.bedsideReleased)
        case .home, .simulation: event(.home)
        case .qr: event(.qr)
        case .alerts:
            // Scheduling and test notifications already have a timed event.
            if outcome != .scheduled && outcome != .test { event(issue == .notification ? .schedule : .alerts) }
        case .lock: event(.lock)
        case .retry, .expired, .skipped, .failed:
            event(.delivery, kind == .expired ? .expired : kind == .failed ? .failed : .deferred)
        default: break // Other paths already emit their own timed operations.
        }
        // Keep actionable failures, but don't retain a history of routine user actions.
        switch kind {
        case .file, .export, .lock, .qr, .feedback, .sleep:
            if error == nil, issue == nil, detail != .failed, detail != .unavailable,
               detail != .invalid, detail != .denied { return }
        default: break
        }
        let code = (error as? URLError)?.errorCode
        records.insert(.init(id: UUID(), date: .now, kind: kind, route: route,
                             detail: outcome, subject: subject, issue: issue,
                             http: http.flatMap { (100...599).contains($0) ? $0 : nil },
                             network: code.flatMap { (-9999..<0).contains($0) ? $0 : nil },
                             delay: delay.flatMap { (1...3600).contains($0) ? $0 : nil }, skipReason: skipReason, destination: destination), at: 0)
        if records.count > Self.limit { records.removeLast() }
        save()
        // A Bedside release can arrive after the app's background flush, just before suspension.
        if kind == .bedsideReleased || kind == .bedsideAwake { flush() }
    }

    func clear() {
        needsLoad = false
        records.removeAll()
        save()
        flush()
    }

    func flush() { writer.sync {} }

    // Bluetooth callbacks run on the main actor. Coalesce pending disk writes
    // without dropping events. A running write always precedes the next one.
    private func save() {
        guard let file, !needsLoad else { return }
        pendingWrite?.cancel()
        let work = DispatchWorkItem { @Sendable [weak self, records] in
            let failed: Bool
            do { try LocalFile.save(records, to: file); failed = false }
            catch { failed = true }
            DispatchQueue.main.async { [weak self] in self?.storageError = failed }
        }
        pendingWrite = work
        writer.async(execute: work)
    }
}
