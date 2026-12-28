import SwiftUI
@preconcurrency import UserNotifications

final class Alerts: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = Alerts()

    // The async delegate bridge can call UIKit's completion on a worker thread.
    // Finish both callbacks explicitly on main, after handling the notification.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping @Sendable () -> Void) {
        let request = response.notification.request
        let target = AlertDestination.resolve(identifier: request.identifier,
            data: request.content.userInfo["destination"] as? Data,
            opened: response.actionIdentifier == UNNotificationDefaultActionIdentifier)
        DispatchQueue.main.async {
            if let target { NotificationSettings.shared.pending = target }
            completionHandler()
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void) {
        let content = notification.request.content
        let options: UNNotificationPresentationOptions
        if content.interruptionLevel == .passive { options = [.list] }
        else if content.userInfo["anchor"] != nil { options = [.banner, .list, .sound] }
        else { options = [.banner, .sound] }
        DispatchQueue.main.async { completionHandler(options) }
    }
}

@MainActor @Observable final class NotificationSettings {
    static let shared = NotificationSettings()
    var pending: AlertDestination?
    var pendingMissing: Bool { pending == .missing }
    private let center = UNUserNotificationCenter.current()
    private var enabled = Set<AlertEvent>()
    private(set) var extra = (try? JSONDecoder().decode([AlertRule].self,
        from: UserDefaults.standard.data(forKey: "extraSchedules") ?? Data()))?.map(\.localizedSchedule) ?? []
    private var rules = [AlertEvent: AlertRule]()
    private(set) var blocked = false
    private(set) var issue: AppIssue?
    private var lastOperation: Task<Bool, Never>?
    private var observedUse: Date?
    private var quietUntil: Date?
    private(set) var lunaEnabled = UserDefaults.standard.bool(forKey: LunaReminder.key) {
        didSet { UserDefaults.standard.set(lunaEnabled, forKey: LunaReminder.key) }
    }
    private let testID = "notify.test"

    private init() {
        for event in AlertEvent.allCases {
            if UserDefaults.standard.bool(forKey: event.key) { enabled.insert(event) }
            if let data = UserDefaults.standard.data(forKey: event.key + ".options"),
               let rule = try? JSONDecoder().decode(AlertRule.self, from: data),
               rule.event == event, rule.valid { rules[event] = rule.localizedSchedule }
        }
    }

    func rule(_ event: AlertEvent) -> AlertRule { rules[event] ?? AlertRule(event) }
    func isOn(_ event: AlertEvent) -> Bool { enabled.contains(event) }

    func checkAccess() async {
        let settings = await center.notificationSettings()
        blocked = settings.authorizationStatus == .denied
        if !blocked, issue == .permission { issue = nil }
    }

    private func permit() async throws {
        guard try await center.requestAuthorization(options: [.alert, .sound]) else {
            blocked = true
            throw PermissionDenied()
        }
        blocked = false
    }

    private struct PermissionDenied: Error {}

    // Imports, edits and Bluetooth events can overlap while iOS is adding requests.
    // Finish each change before reading or removing the next set of pending requests.
    @discardableResult
    private func perform(overnight: Bool = false, _ work: @escaping @MainActor () async throws -> Void) -> Task<Bool, Never> {
        // The Bluetooth read can finish before the notification center replies.
        // Keep its queued update alive through the last await while locked.
        let token = overnight ? UIApplication.shared.beginBackgroundTask(withName: "Update sleep summary") : .invalid
        let prior = lastOperation
        let task = Task { @MainActor in
            defer { if token != .invalid { UIApplication.shared.endBackgroundTask(token) } }
            _ = await prior?.value
            do {
                try await work()
                issue = nil
                return true
            } catch {
                issue = error is PermissionDenied ? .permission : .notification
                ActivityHistory.shared.log(.alerts, .failed, issue: issue)
                return false
            }
        }
        lastOperation = task
        return task
    }

    func active(_ rule: AlertRule) -> Bool {
        rule.extraID == nil ? isOn(rule.event) : extra.contains { $0.key == rule.key }
    }

    private func saveExtras() {
        UserDefaults.standard.set(try? JSONEncoder().encode(extra), forKey: "extraSchedules")
    }

