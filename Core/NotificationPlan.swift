import Foundation

/// Only an explicit tap on a delivered alert can request navigation.
enum AlertDestination: Equatable, Sendable {
    case bedside, missing, luna, report(ReportDestination)

    static func resolve(identifier: String, data: Data?, opened: Bool) -> Self? {
        guard opened else { return nil }
        if identifier == LunaReminder.key { return .luna }
        if identifier == AlertEvent.started.key { return .bedside }
        if identifier.hasPrefix(AlertEvent.missing.key + ".") { return .missing }
        return ReportDestination.resolve(identifier: identifier, data: data).map(Self.report)
    }
}

// A local navigation hint, never the readings or a copy of the report.
enum ReportDestination: Codable, Hashable, Identifiable, Sendable {
    case night(Day, machine: UUID?)
    case session(ended: Date, machine: UUID?)
    case week(Day, machine: UUID?)
    case part(UUID)
    var id: Self { self }

    static func resolve(identifier: String, data: Data?) -> Self? {
        if identifier.hasPrefix("stock-"), let id = UUID(uuidString: String(identifier.dropFirst(6))) {
            return .part(id)
        }
        guard let data else { return nil }
        return try? PropertyListDecoder().decode(Self.self, from: data)
    }
}

enum AlertEvent: String, Codable, CaseIterable, Identifiable, Sendable {
    case summary, weekly, bedtime, care, started, stopped, imported, missing
    var id: Self { self }
    // Keep the original keys shared with the two live connection screens.
    var key: String { "notify." + rawValue }
    var hasReport: Bool { self == .summary || self == .weekly }
    var repeats: Bool { self == .bedtime || self == .care }
    var label: String {
        switch self {
        case .summary: String(localized: "Sleep summary")
        case .weekly: String(localized: "7-day recap")
        case .bedtime: String(localized: "Bedtime")
        case .care: String(localized: "Equipment care")
        case .started: String(localized: "Session started")
        case .stopped: String(localized: "Session ended")
        case .imported: String(localized: "Report saved")
        case .missing: String(localized: "Missing report")
        }
    }
    var defaultMessage: String {
        switch self {
        case .summary, .weekly: ""
        case .bedtime: String(localized: "Time to get your mask and machine ready for bed.")
        case .care: String(localized: "Take a moment to check your mask, tubing and supplies.")
        case .started, .stopped, .imported: label
        case .missing: String(localized: "No report saved for yesterday yet. Tap to check your connection.")
        }
    }
}

enum AlertTiming: String, Codable, CaseIterable, Sendable {
    case clock = "At a set time"
    case saved = "After saving a report"
    case ended = "After a session ends"
}

enum AlertField: String, Codable, CaseIterable, Identifiable, Sendable {
    case duration = "Duration", ahi = "AHI", leak = "Leak", score = "Score", mask = "Mask on/off"
    var id: Self { self }
    var measure: Measure {
        switch self {
        case .duration: .usage
        case .ahi: .events
        case .leak: .leak
        case .score: .score
        case .mask: .mask
        }
    }

    func detail(_ nights: [Night]) -> String? {
        guard let value = measure.average(nights) else { return nil }
        switch self {
        case .duration, .ahi:
            let hasEstimate = nights.contains { $0.readingScope == .pdfChart && measure.value($0) != nil }
            let amount = measure.format(value, showUnit: self == .duration)
            let label = self == .duration ? String(localized: "Usage \(amount)") : "AHI " + amount
            return hasEstimate ? String(localized: "Est. \(label)") : label
        case .leak:
            // Measure.average has already ruled out mixed leak types.
            guard let night = nights.first(where: { $0.leak != nil }) else { return nil }
            return night.leakLabel + " " + measure.format(value)
        case .score:
            let sources = Set(nights.filter { $0.score != nil }.map(\.scoreSource))
            guard sources.count == 1, let source = sources.first else { return nil }
            return source.label + " " + measure.format(value)
        case .mask: return localizedTitle + " " + measure.format(value)
        }
    }
}

struct AlertText: Equatable, Sendable {
    let title: String
    let body: String
}

struct AlertRule: Codable, Equatable, Sendable {
    let event: AlertEvent
    var extraID: UUID?
    var wakeWindow: WakeWindow?
    var quietDuringTherapy: Bool?
    var key: String { extraID.map { "schedule." + $0.uuidString } ?? event.key }
    var timing = AlertTiming.clock
    var weekdays: Set<Int>
    var minute: Int
    var delay = 30
    // Empty overrides follow the current app language. Custom text stays verbatim.
    var title = ""
    var message = ""
    private var usesLocalizedDefaults: Bool? = true

