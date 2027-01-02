import Foundation
import Observation

// Also allowlisted by the feedback service. Only app-owned labels and bounded
// operational counters belong here. Never pass report values or raw errors.
enum DeveloperStep: String, Codable, CaseIterable, Sendable {
    case capture = "App · Recording"
    case screen = "App · Screen opened"
    case lifecycle = "App · Lifecycle"
    case selfTest = "App · Synthetic report check"
    case load = "Reports · Restore library"
    case write = "Reports · Save library"
    case file = "Reports · Decode file"
    case project = "Reports · Join at noon"
    case boundary = "Reports · Rounded noon boundary"
    case surfaces = "Reports · Refresh widgets and Watch"
    case link = "AirSense · Bluetooth link"
    case subscribe = "AirSense · Subscribe"
    case state = "AirSense · Status update"
    case transition = "AirSense · Session change"
    case automatic = "AirSense · Automatic read"
    case manual = "AirSense · Manual read"
    case recovery = "AirSense · Recovery read"
    case decode = "AirSense · Decode summary"
    case match = "AirSense · Match stop"
    case clock = "AirSense · Verify clock difference"
    case stage = "AirSense · Stage for import"
    case wake = "Notifications · Match wake report"
    case schedule = "Notifications · Schedule"
    case test = "Notifications · Send example"
    case nearby = "Nearby · Transfer state"
    case merge = "Nearby · Merge reports"
    case queue = "Smart home · Pending updates"
    case send = "Smart home · Delivery"
    case feedback = "Feedback · Submit"
    case sleep = "Sleep stages · Read samples"
    case micro = "Transcend · Read history"
    case hms = "HMS-CPAP · Read history"
    case mini = "AirMini · Dashboard"

    case launch = "App · Launch"
    case foreground = "App · Foreground"
    case background = "App · Background"
    case protectedFiles = "App · Protected files"
    case memory = "App · Memory warning"
    case power = "App · Low Power Mode"
    case thermal = "App · Thermal state"
    case lock = "App · App lock"
    case problem = "App · Reported problem"
    case pairing = "AirSense · Pairing"
    case monitor = "AirSense · Monitoring"
    case stream = "AirSense · Live readings"
    case sync = "AirSense · Sync"
    case services = "AirSense · Check services"
    case characteristics = "AirSense · Check characteristics"
    case microLink = "Transcend · Bluetooth link"
    case microRead = "Transcend · Receive log"
    case microDecode = "Transcend · Decode history"
    case miniOCR = "AirMini · Read screenshots"
    case miniCheck = "AirMini · Check dates"
    case hmsLive = "HMS-CPAP · Live readings"
    case sd = "AirSense · SD card import"
    case flow = "Reports · Airflow chart"
    case review = "Reports · Review import"
    case added = "Reports · New nights"
    case changed = "Reports · Updated nights"
    case retained = "Reports · Unchanged nights"
    case install = "Reports · Import"
    case undo = "Reports · Undo import"
    case history = "Reports · Machine history"
    case export = "Reports · Export"
    case pdf = "Reports · Create PDF"
    case bookmark = "Reports · Appointment bookmarks"
    case trip = "Reports · Travel review"
    case journal = "Reports · Sleep journal"
    case notebook = "Reports · Journal and equipment"
    case equipment = "Reports · Equipment"
    case compare = "Reports · Compare nights"
    case bedside = "Reports · Bedside mode"
    case bedsideAwake = "Bedside · Keeping screen awake"
    case bedsideReleased = "Bedside · Auto-Lock allowed"
    case watch = "Watch · Transfer"
    case checkIn = "Watch · Morning check-in"
    case removeWatch = "Watch · Clear data"
    case widgets = "App · Widgets"
    case liveActivity = "App · Live Activity"
    case shortcut = "App · Shortcuts"
    case pulse = "Apple Health · Heart rate"
    case oxygen = "Apple Health · Blood oxygen"
    case sleepAccess = "Apple Health · Request access"
    case alerts = "Notifications · Permission"
    case home = "Smart home · Setup"
    case qr = "Smart home · Setup scanner"
    case delivery = "Smart home · Retry"
    case nearbyBrowse = "Nearby · Discovery"
    case nearbyConnect = "Nearby · Connection"
    case nearbyTurn = "Nearby · Exchange"
    case nearbyBackground = "Nearby · Background refresh"

    var category: String { rawValue.components(separatedBy: " · ")[0] }
}

struct DeveloperEntry: Codable, Equatable, Sendable {
    var at: String
    let step: DeveloperStep
    let detail: ActivityDetail
    let screen: AppScreen?
    let count: Int?
    let elapsedMS: Int?
    var operation: Int?
    var issue: AppIssue?

    var isProblem: Bool {
        if issue != nil { return true }
        return switch detail {
        case .failed, .denied, .unavailable, .timedOut, .interrupted, .rejected, .malformed,
             .storage, .partial, .ambiguous, .mismatch, .zone, .offline, .dns, .unreachable, .lost,
             .tls, .blocked, .transport, .invalid, .html, .unconfirmed, .tooLarge, .rateLimited,
             .invalidReport, .expired, .noHistory, .seriousHeat, .criticalHeat, .therapyUnknown, .reconnectTimeout: true
        default: false
        }
    }

    var summary: String {
        [operation.map { "#\($0)" }, detail.localizedTitle, issue?.localizedTitle, screen?.localizedTitle, count.map { String(localized: "Count \($0)") }, elapsedMS.map { String(localized: "\($0) ms") }]
            .compactMap { $0 }.joined(separator: " · ")
    }
}

