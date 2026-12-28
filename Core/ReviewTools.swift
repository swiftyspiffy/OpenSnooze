import Foundation

struct SleepCoverage: Equatable {
    let during, before, between, after: TimeInterval
    var outside: TimeInterval { before + between + after }

    init?(night: Night, asleep: [DateInterval], window: SleepWindow) {
        let sleep = window.merged(asleep)
        let sessions = window.merged(night.recordedIntervals)
        guard night.provisional != true, night.ambiguousUsage != true, night.minutes > 0, !sleep.isEmpty,
              night.readingScope != .pdfChart, let first = sessions.first, let last = sessions.last,
              abs(sessions.reduce(0) { $0 + $1.duration } - Double(night.minutes * 60)) <= 60,
              !((night.timeline ?? []).contains { ($0.kind == .therapyStart || $0.kind == .maskOn) && $0.time >= last.end })
        else { return nil }
        var inside = 0.0, earlier = 0.0, later = 0.0, total = 0.0, cursor = 0
        for span in sleep {
            total += span.duration
            earlier += max(0, min(first.start, span.end).timeIntervalSince(span.start))
            later += max(0, span.end.timeIntervalSince(max(span.start, last.end)))
            while cursor < sessions.count && sessions[cursor].end <= span.start { cursor += 1 }
            for session in sessions[cursor...] {
                if session.start >= span.end { break }
                inside += session.intersection(with: span)?.duration ?? 0
            }
        }
        during = inside
        before = earlier
        after = later
        between = max(0, total - earlier - later - inside)
    }
}

struct UsageProgress {
    let met, below, unknown, required, days: Int
    init(weekEnding end: Day, archive: Archive, minutes: Int, nights: Int) {
        self.init(nights: archive.period(ending: end, days: 7), days: 7,
                  minutes: minutes, required: min(7, max(1, nights)))
    }

    init(nights: [Night], days: Int, minutes: Int, percent: Int) {
        self.init(nights: nights, days: days, minutes: minutes, required: (days * percent + 99) / 100)
    }

    private init(nights: [Night], days: Int, minutes: Int, required: Int) {
        let usable = nights.filter { $0.provisional != true && $0.readingScope != .pdfChart && $0.ambiguousUsage != true }
        met = usable.filter { $0.minutes >= minutes }.count
        below = usable.count - met
        unknown = days - usable.count
        self.required = required
        self.days = days
    }
}

struct VisitBookmark: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    let day: Day
    let machine: UUID?
    let time: Date?
    let zone: String
    let question: String
}

extension AirMiniDashboard {
    static func batch(_ entries: [Self], zone: TimeZone, now: Date = .now) throws -> Archive {
        guard !entries.isEmpty, entries.count <= 30 else { throw Problem.dashboard }
        var report = Archive(source: source, created: now, zone: zone.identifier, nights: [], device: device)
        var days = Set<Day>()
        for entry in entries {
            guard let day = entry.day, days.insert(day).inserted else { throw Problem.date }
            let single = try entry.report(addingTo: nil, zone: zone, now: now)
            report.nights.append(contentsOf: single.nights)
        }
        report.nights.sort { $0.day < $1.day }
        return try Transfer.validated(report)
    }
}

/// Use the reconciled report for both the totals and their contributing names.
/// Include missing dates in the appendix without fabricating zero-minute nights.
struct TripReport: Sendable {
    struct Row: Sendable {
        let day: Day
        let machines: [String]
        let usage: String
        let status: String
    }
    let archive: Archive
    private let sources: [Day: [String]]

    init?(_ book: MachineLibrary) {
        var names = [Day: [String]]()
        guard book.machines.count > 1, let all = book.viewing(nil),
              let report = all.report(joinNoon: true, sources: { names[$0] = $1 }) else { return nil }
        archive = report
        sources = names
    }

    func rows(start: Day, days: Int) -> [Row] {
        let results = Dictionary(uniqueKeysWithValues: archive.nights.map { ($0.day, $0) })
        return (0..<max(0, days)).map { index in
            let day = start.advanced(index)
            guard let night = results[day] else {
                return Row(day: day, machines: [], usage: "—", status: String(localized: "No record"))
            }
            var status = [String]()
            if night.ambiguousUsage == true { status.append(String(localized: "Check overlap")) }
            if night.provisional == true { status.append(String(localized: "Partial report")) }
            if night.readingScope == .pdfChart { status.append(String(localized: "Estimates from PDF")) }
            if status.isEmpty { status.append(String(localized: "Complete")) }
            return Row(day: day, machines: sources[day] ?? [], usage: night.usageLabel,
                       status: status.joined(separator: " · "))
        }
    }
}