    // Older schedules saved the English defaults as if the user had typed them.
    // Only recognize the exact original for this event, once, on loading old data.
    var localizedSchedule: Self {
        guard usesLocalizedDefaults == nil else { return self }
        let original: (title: String, message: String) = switch event {
        case .summary: ("Sleep summary", "")
        case .weekly: ("7-day recap", "")
        case .bedtime: ("Bedtime", "Time to get your mask and machine ready for bed.")
        case .care: ("Equipment care", "Take a moment to check your mask, tubing and supplies.")
        case .started: ("OpenSnooze", "Session started")
        case .stopped: ("OpenSnooze", "Session ended")
        case .imported: ("OpenSnooze", "Report saved")
        case .missing: ("OpenSnooze", "No report saved for yesterday yet. Tap to check your connection.")
        }
        var rule = self
        if title == original.title { rule.title = "" }
        if message == original.message { rule.message = "" }
        rule.usesLocalizedDefaults = true
        return rule
    }

    var defaultTitle: String { event.hasReport || event.repeats ? event.label : "OpenSnooze" }
    var sound = true
    var fields: Set<AlertField> = []

    init(_ event: AlertEvent) {
        self.event = event
        switch event {
        case .weekly: weekdays = [2]
        case .care: weekdays = [1]
        default: weekdays = Set(1...7)
        }
        switch event {
        case .bedtime: minute = 21 * 60 + 30; quietDuringTherapy = true
        case .care: minute = 10 * 60
        default: minute = 8 * 60
        }
    }

    var usesClock: Bool { event == .missing || event.repeats || event == .weekly || (event == .summary && timing == .clock) }
    var valid: Bool {
        !weekdays.isEmpty && weekdays.isSubset(of: 1...7) && (0..<1440).contains(minute)
            && (0..<1440).contains(delay) && (event == .summary || timing == .clock)
    }

    func wantsReadings(at now: Date, end: SessionEnd) -> Bool {
        timing == .ended && !fields.isEmpty && (wakeWindow?.matches(end) ?? true) && afterEvent(at: now) != nil
    }

    func text(nights: [Night] = [], observedMinutes: Int? = nil, stopped: Date? = nil) -> AlertText {
        let heading = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = heading.isEmpty ? defaultTitle : heading
        guard event.hasReport else {
            return AlertText(title: title, body: note.isEmpty ? event.defaultMessage : note)
        }
        if fields.isEmpty {
            return AlertText(title: title, body: note.isEmpty ? String(localized: "Check your report in OpenSnooze.") : note)
        }
        var lines = note.isEmpty ? [] : [note]
        if timing == .ended {
            let hour = Calendar.current.component(.hour, from: stopped ?? nights.last?.intervals.last?.end ?? .now)
            let greeting = (4..<14).contains(hour) ? String(localized: "Good morning") : String(localized: "Your therapy summary")
            let heading = title == event.label ? greeting : title
            if let night = nights.last {
                var highlights = night.provisional == true ? [String(localized: "Partial")] : [String]()
                if fields.contains(.duration) {
                    highlights.append(String(localized: "\(night.usageLabel) of therapy"))
                }
                if fields.contains(.score), let score = night.score {
                    highlights.append("\(night.scoreSource.label) \(score)/100")
                }
                let readings = [AlertField.ahi, .leak, .mask].filter(fields.contains).compactMap { $0.detail([night]) }
                if !highlights.isEmpty { lines.append(highlights.joined(separator: " · ")) }
                if !readings.isEmpty { lines.append(readings.joined(separator: " · ")) }
                if highlights.isEmpty && readings.isEmpty { lines.append(String(localized: "Selected readings unavailable.")) }
            } else {
                // Elapsed time comes from the live connection. It may cover
                // only part of the night, so never label it as reported usage.
                if fields.contains(.duration), let observedMinutes, observedMinutes > 0 {
                    let duration = Measure.usage.format(Double(observedMinutes))
                    lines.append(String(localized: "Tracked \(duration) of therapy this session."))
                }
                lines.append(String(localized: "Your machine’s report isn’t ready yet."))
            }
            return AlertText(title: heading, body: lines.joined(separator: "\n"))
        }
        guard let last = nights.last else {
            return AlertText(title: title, body: String(localized: "Your report isn’t ready yet."))
        }
        var caption = last.day.label
        if event == .weekly, let first = nights.first {
            let range = first.day == last.day ? caption : "\(first.day.short) – \(caption)"
            let count = String(localized: "\(nights.count) nights")
            caption = String(localized: "\(range) · \(count) · averages")
        }
        if nights.contains(where: { $0.provisional == true }) { caption += String(localized: " · partial") }
        lines.append(caption)
        let values = AlertField.allCases.filter(fields.contains).compactMap { $0.detail(nights) }
        lines.append(values.isEmpty ? String(localized: "Selected details unavailable.") : values.joined(separator: " · "))
        return AlertText(title: title, body: lines.joined(separator: "\n"))
    }

