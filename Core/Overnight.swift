import Foundation

/// Opt-in, in-memory snapshots until the matching report is read. Never infer
/// sample times from daily percentiles or carry samples to another pairing.
struct AirSenseGraph {
    private var pairing: UUID?
    private var samples = [LiveReadings]()

    mutating func record(_ sample: LiveReadings, for id: UUID) {
        if pairing != id {
            pairing = id
            samples.removeAll()
        }
        if let last = samples.last, sample.date.timeIntervalSince(last.date) < 60 { return }
        samples.append(sample)
        let cutoff = sample.date.addingTimeInterval(-36 * 3600)
        if let first = samples.first, first.date < cutoff {
            samples.removeAll { $0.date < cutoff }
        }
    }

    func attach(to archive: inout Archive, for id: UUID) {
        guard id == pairing, archive.source == AirSenseSummary.source, let first = samples.first else { return }
        for i in archive.nights.indices {
            let spans = archive.nights[i].intervals
            guard let end = spans.last?.end, end > first.date else { continue }
            let selected = samples.filter { sample in
                spans.contains { $0.start <= sample.date && sample.date < $0.end }
            }
            guard !selected.isEmpty else { continue }
            let channels: [(String, String, KeyPath<LiveReadings, Double?>)] = [
                ("Mask pressure", "cmH₂O", \.pressure), ("Leak", "L/min", \.leak),
                ("Breathing rate", "breaths/min", \.rate), ("Tidal volume", "mL", \.tidal),
                ("Minute ventilation", "L/min", \.ventilation)
            ]
            let traces = channels.compactMap { name, unit, key -> Trace? in
                let points = selected.compactMap { sample in
                    sample[keyPath: key].map { Trace.Point(time: sample.date, value: $0) }
                }
                return points.isEmpty ? nil : Trace(name: name, unit: unit, points: points)
            }
            if !traces.isEmpty { archive.nights[i].traces = traces }
        }
    }
}

extension Night {
    /// AirSense sends the whole day again after a second session, often
    /// without live samples collected before a relaunch.
    mutating func retainSamples(from prior: Night) {
        var series = traces ?? []
        let spans = recordedIntervals
        for trace in prior.traces ?? [] {
            let kept = trace.points.filter { point in
                spans.contains { $0.start <= point.time && point.time < $0.end }
            }
            guard !kept.isEmpty else { continue }
            if let index = series.firstIndex(where: { $0.name == trace.name }) {
                guard series[index].unit == trace.unit else { continue }
                var dates = Set(series[index].points.map(\.time))
                series[index].points += kept.filter { dates.insert($0.time).inserted }
                series[index].points.sort { $0.time < $1.time }
            } else {
                series.append(Trace(name: trace.name, unit: trace.unit, points: kept))
            }
        }
        traces = series.isEmpty ? nil : series
    }

    struct TherapyHour: Identifiable {
        let start: Date
        let minutes: Double
        var id: Date { start }
    }

    func therapyHours(zone: String, displayZone: TimeZone? = nil) -> [TherapyHour] {
        guard let window = SleepWindow(day: day, timeZone: zone, adjustment: noonAdjustment) else { return [] }
        let spans = window.merged(recordedIntervals)
        guard let first = spans.first, let last = spans.last else { return [] }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = displayZone ?? TimeZone(identifier: zone) ?? .current
        var start = calendar.dateInterval(of: .hour, for: first.start)?.start ?? first.start
        var result: [TherapyHour] = []
        while start < last.end {
            let hour = DateInterval(start: start, duration: 3600)
            let seconds = spans.reduce(0) { $0 + ($1.intersection(with: hour)?.duration ?? 0) }
            result.append(TherapyHour(start: start, minutes: seconds / 60))
            start = hour.end
        }
        return result
    }
}
