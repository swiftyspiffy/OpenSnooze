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
    init(nights: [Night], days: Int, minutes: Int, percent: Int) {
        let usable = nights.filter { $0.provisional != true && $0.readingScope != .pdfChart && $0.ambiguousUsage != true }
        met = usable.filter { $0.minutes >= minutes }.count
        below = usable.count - met
        unknown = days - usable.count
        required = (days * percent + 99) / 100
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