    private var summaries: [AlertRule] {
        [.summary, .weekly].filter { isOn($0) }.map { rule($0) } + extra
    }

    func save(_ rule: AlertRule, on: Bool, archive: Archive? = nil, selectedKey: String? = nil, recorded: Set<Day>? = nil) async -> Bool {
        guard rule.valid else { return false }
        return await perform { [self] in
            if on { try await permit() }
            let event = rule.event
            let data = try JSONEncoder().encode(rule)
            let old = rule.extraID == nil ? self.rule(event) : extra.first { $0.key == rule.key }
            let anchor = on && active(rule) && old?.timing == rule.timing ? await pendingAnchor(for: rule) : nil
            cancel(rule)
            do {
                if on {
                    let matches = anchor?.pairing == nil || anchor?.pairing?.uuidString == selectedKey
                    try await schedule(rule, archive: matches ? archive : nil, anchor: anchor, machine: selectedKey.flatMap(UUID.init(uuidString:)), recorded: recorded)
                }
            } catch {
                cancel(rule)
                if rule.extraID == nil { setEnabled(false, event) }
                else { extra.removeAll { $0.key == rule.key }; saveExtras() }
                throw error
            }
            if rule.extraID != nil {
                extra.removeAll { $0.key == rule.key }
                if on { extra.append(rule) }
                saveExtras()
                ActivityHistory.shared.log(.alerts, on ? .enabled : .disabled)
                return
            }
            rules[event] = rule
            UserDefaults.standard.set(data, forKey: event.key + ".options")
            setEnabled(on, event)
        }.value
    }

    private func setEnabled(_ on: Bool, _ event: AlertEvent) {
        if on { enabled.insert(event) } else { enabled.remove(event) }
        UserDefaults.standard.set(on, forKey: event.key)
        ActivityHistory.shared.log(.alerts, on ? .enabled : .disabled)
    }

    func test(_ text: AlertText, sound: Bool, example: Bool = false) async -> Bool {
        await perform { [self] in
            try await permit()
            let prefix = example ? String(localized: "Test · Example · ") : String(localized: "Test · ")
            try await add(testID, AlertText(title: prefix + text.title, body: text.body), sound)
        }.value
    }

    var wantsWakeReadings: Bool {
        !blocked && summaries.contains { $0.timing == .ended && !$0.fields.isEmpty }
    }

    func shouldRead(at now: Date, end: SessionEnd) -> Bool {
        !blocked && summaries.contains { $0.wantsReadings(at: now, end: end) }
    }

    // Replace only the affected weekday, using the same identifier so a
    // failed update leaves the old request intact. The other days still repeat.
    func observedTherapy(at now: Date = .now) {
        observedUse = now
        if let quietUntil, quietUntil > now { return }
        let bedtime = rule(.bedtime)
        guard isOn(.bedtime), let date = bedtime.bedtimeToSkip(activeAt: now) else { return }
        quietUntil = date
        perform(overnight: true) { [self] in
            guard isOn(.bedtime), bedtime == rule(.bedtime) else { return }
            do { try await skipBedtime(bedtime, date: date) }
            catch { quietUntil = nil; throw error }
        }
    }

