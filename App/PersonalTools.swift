import SwiftUI
#if !targetEnvironment(macCatalyst)
@preconcurrency import ActivityKit
#endif
import WatchConnectivity
import AppIntents

@MainActor enum SessionActivity {
    static func show(_ clock: SessionClock, confirmBy: Date?) {
        #if !targetEnvironment(macCatalyst)
        guard UserDefaults.standard.bool(forKey: "session.activity"),
              ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let state = SessionAttributes.ContentState(start: clock.timerStart, pausedAt: clock.pausedAt)
        // If iOS suspends the app during a break, don't show a paused session all day.
        let stale = min(confirmBy ?? .distantFuture, clock.since.addingTimeInterval(8 * 3600))
        let content = ActivityContent(state: state, staleDate: stale)
        if let item = Activity<SessionAttributes>.activities.first {
            if item.content.state != state { Task { await item.update(content) } }
            return
        }
        guard UIApplication.shared.applicationState == .active else { return }
        do {
            _ = try Activity.request(attributes: SessionAttributes(), content: content)
            DeveloperLog.shared.log(.liveActivity, .enabled)
        }
        catch { ActivityHistory.shared.log(.liveActivity, .failed) }
        #endif
    }

    static func finish() {
        #if !targetEnvironment(macCatalyst)
        for item in Activity<SessionAttributes>.activities {
            Task { await item.end(nil, dismissalPolicy: .immediate) }
        }
        #endif
    }
}

@MainActor final class WatchBridge: NSObject, WCSessionDelegate {
    static let shared = WatchBridge()
    weak var library: Library?

    // WatchConnectivity allows an asynchronous, single reply on any queue.
    private struct CheckInReply: @unchecked Sendable { let send: (Data) -> Void }

    nonisolated func session(_ session: WCSession, didReceiveMessageData data: Data,
                             replyHandler: @escaping (Data) -> Void) {
        let reply = CheckInReply(send: replyHandler)
        Task { @MainActor in
            guard let library, library.watchShared, UIApplication.shared.isProtectedDataAvailable,
                  let check = try? JSONDecoder().decode(MorningCheckIn.self, from: data),
                  check.valid(for: PersonalSnapshot(library.archive)) else {
                DeveloperLog.shared.log(.checkIn, .rejected)
                reply.send(Data([0]))
                return
            }
            let saved = library.notebook.update { book in
                var entry = book.entries.first { $0.day == check.day } ?? JournalEntry(day: check.day)
                entry.rested = check.rested
                book.save(entry)
            }
            DeveloperLog.shared.log(.checkIn, saved ? .saved : .storage)
            reply.send(Data([saved ? 1 : 0]))
        }
    }
    private var context: [String: Any]?
    private var active = false

    static let removalKey = "watch.pendingRemoval"
    private let defaults = UserDefaults.standard

    func retryRemoval() {
        guard defaults.string(forKey: Self.removalKey) != nil else { return }
        update(nil)
    }

    func update(_ snapshot: PersonalSnapshot?) {
        guard WCSession.isSupported() else { return }
        var value: [String: Any] = ["shared": false]
        if let snapshot, let data = try? JSONEncoder().encode(snapshot) {
            defaults.removeObject(forKey: Self.removalKey)
            value = ["shared": true, PersonalSnapshot.reportKey: data]
        } else if defaults.bool(forKey: "watch.sent") || defaults.string(forKey: Self.removalKey) != nil {
            let removal = defaults.string(forKey: Self.removalKey) ?? UUID().uuidString
            defaults.set(removal, forKey: Self.removalKey)
            value["remove"] = removal
            DeveloperLog.shared.log(.removeWatch, .pending)
        }
        context = value
        let session = WCSession.default
        if !active {
            session.delegate = self
            active = true
            session.activate()
        }
        flush()
    }

    private func flush() {
        let session = WCSession.default
        guard let context else { return }
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else {
            if context["shared"] as? Bool == true || context["remove"] != nil {
                DeveloperLog.shared.log(.watch, session.activationState == .activated ? .unavailable : .deferred)
            }
            return
        }
        do {
            try session.updateApplicationContext(context)
            if context["shared"] as? Bool == true { defaults.set(true, forKey: "watch.sent") }
            acknowledge()
            ActivityHistory.shared.log(.watch, .succeeded)
        } catch { ActivityHistory.shared.log(.watch, .failed) }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        if state == .activated { Task { @MainActor in self.flush() } }
    }
    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in self.flush() }
    }
    private func acknowledge() {
        guard let id = defaults.string(forKey: Self.removalKey),
              WCSession.default.receivedApplicationContext["removed"] as? String == id else { return }
        defaults.removeObject(forKey: Self.removalKey)
        defaults.removeObject(forKey: "watch.sent")
        DeveloperLog.shared.log(.removeWatch, .removed)
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        Task { @MainActor in self.acknowledge() }
    }
    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in self.flush() }
    }
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}

