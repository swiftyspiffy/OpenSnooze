import Foundation

struct GraphAxis: Sendable {
    let origin: Date
    let limits: ClosedRange<Double>
    let zone: String

    init(_ night: Night, zone: String, clockTime: Bool) {
        self.zone = zone
        let starts = (night.traces ?? []).compactMap { $0.points.first?.time } +
            (night.airflow ?? []).map(\.start) + (night.timeline ?? []).map(\.time)
        let ends = (night.traces ?? []).compactMap { $0.points.last?.time } +
            (night.airflow ?? []).map(\.end) + (night.timeline ?? []).map(\.time)
        let start = starts.min() ?? night.day.value
        let end = ends.max() ?? start
        if clockTime {
            // Anchor each recording at local noon. Preserve real elapsed time through DST changes.
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: zone) ?? .gmt
            let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: start) ?? start
            origin = noon <= start ? noon : calendar.date(byAdding: .day, value: -1, to: noon) ?? start
        } else {
            origin = night.recordedIntervals.first?.start ?? start
        }
        let low = start.timeIntervalSince(origin)
        limits = low...max(low + 10, end.timeIntervalSince(origin))
    }

    func date(_ offset: Double) -> Date { origin.addingTimeInterval(offset) }
    func offset(_ date: Date) -> Double { date.timeIntervalSince(origin) }

    static func window(_ limits: ClosedRange<Double>, center: Double, length: Double) -> ClosedRange<Double> {
        let span = min(limits.upperBound - limits.lowerBound, max(2, length))
        let lower = max(limits.lowerBound, min(center - span / 2, limits.upperBound - span))
        return lower...min(limits.upperBound, lower + span)
    }
}

extension Night {
    var hasGraphs: Bool {
        traces?.contains { !$0.points.isEmpty } == true || airflow?.isEmpty == false || timeline?.isEmpty == false
    }
}

struct SampleStats: Equatable, Sendable {
    var count = 0
    var low = Double.infinity
    var high = -Double.infinity
    var sum = 0.0
    var average: Double? { count > 0 ? sum / Double(count) : nil }

    mutating func add(_ value: Double) {
        count += 1
        sum += value
        low = min(low, value)
        high = max(high, value)
    }
}

// Keep raw airflow out of Swift Charts. Reduce each time bin to its extrema,
// but calculate statistics and cursor values from the original EDF samples.
extension FlowRecording {
    func indices(in dates: ClosedRange<Date>) -> Range<Int> {
        func bounded(_ date: Date, end: Bool) -> Int {
            let value = date.timeIntervalSince(start) * Double(hz)
            // Dates have finite subsecond precision, even at a sample boundary.
            return Int(min(Double(count), max(0, end ? floor(value + 0.0001) + 1 : ceil(value - 0.0001))))
        }
        return bounded(dates.lowerBound, end: false)..<bounded(dates.upperBound, end: true)
    }

    func reading(at date: Date) -> Double? {
        guard date >= start, date < end else { return nil }
        return value(min(count - 1, Int(date.timeIntervalSince(start) * Double(hz) + 0.0001)))
    }

    func envelope(in dates: ClosedRange<Date>, bins: Int) -> [Trace.Point] {
        let range = indices(in: dates)
        let step = max(1, range.count / max(1, bins))
        var points = [Trace.Point]()
        for first in stride(from: range.lowerBound, to: range.upperBound, by: step) {
            if Task.isCancelled { return [] }
            var a = first, b = first
            var low = value(first), high = low
            for i in (first+1)..<min(range.upperBound, first+step) {
                let v = value(i)
                if v < low { a = i; low = v }
                if v > high { b = i; high = v }
            }
            for i in a == b ? [a] : [min(a,b), max(a,b)] {
                points.append(.init(time: start.addingTimeInterval(Double(i) / Double(hz)), value: value(i)))
            }
        }
        return points
    }
}

/// A separate plot model prevents exporting dashboard chrome, dates, profile
/// names or arbitrary text from imported signal headers.
struct GraphExcerpt: Sendable {
    struct Point: Sendable {
        let offset: Double
        let value: Double
    }
    enum Style: Sendable { case line, events, days }
    let style: Style
    let title: String
    let unit: String
    let length: Double
    let lines: [[Point]]

    private static func labels(_ trend: Trend) -> (String, String) {
        switch trend {
        case .signal(let name, let unit), .reading(let name, let unit):
            let known = ["Leak", "Total leak", "Pressure", "Mask pressure", "Therapy pressure",
                         "Breathing rate", "Tidal volume", "Minute ventilation", "Recorded airflow",
                         "Central apnea index", "Obstructive apnea index", "Unclassified apnea index",
                         "Mean IPAP", "IPAP P95", "Mean EPAP", "EPAP P95",
                         "Mean pressure", "High leak percentage", "Machine run time", "Oximetry time", "Mean pulse", "Mean oxygen",
                         "Pressure P95", "Average leak", "High leak time", "Central hypopnea index", "Periodic breathing",
                         "Tidal volume average", "Respiratory rate average", "Minute ventilation average",
                         "Mask pressure median", "Leak median", "Leak P95", "Mask pressure P95"]
            let safe = known.contains(name) || Prisma.columns.contains { $0.1 == name } || ["Measured pressure", "CPAP pressure", "IPAP", "EPAP", "Relative ventilation", "Obstruction"].contains(name) || HMS.fields.contains { $0.1 == name }
            let units = ["hPa", "L/min", "cmH₂O", "/min", "breaths/min", "bpm", "%", "mL", "/h", "s", "min"]
            return (safe ? name.localizedLabel : String(localized: "Readings"), units.contains(unit) ? unit.localizedLabel : "")
        default: return (trend.title, trend.unit)
        }
    }

    init(trend: Trend, nights: [Night], start: Day, days: Int) {
        style = .days
        (title, unit) = Self.labels(trend)
        length = Double(days)
        lines = [nights.compactMap { night in
            let day = night.day.value.timeIntervalSince(start.value) / 86400
            guard day >= 0, day < Double(days), let value = trend.value(night) else { return nil }
            return Point(offset: day + 0.5, value: value)
        }]
    }

    init(trace: Trace, range: ClosedRange<Date>) {
        style = .line
        (title, unit) = Self.labels(.signal(trace.name, trace.unit))
        length = range.upperBound.timeIntervalSince(range.lowerBound)
        lines = Self.crop(trace.segments, to: range)
    }

    init(flow: [FlowRecording], range: ClosedRange<Date>) {
        style = .line
        title = String(localized: "Recorded airflow")
        unit = flow.first?.unit ?? "L/min"
        length = range.upperBound.timeIntervalSince(range.lowerBound)
        lines = Self.crop(flow.map { $0.envelope(in: range, bins: 1200) }, to: range)
    }

    init(events: [Moment], range: ClosedRange<Date>) {
        style = .events
        title = String(localized: "Events")
        unit = ""
        length = range.upperBound.timeIntervalSince(range.lowerBound)
        lines = [events.filter { range.contains($0.time) }.map {
            Point(offset: $0.time.timeIntervalSince(range.lowerBound), value: $0.kind.breathing ? 1 : 0)
        }]
    }

    private static func crop(_ segments: [[Trace.Point]], to range: ClosedRange<Date>) -> [[Point]] {
        segments.compactMap { segment in
            let points = segment.filter { range.contains($0.time) }.map {
                Point(offset: $0.time.timeIntervalSince(range.lowerBound), value: $0.value)
            }
            return points.isEmpty ? nil : points
        }
    }
}
