import Foundation

struct SleepWindow: Sendable {
    let interval: DateInterval

    // A reporting day is noon to the next local noon. The elapsed duration changes with DST.
    init?(day: Day, timeZone: String, adjustment: Night.NoonAdjustment? = nil) {
        guard let zone = TimeZone(identifier: timeZone) else { return nil }
        var calendar = Day.calendar
        calendar.timeZone = zone
        let parts = Day.calendar.dateComponents([.year, .month, .day, .hour], from: day.value)
        guard let start = calendar.date(from: parts),
              let end = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
        let lower = adjustment?.start ?? start
        let upper = adjustment?.end ?? end
        guard lower >= start, lower < end, upper >= end, upper.timeIntervalSince(end) <= 86400 else { return nil }
        interval = DateInterval(start: lower, end: upper)
    }

    func merged(_ values: [DateInterval]) -> [DateInterval] {
        var spans: [DateInterval] = []
        for item in values.sorted(by: { $0.start < $1.start }) {
            let start = max(item.start, interval.start)
            let end = min(item.end, interval.end)
            guard end > start else { continue }
            if let last = spans.last, last.end >= start {
                spans[spans.count-1] = DateInterval(start: last.start, end: max(end, last.end))
            } else {
                spans.append(DateInterval(start: start, end: end))
            }
        }
        return spans
    }
}