struct LastNightIntent: AppIntent {
    static let title: LocalizedStringResource = "Read latest night"
    static let description = IntentDescription("Returns a text summary of the latest night shared with Shortcuts.")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let night = shortcutNight()
        await DeveloperLog.shared.log(.shortcut, night == nil ? .unavailable : .ready)
        guard let night else {
            return .result(value: "", dialog: "Unlock your device, save a report and turn on Shortcuts in Settings.")
        }
        var parts = [night.day.label, night.partial ? String(localized: "Partial report") : nil, night.duration].compactMap { $0 }
        if let note = night.readingNote { parts.append(note) }
        if night.ahi != nil { parts.append("AHI " + night.ahiText) }
        if night.leak != nil { parts.append(night.leakTitle + " " + night.leakText + " L/min") }
        if let score = night.score { parts.append("\(night.scoreLabel) \(score)") }
        let result = parts.joined(separator: ", ")
        return .result(value: result, dialog: "\(result)")
    }
}

struct ConnectionsIntent: AppIntent {
    static let title: LocalizedStringResource = "Open connection status"
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult {
        DeveloperLog.shared.log(.shortcut, .requested)
        UserDefaults.standard.set(true, forKey: "open.connections")
        return .result()
    }
}

struct OpenBedsideModeIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Bedside Mode"
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult {
        DeveloperLog.shared.log(.shortcut, .requested)
        NotificationSettings.shared.pending = .bedside
        return .result()
    }
}

struct OpenSnoozeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: LastNightIntent(), phrases: ["Read my latest night in \(.applicationName)"],
                    shortTitle: "Latest night", systemImageName: "moon.stars.fill")
        AppShortcut(intent: ConnectionsIntent(), phrases: ["Check my \(.applicationName) connection"],
                    shortTitle: "Connection status", systemImageName: "antenna.radiowaves.left.and.right")
        AppShortcut(intent: OpenBedsideModeIntent(), phrases: ["Open Bedside Mode in \(.applicationName)"],
                    shortTitle: "Open Bedside Mode", systemImageName: "bed.double.fill")
    }
}

private func shortcutNight() -> PersonalSnapshot.Row? {
    let url = URL.applicationSupportDirectory.appending(path: "Therapy/report.json")
    guard UserDefaults.standard.bool(forKey: "night.shortcuts"),
          let data = try? Data(contentsOf: url), let book = try? MachineLibrary.decode(data) else { return nil }
    return PersonalSnapshot(book.current)?.latest
}

enum ShortcutMetric: String, AppEnum {
    case usage, ahi, score, leak, totalLeak, mask
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Nightly measurement"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .usage: "Therapy time in minutes", .ahi: "AHI", .score: "Score",
        .leak: "Leak in L/min", .totalLeak: "Total leak in L/min", .mask: "Mask on/off count"
    ]
}

struct NightMetricIntent: AppIntent {
    static let title: LocalizedStringResource = "Get latest night measurement"
    static let description = IntentDescription("Use one number from your latest report in a shortcut.")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    @Parameter(title: "Measurement") var metric: ShortcutMetric

    enum Problem: LocalizedError {
        case disabled, missing, chartEstimate, split
        var errorDescription: String? {
            switch self {
            case .disabled: String(localized: "Unlock your device, save a report and turn on Shortcuts in Settings.")
            case .missing: String(localized: "The latest night doesn’t include this measurement.")
            case .chartEstimate: String(localized: "This value is estimated from a PDF. Use Read latest night to hear the estimate.")
            case .split: String(localized: "This reading covers a different time period. Use Read latest night to hear the details.")
            }
        }
    }

    func perform() async throws -> some IntentResult & ReturnsValue<Double> {
        let night = shortcutNight()
        await DeveloperLog.shared.log(.shortcut, night == nil ? .unavailable : .ready)
        guard let night else { throw Problem.disabled }
        // A number-only shortcut cannot convey a chart estimate or a different reporting period.
        if night.estimated && (metric == .usage || (metric == .ahi && night.ahi != nil)) { throw Problem.chartEstimate }
        if night.scope == .machineDay && metric == .ahi && night.ahi != nil { throw Problem.split }
        if (night.scope == .machineDay || night.scope == .weightedNoon), night.leak != nil,
           metric == (night.total ? .totalLeak : .leak) { throw Problem.split }
        let value: Double? = switch metric {
        case .usage: Double(night.minutes)
        case .ahi: night.ahi
        case .score: night.score.map(Double.init)
        case .mask: night.mask.map(Double.init)
        case .leak: night.total ? nil : night.leak
        case .totalLeak: night.total ? night.leak : nil
        }
        guard let value else { throw Problem.missing }
        return .result(value: value)
    }
}