@MainActor @Observable final class DeveloperLog {
    static let shared = DeveloperLog()
    nonisolated static let limit = 2_000
    enum Length: Int, CaseIterable {
        case short = 900, hour = 3600, overnight = 43_200
        var label: String {
            switch self {
            case .short: String(localized: "15 minutes")
            case .hour: String(localized: "1 hour")
            case .overnight: String(localized: "12 hours")
            }
        }
    }

    private struct Capture: Codable {
        var until: Date?
        var entries = [DeveloperEntry]()
        var rolled = false
    }
    // Recent events exist only in this process. A timed capture is the only
    // way to persist detailed events. Never merge the two for a submission.
    static let recentSeconds: TimeInterval = 2 * 3600
    private var recent = [(date: Date, entry: DeveloperEntry)]()
    private var nextOperation = 0
    private var generation = 0
    private var capture = Capture()
    var entries: [DeveloperEntry] { capture.entries }
    var rolled: Bool { capture.rolled }
    var until: Date? { capture.until }
    private(set) var storageError = false
    private let file: URL?
    @ObservationIgnored private let writer = DispatchQueue(label: "OpenSnooze.developer", qos: .utility)
    @ObservationIgnored private var write: DispatchWorkItem?

    init(file: URL? = nil) {
        #if os(iOS)
        self.file = file ?? URL.applicationSupportDirectory.appending(path: "Therapy/developer.json")
        #else
        self.file = file
        #endif
        guard let file = self.file else { return }
        do {
            capture = try JSONDecoder().decode(Capture.self, from: Data(contentsOf: file))
            nextOperation = capture.entries.compactMap(\.operation).max() ?? 0
            if !(0...1_000_000).contains(nextOperation) { nextOperation = 0 }
        } catch CocoaError.fileReadNoSuchFile {
        } catch { storageError = true }
    }

    func isRecording(at now: Date = .now) -> Bool {
        guard let until else { return false }
        let remaining = until.timeIntervalSince(now)
        return remaining > 0 && remaining <= Double(Length.overnight.rawValue)
    }

    func recentEntries(at now: Date = .now) -> [DeveloperEntry] {
        recent.reversed().compactMap {
            let age = now.timeIntervalSince($0.date)
            return age >= 0 && age < Self.recentSeconds ? $0.entry : nil
        }
    }

    // Operation numbers group concurrent requests locally. Feedback renumbers
    // the numbers starting at one, scoped to the selected snapshot.
    struct Operation {
        fileprivate let number: Int
        fileprivate let generation: Int
        fileprivate let step: DeveloperStep
        fileprivate let start: ContinuousClock.Instant
    }

    func begin(_ step: DeveloperStep, count: Int? = nil) -> Operation {
        nextOperation = nextOperation % 1_000_000 + 1
        let operation = Operation(number: nextOperation, generation: generation, step: step, start: .now)
        log(step, .requested, count: count, operation: operation)
        return operation
    }

    func finish(_ operation: Operation, _ detail: ActivityDetail, count: Int? = nil, issue: AppIssue? = nil) {
        log(operation.step, detail, count: count, since: operation.start, operation: operation, issue: issue)
    }

    func start(_ length: Length, now: Date = .now) {
        capture.until = now.addingTimeInterval(Double(length.rawValue))
        log(.capture, .enabled, now: now)
    }

    func stop() {
        log(.capture, .disabled)
        capture.until = nil
        save()
    }

    func clear() {
        recent.removeAll()
        generation &+= 1
        capture = Capture()
        save()
        flush()
    }

    func log(_ step: DeveloperStep, _ detail: ActivityDetail, screen: AppScreen? = nil, count: Int? = nil,
             since: ContinuousClock.Instant? = nil, now: Date = .now, operation: Operation? = nil,
             issue: AppIssue? = nil) {
        if let operation, operation.generation != generation { return }
        // Repeated idle Bluetooth updates must not evict the preceding failure.
        if step == .state, detail == .unchanged, let last = recent.last,
           last.entry.step == step, last.entry.detail == detail, now >= last.date,
           now.timeIntervalSince(last.date) < 60 { return }
        let elapsed = since.map {
            let time = $0.duration(to: .now).components
            return max(0, min(86_400_000, Int(time.seconds * 1000 + time.attoseconds / 1_000_000_000_000_000)))
        }
        let entry = DeveloperEntry(at: now.ISO8601Format(Date.ISO8601FormatStyle(includingFractionalSeconds: true)),
                                   step: step, detail: detail, screen: step == .screen ? screen : nil,
                                   count: count.flatMap { (0...100_000).contains($0) ? $0 : nil }, elapsedMS: elapsed, operation: operation?.number, issue: issue)
        // No disk writes, per-sample timers or OS log scraping on this path.
        if let first = recent.first, now.timeIntervalSince(first.date) >= Self.recentSeconds || now < first.date {
            recent.removeAll { $0.date > now || now.timeIntervalSince($0.date) >= Self.recentSeconds }
        }
        if recent.count == Self.limit { recent.removeFirst() }
        recent.append((now, entry))
        guard isRecording(at: now) else { return }
        capture.entries.insert(entry, at: 0)
        if capture.entries.count > Self.limit {
            capture.entries.removeLast()
            capture.rolled = true
        }
        save()
    }

    func flush() { writer.sync {} }

    private func save() {
        guard let file else { return }
        write?.cancel()
        let next = DispatchWorkItem { @Sendable [weak self, capture] in
            let failed: Bool
            do { try LocalFile.save(capture, to: file); failed = false }
            catch { failed = true }
            DispatchQueue.main.async { [weak self] in self?.storageError = failed }
        }
        write = next
        writer.async(execute: next)
    }
}