    private func skipBedtime(_ rule: AlertRule, date: Date) async throws {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: date)
        guard let following = rule.clockDates(after: date).first(where: {
            calendar.component(.weekday, from: $0) == weekday
        }) else { return }
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: following)
        try await add("\(rule.key).\(weekday)", rule.text(), rule.sound,
                      trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false), skipped: date)
    }

    func refreshBedtime() {
        guard isOn(.bedtime), rule(.bedtime).quietDuringTherapy == true else { return }
        perform { [self] in
            let bedtime = rule(.bedtime)
            guard isOn(.bedtime), bedtime.quietDuringTherapy == true else { return }
            let requests = await center.pendingNotificationRequests()
            for weekday in bedtime.weekdays {
                let id = "\(bedtime.key).\(weekday)"
                if let request = requests.first(where: { $0.identifier == id }) {
                    if request.trigger?.repeats == true { continue }
                    if let skipped = request.content.userInfo["skipped"] as? Date, skipped > .now { continue }
                }
                let parts = DateComponents(hour: bedtime.minute / 60, minute: bedtime.minute % 60, weekday: weekday)
                try await add(id, bedtime.text(), bedtime.sound,
                              trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: true))
            }
        }
    }

    func session(active: Bool, source: String, end: SessionEnd? = nil, pairing: UUID? = nil, now: Date = .now) {
        if active { observedTherapy(at: now) }
        else { observedUse = nil; refreshBedtime() }
        let event: AlertEvent = active ? .started : .stopped
        perform(overnight: true) { [self] in
            for summary in summaries where summary.timing == .ended {
                // A restart during the delay usually means a short break.
                center.removePendingNotificationRequests(withIdentifiers: [summary.key])
                guard !active, summary.wakeWindow?.matches(end) ?? true else { continue }
                var anchor = Anchor(start: now, source: source, stop: end?.stop, pairing: pairing)
                if summary.fields.contains(.duration), let duration = end?.duration {
                    anchor.minutes = Int(duration / 60)
                }
                try await schedule(summary, archive: nil, anchor: anchor)
            }
            if isOn(event), active || rule(event).wakeWindow?.matches(end) != false { try await add(event.key, rule(event).text(), rule(event).sound) }
        }
    }

    // A read just for a wake-up message must never count as an import or
    // change calendar notifications, missing-report reminders or saved data.
    func receivedNight(_ archive: Archive, pairing: UUID? = nil, machine: UUID? = nil, saved: Bool = true,
                       observed: SessionEnd? = nil, now: Date = .now) {
        guard !archive.isSample else { return }
        perform(overnight: true) { [self] in
            let report = AirSenseSummary.nightly(archive)
            if saved, isOn(.missing) { await clearFound(report) }
            for summary in summaries where !summary.usesClock {
                if summary.timing == .saved {
                    if saved { try await schedule(summary, archive: report, anchor: Anchor(start: now), machine: machine ?? pairing) }
                    continue
                }
                guard !summary.fields.isEmpty else { continue }
                let pending = await pendingAnchor(for: summary)
                let anchor: Anchor?
                if let pending {
                    anchor = pending
                } else {
                    // Upgrade a visible reminder quietly. Never resurrect a
                    // dismissed message or send a second audible notification.
                    let visible = await center.deliveredNotifications().first {
                        $0.request.identifier == summary.key && (0...7200).contains(now.timeIntervalSince($0.date))
                    }
                    anchor = visible.flatMap { self.anchor(from: $0.request) }
                }
                guard let anchor, anchor.waiting else { DeveloperLog.shared.log(.wake, .unavailable); continue }
                guard anchor.pairing == pairing else { DeveloperLog.shared.log(.wake, .rejected); continue }
                guard let night = AlertRule.wakeNight(report, source: anchor.source, ended: anchor.stop ?? anchor.start,
                                                      observed: observed) else {
                    DeveloperLog.shared.log(.wake, .mismatch)
                    continue
                }
                DeveloperLog.shared.log(.wake, pending == nil ? .superseded : .ready)
                try await schedule(summary, archive: nil, anchor: anchor, wakeNight: night, passive: pending == nil, machine: machine ?? pairing)
            }
            if saved, isOn(.imported) { try await add(AlertEvent.imported.key, rule(.imported).text(), rule(.imported).sound) }
        }
    }

    func refreshCalendar(_ archive: Archive, machine: UUID?) {
        perform { [self] in
            for rule in summaries where rule.usesClock {
                cancel(rule)
                try await schedule(rule, archive: archive, machine: machine)
            }
        }
    }

    func setLunaReminder(_ enabled: Bool, library: Library) async {
        _ = await perform { [self] in
            if enabled {
                guard library.lunaReminder != nil else { return }
                try await permit()
                guard library.lunaReminder != nil else { return }
                try await scheduleLuna()
                guard library.lunaReminder != nil else { cancelLuna(); return }
            } else { cancelLuna() }
            lunaEnabled = enabled
        }.value
    }

    func refreshLuna(_ reminder: LunaReminder?, removed: Bool, loading: Bool) {
        guard lunaEnabled else { return }
        perform { [self] in
            guard lunaEnabled else { return }
            if reminder != nil {
                if loading, await center.pendingNotificationRequests().contains(where: { $0.identifier == LunaReminder.key }) { return }
                try await scheduleLuna()
            } else {
                cancelLuna()
                if removed { lunaEnabled = false }
            }
        }
    }

    private func scheduleLuna() async throws {
        let text = AlertText(title: "OpenSnooze", body: String(localized: "Scan iCode QR+ to update your Luna nights."))
        let weekly = UNTimeIntervalNotificationTrigger(timeInterval: LunaReminder.interval, repeats: true)
        try await add(LunaReminder.key, text, true, trigger: weekly)
        center.removeDeliveredNotifications(withIdentifiers: [LunaReminder.key])
    }

    private func cancelLuna() {
        center.removePendingNotificationRequests(withIdentifiers: [LunaReminder.key])
        center.removeDeliveredNotifications(withIdentifiers: [LunaReminder.key])
    }

    func refreshMissing(_ archive: Archive?, recorded: Set<Day>) {
        guard isOn(.missing), let archive, !archive.isSample else { return }
        perform { [self] in
            guard isOn(.missing) else { return }
            cancel(rule(.missing))
            try await schedule(rule(.missing), archive: archive, recorded: recorded)
        }
    }

    private func clearFound(_ archive: Archive) async {
        let ids = await center.pendingNotificationRequests().filter {
            guard $0.identifier.hasPrefix(AlertEvent.missing.key + "."),
                  let date = $0.content.userInfo["expected"] as? String else { return false }
            // A background AirSense save can be for the idle machine.
            // Let the full library resolve confirmed zero-use days on refresh.
            return archive.nights.contains { $0.day.iso == date && $0.minutes > 0 }
        }.map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    func removeReplacementDates() {
        perform { [self] in
            let parts = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("part-") }
            center.removePendingNotificationRequests(withIdentifiers: parts)
            let old = await center.deliveredNotifications().map(\.request.identifier).filter { $0.hasPrefix("part-") }
            center.removeDeliveredNotifications(withIdentifiers: old)
        }
    }

    func withdrewImport() {
        perform { [self] in
            for summary in summaries where summary.timing == .saved || summary.usesClock { cancel(summary) }
            cancel(rule(.imported))
            cancel(rule(.missing))
        }
    }

    func removeReportAndReminders() {
        perform { [self] in
            lunaEnabled = false
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()
            extra = []
            saveExtras()
            for event in AlertEvent.allCases where event.hasReport || event.repeats || event == .missing {
                setEnabled(false, event)
            }
        }
    }

    private func cancel(_ event: AlertRule) {
        let ids = [event.key] + (1...7).map { "\(event.key).\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids + [testID])
    }

    // The pending one-shot itself owns the timer, including across relaunches.
    private struct Anchor: Codable {
        let start: Date
        var source = ""
        var stop: Date?
        var pairing: UUID?
        var minutes: Int?
        var waiting = false
    }

    private func anchor(from request: UNNotificationRequest) -> Anchor? {
        let info = request.content.userInfo
        if let data = info["anchor"] as? Data { return try? PropertyListDecoder().decode(Anchor.self, from: data) }
        // Timers scheduled before this version.
        guard let start = info["start"] as? Date, let source = info["source"] as? String else { return nil }
        return Anchor(start: start, source: source, waiting: true)
    }

    private func pendingAnchor(for rule: AlertRule) async -> Anchor? {
        guard rule.event == .summary, rule.timing != .clock,
              let request = await center.pendingNotificationRequests().first(where: { $0.identifier == rule.key }) else { return nil }
        return anchor(from: request)
    }

    private func schedule(_ rule: AlertRule, archive: Archive?, anchor: Anchor? = nil,
                          wakeNight: Night? = nil, passive: Bool = false, machine: UUID? = nil, recorded: Set<Day>? = nil) async throws {
        let event = rule.event
        if event == .missing {
            for (date, day) in rule.missingDates(archive, now: .now, recorded: recorded) {
                let parts = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute,.weekday], from: date)
                guard let weekday = parts.weekday else { continue }
                try await add("\(rule.key).\(weekday)", rule.text(), rule.sound,
                              trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false), expected: day.iso)
            }
        } else if event.repeats {
            if event == .bedtime { quietUntil = nil }
            for day in rule.weekdays.sorted() {
                if event == .bedtime, let observedUse, Date.now.timeIntervalSince(observedUse) < 6 * 3600,
                   let date = rule.bedtimeToSkip(activeAt: .now), Calendar.current.component(.weekday, from: date) == day {
                    try await skipBedtime(rule, date: date)
                    quietUntil = date
                    continue
                }
                let parts = DateComponents(hour: rule.minute / 60, minute: rule.minute % 60, weekday: day)
                try await add("\(rule.key).\(day)", rule.text(), rule.sound,
                              trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: true))
            }
        } else if event.hasReport && rule.usesClock {
            for delivery in rule.clockSummaries(archive, now: .now) {
                let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .weekday], from: delivery.date)
                guard let day = parts.weekday else { continue }
                try await add("\(rule.key).\(day)", delivery.text, rule.sound,
                              trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false),
                              destination: event == .weekly ? .week(delivery.through, machine: machine)
                                                            : .night(delivery.through, machine: machine))
            }
        } else if var anchor, let date = rule.afterEvent(at: anchor.start) {
            let text: AlertText
            let destination: ReportDestination
            let id = machine ?? anchor.pairing
            if rule.timing == .saved {
                guard let night = archive?.latestForAlert else { return }
                destination = .night(night.day, machine: id)
                text = rule.text(nights: [night])
            } else {
                let stop = anchor.stop ?? anchor.start
                let night = wakeNight ?? AlertRule.wakeNight(archive, source: anchor.source, ended: stop)
                destination = night.map { .night($0.day, machine: id) } ?? .session(ended: stop, machine: id)
                anchor.waiting = night == nil && !rule.fields.isEmpty
                if !rule.fields.contains(.duration) { anchor.minutes = nil }
                text = rule.text(nights: night.map { [$0] } ?? [], observedMinutes: anchor.minutes, stopped: stop)
            }
            let seconds = date.timeIntervalSinceNow
            let trigger = seconds > 0 ? UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false) : nil
            if passive { center.removeDeliveredNotifications(withIdentifiers: [rule.key]) }
            try await add(rule.key, text, rule.sound, trigger: passive ? nil : trigger, anchor: anchor, passive: passive,
                          destination: destination)
        }
    }

    private func add(_ id: String, _ text: AlertText, _ sound: Bool, trigger: UNNotificationTrigger? = nil, expected: String? = nil,
                     anchor: Anchor? = nil, passive: Bool = false, skipped: Date? = nil,
                     destination: ReportDestination? = nil) async throws {
        let content = UNMutableNotificationContent()
        content.title = text.title
        content.body = text.body
        if passive { content.interruptionLevel = .passive }
        else if sound { content.sound = .default }
        if let destination { content.userInfo["destination"] = try PropertyListEncoder().encode(destination) }
        if let skipped { content.userInfo["skipped"] = skipped }
        if let expected { content.userInfo["expected"] = expected }
        if let anchor { content.userInfo["anchor"] = try PropertyListEncoder().encode(anchor) }
        let start = ContinuousClock.now
        let step: DeveloperStep = id == testID ? .test : .schedule
        do {
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            DeveloperLog.shared.log(step, .scheduled, since: start)
        } catch {
            DeveloperLog.shared.log(step, .failure(error), since: start)
            throw error
        }
        ActivityHistory.shared.log(.alerts, id == testID ? .test : .scheduled)
    }
}

struct AlertToggle: View {
    let event: AlertEvent
    private let settings = NotificationSettings.shared
    @State private var saving = false
    @State private var failed = false

    var body: some View {
        Toggle(event.label, isOn: Binding(get: { settings.isOn(event) }, set: { on in
            saving = true
            Task {
                failed = await !settings.save(settings.rule(event), on: on)
                saving = false
            }
        })).disabled(saving)
        if failed { NotificationIssue() }
    }
}
