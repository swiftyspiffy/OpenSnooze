import Foundation

/// A descriptive baseline. Restrict each statistic to actual, completed uses
/// before the selected reporting day. Trend keeps total and excess leak apart.
struct UsualRange: Equatable {
    let lower: Double
    let median: Double
    let upper: Double
    let count: Int

    init?(_ trend: Trend, before day: Day, in nights: [Night]) {
        let values = nights.reversed().lazy
            .filter { $0.day < day && $0.minutes > 0 && $0.provisional != true }
            .compactMap(trend.value).filter(\.isFinite).prefix(30).sorted()
        guard values.count >= 5 else { return nil }
        count = values.count
        let edge = count / 4
        lower = values[edge]
        upper = values[count - 1 - edge]
        median = (values[count / 2] + values[(count - 1) / 2]) / 2
    }

    func label(_ trend: Trend) -> String {
        lower == upper ? trend.format(lower) : "\(trend.format(lower)) – \(trend.format(upper))"
    }
}

struct NightChange: Identifiable {
    let id: Trend
    let value: Double
    let range: UsualRange
    var delta: Double { value - range.median }
    var description: String {
        let amount = id.format(abs(delta))
        switch id {
        case .summary(.usage):
            return delta > 0 ? String(localized: "\(amount) more therapy") : String(localized: "\(amount) less therapy")
        case .summary(.score):
            return delta > 0 ? String(localized: "Score up \(amount) points") : String(localized: "Score down \(amount) points")
        case .summary(.events):
            return delta > 0 ? String(localized: "Breathing events up \(amount)") : String(localized: "Breathing events down \(amount)")
        case .summary(.mask):
            return delta > 0 ? String(localized: "Mask on/off count up \(amount)") : String(localized: "Mask on/off count down \(amount)")
        default:
            return delta > 0 ? String(localized: "\(id.title) up \(amount)") : String(localized: "\(id.title) down \(amount)")
        }
    }

    static func highlights(_ night: Night, in nights: [Night]) -> [Self] {
        guard night.minutes > 0, night.provisional != true else { return [] }
        // Display thresholds limit rounding noise. These aren't treatment targets.
        let fields: [(Trend, Double)] = [(.summary(.usage), 15), (.summary(.events), 0.5),
                                        (night.totalLeak == true ? .totalLeak : .summary(.leak), 2),
                                        (.summary(.mask), 1), (.summary(.score), 3)]
        return fields.compactMap { trend, limit -> Self? in
            guard let value = trend.value(night), let range = UsualRange(trend, before: night.day, in: nights),
                  value < range.lower || value > range.upper, abs(value - range.median) >= limit else { return nil }
            return Self(id: trend, value: value, range: range)
        }
    }
}

extension Day {
    func relative(to today: Day) -> String? {
        let distance = Int(today.value.timeIntervalSince(value) / 86400)
        switch distance {
        case 0: return String(localized: "Today")
        case 1: return String(localized: "Last night")
        case 2...7:
            var format = Date.FormatStyle().weekday(.wide)
            format.timeZone = .gmt
            return String(localized: "Last ") + value.formatted(format)
        default: return nil
        }
    }
}

extension AlertRule {
    // A late-evening start can also cover an after-midnight reminder.
    func bedtimeToSkip(activeAt date: Date, calendar: Calendar = .current) -> Date? {
        guard event == .bedtime, quietDuringTherapy == true,
              let next = clockDates(after: date, calendar: calendar).first,
              next.timeIntervalSince(date) <= 6 * 3600 else { return nil }
        return next
    }
}

/// Preview decisions only. This type has no access to a sender or an outbox.
struct RoutineReplay {
    enum Decision: Equatable {
        case forward, off, excluded, wakeFilter, shortUse, shortBreak, noFields, reportsOnly

        var message: String {
            switch self {
            case .forward: String(localized: "Would send")
            case .off: String(localized: "Turned off here")
            case .reportsOnly: String(localized: "This machine shares saved nights only")
            case .excluded: String(localized: "Machine excluded")
            case .wakeFilter: String(localized: "Outside your wake-up filter")
            case .shortUse: String(localized: "Shorter than the start delay")
            case .shortBreak: String(localized: "Break shorter than your allowance")
            case .noFields: String(localized: "No selected readings available")
            }
        }
    }

    struct Step {
        let date: Date
        let active: Bool
        let decision: Decision
    }

    let steps: [Step]
    let report: Decision
    let readings: [String]

    init(machine: MachineProfile, night: Night, settings: HomeSettings, minimum: Int, grace: Int,
         calendar: Calendar = .current) {
        let key = machine.archive.source == HMS.source ? "hms-live" : machine.routeKey
        let supportsLive = machine.archive.isSample || machine.archive.source == HMS.source ||
            (machine.archive.source == AirSenseSummary.source && machine.pairing != nil)
        func decision(active: Bool, end: SessionEnd? = nil) -> Decision {
            guard HomeEvent(active ? .started : .ended).routed(settings, key: key) != nil else { return .excluded }
            guard supportsLive else { return .reportsOnly }
            return settings.sessionDecision(active: active, end: end, calendar: calendar)
        }
        var results = [Step]()
        let intervals = night.intervals
        var start: Date?
        var breakTime: TimeInterval = 0
        for (index, interval) in intervals.enumerated() {
            if start == nil {
                guard interval.duration >= Double(minimum) else {
                    results.append(Step(date: interval.start, active: true, decision: .shortUse))
                    continue
                }
                start = interval.start
                results.append(Step(date: interval.start.addingTimeInterval(Double(minimum)), active: true,
                                    decision: decision(active: true)))
            }
            if index + 1 < intervals.count {
                let gap = intervals[index + 1].start.timeIntervalSince(interval.end)
                if gap >= 0 && gap < Double(grace) {
                    breakTime += gap
                    results.append(Step(date: interval.end, active: false, decision: .shortBreak))
                    continue
                }
            }
            let end = SessionEnd(start: start, stop: interval.end, breakTime: breakTime)
            results.append(Step(date: interval.end.addingTimeInterval(Double(grace)), active: false, decision: decision(active: false, end: end)))
            start = nil
            breakTime = 0
        }
        steps = results
        var single = machine.archive
        single.nights = [night]
        single.isSample = false // Local preview only. The real sender still rejects samples.
        let event = HomeEvent(archive: single, fields: settings.fields)
        let routed = event?.routed(settings, key: machine.routeKey)
        if !settings.sendNights { report = .off }
        else if event == nil || event?.summary.isEmpty == true { report = .noFields }
        else if routed == nil { report = .excluded }
        else { report = .forward }
        readings = report == .forward ? routed?.summary ?? [] : []
    }
}

extension HomeSettings {
    func sessionDecision(active: Bool, end: SessionEnd?,
                         calendar: Calendar = .current) -> RoutineReplay.Decision {
        guard active ? sendStart : sendEnd else { return .off }
        guard active || wakeWindow?.matches(end, calendar: calendar) != false else { return .wakeFilter }
        return .forward
    }
}
