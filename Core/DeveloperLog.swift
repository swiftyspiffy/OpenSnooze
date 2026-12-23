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

    var category: String { rawValue.components(separatedBy: " · ")[0] }
}

struct DeveloperEntry: Codable, Equatable, Sendable {
    var at: String
    let step: DeveloperStep
    let detail: ActivityDetail
    let screen: AppScreen?
    let count: Int?
    let elapsedMS: Int?

    var isProblem: Bool {
        switch detail {
        case .failed, .denied, .unavailable, .timedOut, .interrupted, .rejected, .malformed,
             .storage, .partial, .ambiguous, .mismatch, .zone, .offline, .dns, .unreachable, .lost,
             .tls, .blocked, .transport, .invalid, .html, .unconfirmed, .tooLarge, .rateLimited,
             .invalidReport, .expired: true
        default: false
        }
    }

    var summary: String {
        [detail.localizedTitle, screen?.localizedTitle, count.map { String(localized: "Count \($0)") }, elapsedMS.map { String(localized: "\($0) ms") }]
            .compactMap { $0 }.joined(separator: " · ")
    }
}

@MainActor @Observable final class DeveloperLog {
    static let shared = DeveloperLog()
    static let limit = 2_000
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
        } catch CocoaError.fileReadNoSuchFile {
        } catch { storageError = true }
    }

    func isRecording(at now: Date = .now) -> Bool {
        guard let until else { return false }
        let remaining = until.timeIntervalSince(now)
        return remaining > 0 && remaining <= Double(Length.overnight.rawValue)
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
        capture = Capture()
        save()
        flush()
    }

    func log(_ step: DeveloperStep, _ detail: ActivityDetail, screen: AppScreen? = nil, count: Int? = nil,
             since: ContinuousClock.Instant? = nil, now: Date = .now) {
        guard isRecording(at: now) else { return }
        let elapsed = since.map {
            let time = $0.duration(to: .now).components
            return max(0, min(86_400_000, Int(time.seconds * 1000 + time.attoseconds / 1_000_000_000_000_000)))
        }
        let entry = DeveloperEntry(at: now.ISO8601Format(Date.ISO8601FormatStyle(includingFractionalSeconds: true)),
                                   step: step, detail: detail, screen: screen,
                                   count: count.flatMap { (0...100_000).contains($0) ? $0 : nil }, elapsedMS: elapsed)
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