    /// Only local clock settings are repeated. Numbers always belong to a specific delivery.
    struct Delivery: Equatable, Sendable {
        var date: Date
        var text: AlertText
        var through: Day
    }

    func clockDates(after now: Date, calendar: Calendar = .current) -> [Date] {
        guard valid, usesClock else { return [] }
        return weekdays.compactMap { weekday in
            calendar.nextDate(after: now, matching: DateComponents(hour: minute / 60, minute: minute % 60,
                                                                    weekday: weekday),
                              matchingPolicy: .nextTime, repeatedTimePolicy: .first)
        }.sorted()
    }

    func missingDates(_ archive: Archive?, now: Date, calendar: Calendar = .current, recorded: Set<Day>? = nil) -> [(date: Date, expected: Day)] {
        guard event == .missing, archive?.isSample != true else { return [] }
        let found = recorded ?? Set((archive?.nights ?? []).filter(\.availableForAlert).map(\.day))
        return clockDates(after: now, calendar: calendar).compactMap { date in
            let expected = Day(local: date, zone: calendar.timeZone).advanced(-1)
            return found.contains(expected) ? nil : (date, expected)
        }
    }

    func afterEvent(at time: Date, calendar: Calendar = .current) -> Date? {
        guard valid, event == .summary, timing != .clock else { return nil }
        let due = time.addingTimeInterval(Double(delay) * 60)
        return weekdays.contains(calendar.component(.weekday, from: due)) ? due : nil
    }

    /// Reporting dates are labels, independent of the device's current time zone.
    func clockSummaries(_ archive: Archive?, now: Date, calendar: Calendar = .current) -> [Delivery] {
        guard usesClock, event.hasReport, let archive, !archive.isSample else { return [] }
        let dates = clockDates(after: now, calendar: calendar)
        guard let first = dates.first else { return [] }
        let today = Day(local: now, zone: calendar.timeZone)
        if event == .summary {
            // A Tuesday/Friday schedule can include a new night recorded since Friday.
            var start = first
            repeat {
                guard let previous = calendar.date(byAdding: .day, value: -1, to: start) else { return [] }
                start = previous
            } while !weekdays.contains(calendar.component(.weekday, from: start))
            guard let night = archive.latestForAlert, night.day <= today,
                  night.day >= Day(local: start, zone: calendar.timeZone) else { return [] }
            return [Delivery(date: first, text: text(nights: [night]), through: night.day)]
        }

        // A rolling recap uses the seven reporting dates before each chosen morning.
        // No saved date can contribute to a later week without another import.
        // One slot per selected weekday, including when today is still ahead.
        return dates.compactMap { date in
            let last = Day(local: date, zone: calendar.timeZone).advanced(-1)
            let nights = archive.period(ending: last, days: 7).filter { $0.day <= today && $0.availableForAlert }
            return nights.isEmpty ? nil : Delivery(date: date, text: text(nights: nights), through: last)
        }
    }

    static func wakeNight(_ archive: Archive?, source: String, ended: Date, observed: SessionEnd? = nil) -> Night? {
        guard let archive, archive.source == source, archive.created >= ended, !archive.incomplete,
              let night = AirSenseSummary.nightly(archive).latestForAlert, night.minutes > 0 else { return nil }
        let day = Day(local: ended, zone: TimeZone(identifier: archive.zone) ?? .current)
        guard night.day == day || night.day == day.advanced(-1) else { return nil }
        if source == AirSenseSummary.source {
            guard night.timeline?.last?.kind == .maskOff, let stop = night.intervals.last?.end,
                  abs(stop.timeIntervalSince(ended)) <= 120 ||
                  (observed?.stop == ended && AirSenseSummary.confirmsClockLead(night, during: observed)) else { return nil }
        }
        return night
    }
}

extension Night {
    // Some machines append a blank record as soon as the new reporting day begins.
    var availableForAlert: Bool { hasRecordedUsage }
}

extension Archive {
    var latestForAlert: Night? { isSample ? nil : nights.last(where: \.availableForAlert) }
}
