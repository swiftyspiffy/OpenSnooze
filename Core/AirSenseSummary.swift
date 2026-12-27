import Foundation

/// A Summary spool contains repeated protobuf day records. Field mappings and
/// units follow hass-resmed-airsense (see App/AirSenseNotices.txt).
enum AirSenseSummary {
    static let source = "AirSense 11 · Bluetooth"
    static let maximumClockLead: TimeInterval = 10 * 60

    // A fast machine clock shifts both ends by the same amount. A nearby
    // stop by itself is not enough to relax the normal two-minute check.
    // After a break the last mask interval begins at the most recent restart.
    static func confirmsClockLead(_ night: Night, during session: SessionEnd?) -> Bool {
        guard let session, let start = session.resumedAt ?? session.start, start < session.stop,
              let last = night.intervals.last else { return false }
        let lead = last.end.timeIntervalSince(session.stop)
        return lead > 120 && lead <= maximumClockLead &&
            abs(last.start.timeIntervalSince(start) - lead) <= 120
    }

    /// Apply the same calculation to fresh summaries, older libraries and backups.
    static func scoring(_ archive: Archive) -> Archive {
        guard archive.source == source, !archive.isSample else { return archive }
        var result = archive
        for (index, night) in archive.nights.enumerated() {
            guard night.score == nil, night.totalLeak != true,
                  night.usagePoints == nil, night.sealPoints == nil,
                  night.eventPoints == nil, night.maskPoints == nil,
                  night.minutes > 0 || night.provisional == false,
                  let points = AirSenseScore(minutes: night.minutes, leak: night.leak,
                                             ahi: night.ahi, pairs: night.pairs) else { continue }
            result.nights[index].usagePoints = points.usage
            result.nights[index].sealPoints = points.seal
            result.nights[index].eventPoints = points.events
            result.nights[index].maskPoints = points.mask
            result.nights[index].score = points.total
            result.nights[index].scoreName = AirSenseScore.label
        }
        return result
    }

    struct NoonCarry: Equatable {
        let day: Day
        let previousMinutes: Int
        let dayMinutes: Int
        let moved: Int
    }

    /// A noon boundary can split a single mask interval between consecutive
    /// machine days. Project it before combining machines and after merging raw
    /// imports, so re-reading a cumulative day never adds the same minutes twice.
    static func nightly(_ archive: Archive, onCarry: (NoonCarry) -> Void = { _ in }) -> Archive {
        guard archive.source == source, !archive.isSample, archive.nights.count > 1 else { return archive }
        var nights = [Night]()
        for (index, next) in archive.nights.enumerated() {
            guard let prior = nights.last, prior.minutes > 0, next.minutes > 0,
                  prior.day.advanced(1) == next.day,
                  let before = prior.timeline, before.last?.kind == .maskOff,
                  let after = next.timeline, after.count >= 2, after[0].kind == .maskOn, after[1].kind == .maskOff,
                  let noon = SleepWindow(day: next.day, timeZone: archive.zone)?.interval.start,
                  // The stop is derived from whole minutes of use. Match the
                  // 11:59 and 12:00 clock minutes even when seconds differ.
                  let stop = before.last?.time, (-60..<60).contains(stop.timeIntervalSince(noon)),
                  prior.intervals.last?.end == stop, let first = next.intervals.first,
                  (0..<60).contains(first.start.timeIntervalSince(noon)),
                  first.end == after[1].time,
                  first.end <= archive.created.addingTimeInterval(maximumClockLead) else {
                nights.append(next)
                continue
            }
            // Session durations are in whole minutes. An open or inconsistent
            // interval is not evidence that we can redistribute the entire row.
            let minutes = Int((first.duration / 60).rounded())
            let only = after.count == 2
            guard minutes > 0, prior.minutes + minutes <= 1500,
                  only ? minutes == next.minutes : minutes < next.minutes && after[2].time >= first.end else {
                nights.append(next)
                continue
            }

            // Report the original machine totals, even across consecutive splits.
            onCarry(NoonCarry(day: next.day, previousMinutes: archive.nights[index - 1].minutes,
                              dayMinutes: next.minutes, moved: minutes))
            // If the next record now also includes another session, its daily
            // rates cannot be attributed to the carryover. Keep each day's rates.
            // Percentiles always stay with the original reporting day.
            let weight = only && prior.noonAdjustment == nil
            func rate(_ key: KeyPath<Night, Double?>) -> Double? {
                guard weight else { return prior[keyPath: key] }
                guard let a = prior[keyPath: key], let b = next[keyPath: key] else { return nil }
                return (a * Double(prior.minutes) + b * Double(minutes)) / Double(prior.minutes + minutes)
            }
            let gap = stop < first.start ? DateInterval(start: stop, end: first.start) : nil
            var combined = Night(day: prior.day, minutes: prior.minutes + minutes,
                                 ahi: rate(\.ahi), apnea: rate(\.apnea), hypopnea: rate(\.hypopnea),
                                 leak: prior.leak, pairs: prior.pairs,
                                 timeline: Array(before.dropLast()) + [after[1]], metrics: prior.metrics,
                                 provisional: false, totalLeak: prior.totalLeak, originZone: archive.zone,
                                 noonAdjustment: .init(start: prior.noonAdjustment?.start, end: first.end,
                                                       weightedRates: weight, gap: gap))
            combined.retainSamples(from: prior)
            combined.retainSamples(from: next)
            nights[nights.count - 1] = combined
            if !only {
                var rest = Night(day: next.day, minutes: next.minutes - minutes,
                                 ahi: next.ahi, apnea: next.apnea, hypopnea: next.hypopnea,
                                 leak: next.leak, pairs: next.pairs.map { max(1, $0 - 1) },
                                 timeline: Array(after.dropFirst(2)), metrics: next.metrics,
                                 provisional: next.provisional, totalLeak: next.totalLeak,
                                 noonAdjustment: .init(start: first.end))
                rest.retainSamples(from: next)
                nights.append(rest)
            }
        }
        var result = archive
        result.nights = nights
        return scoring(result)
    }

    static func decode(_ data: Data, zone: TimeZone, now: Date = .now) throws -> Archive {
        guard data.count <= 65_535 else { throw AirSenseError.malformed }
        let records = try Fields(data).messages[2] ?? []
        guard !records.isEmpty else { throw AirSenseError.noHistory }
        var nights = try records.map { try night(Fields($0), zone: zone, now: now) }
        nights.sort { $0.day < $1.day }
        return try Transfer.validated(Archive(source: source, created: now,
                                              zone: zone.identifier, nights: nights, device: "ResMed AirSense 11"))
    }

    private static func night(_ fields: Fields, zone: TimeZone, now: Date) throws -> Night {
        let start = try fields.date(2), end = try fields.date(3)
        let minutes = fields.values[5] ?? 0
        guard start <= now.addingTimeInterval(300), end > start, end.timeIntervalSince(start) <= 30 * 3600,
              minutes <= 1500 else { throw AirSenseError.malformed }
        var timeline = [Moment]()
        var sessions = 0
        for group in fields.messages[6] ?? [] {
            for record in try Fields(group).messages.values.joined() {
                let session = try Fields(record)
                let time = try session.date(1)
                let duration = session.values[2] ?? 0
                guard duration <= 1500, time >= start, time <= end else { throw AirSenseError.malformed }
                timeline.append(Moment(kind: .maskOn, time: time))
                if duration > 0 {
                    timeline.append(Moment(kind: .maskOff, time: time.addingTimeInterval(Double(duration) * 60)))
                }
                sessions += 1
            }
        }
        timeline.sort { $0.time < $1.time }

        // Zero indices are omitted by protobuf. They are meaningful only on days with usage.
        func index(_ field: Int) -> Double? {
            minutes > 0 ? Double(fields.values[field] ?? 0) / 100 : nil
        }
        var metrics = [Reading]()
        for (field, label) in [(10, "Obstructive apnea index"), (11, "Central apnea index"),
                               (12, "Unclassified apnea index"), (13, "RERA index"), (16, "Cheyne–Stokes respiration")] {
            if let value = index(field) {
                metrics.append(Reading(name: label, value: value, unit: field == 16 ? "min" : "/h"))
            }
        }
        var leak: Double?
        let typical = [(2, "median"), (3, "P95"), (4, "max")]
        let range = [(1, "P5"), (3, "P95")]
        let median = [(2, "median")]
        let channels: [(Int, String, String, [(Int, String)])] = [
            (14, "Leak", "L/min", [(2, "median"), (3, "P70"), (4, "P95"), (5, "max")]),
            (15, "Target pressure", "cmH₂O", typical), (20, "Target EPAP", "cmH₂O", typical),
            (21, "Mask pressure", "cmH₂O", typical), (22, "Tidal volume", "L", typical),
            (23, "Minute ventilation", "L/min", typical), (25, "Respiratory rate", "breaths/min", typical),
            (36, "Blower pressure", "cmH₂O", range), (37, "Flow", "L/s", range),
            (38, "Blower flow", "L/s", median), (29, "Ambient humidity", "mg/L", median),
            (30, "Humidifier temperature", "°C", median), (31, "Heated tube temperature", "°C", median),
            (32, "Humidifier power", "%", median), (33, "Heated tube power", "%", median)
        ]
        for (field, label, unit, keys) in channels where minutes > 0 {
            guard let message = fields.messages[field]?.last else { continue }
            let stats = try Fields(message)
            for (key, percentile) in keys {
                guard let raw = stats.values[key] else { continue }
                let value = Double(raw) * (field == 14 ? 60 : 1) / 100
                if field == 14, key == 4 { leak = value }
                metrics.append(Reading(name: "\(label) \(percentile)", value: value, unit: unit))
            }
        }
        let count = fields.values[39] ?? 0
        return Night(day: Day(local: start, zone: zone), minutes: minutes,
                     ahi: index(7), apnea: index(8), hypopnea: index(9), leak: leak,
                     pairs: count > 0 ? count : sessions, timeline: timeline.isEmpty ? nil : timeline, metrics: metrics,
                     provisional: end > now)
    }

    // Only descend into known messages. Validate lengths before slicing, including unknown fields.
    private struct Fields {
        var values = [Int: Int]()
        var messages = [Int: [Data]]()

        func date(_ field: Int) throws -> Date {
            guard let ms = values[field], (1_262_304_000_000...7_321_190_400_000).contains(ms)
            else { throw AirSenseError.malformed }
            return Date(timeIntervalSince1970: Double(ms) / 1000)
        }

        init(_ data: Data) throws {
            var cursor = data.startIndex
            func varint() throws -> UInt64 {
                var value: UInt64 = 0
                for shift in stride(from: 0, through: 63, by: 7) {
                    guard cursor < data.endIndex else { throw AirSenseError.malformed }
                    let byte = data[cursor]
                    cursor += 1
                    guard shift < 63 || byte < 2 else { throw AirSenseError.malformed }
                    value |= UInt64(byte & 127) << shift
                    if byte < 128 { return value }
                }
                throw AirSenseError.malformed
            }
            while cursor < data.endIndex {
                let tag = try varint()
                guard (8...UInt64(UInt32.max)).contains(tag) else { throw AirSenseError.malformed }
                let field = Int(tag >> 3)
                switch tag & 7 {
                case 0:
                    let raw = try varint()
                    guard let value = Int(exactly: raw) else { throw AirSenseError.malformed }
                    values[field] = value
                case 1: cursor += 8
                case 2:
                    let length = try varint()
                    guard length <= data.endIndex - cursor else { throw AirSenseError.malformed }
                    messages[field, default: []].append(data[cursor..<(cursor + Int(length))])
                    cursor += Int(length)
                case 5: cursor += 4
                default: throw AirSenseError.malformed
                }
                guard cursor <= data.endIndex else { throw AirSenseError.malformed }
            }
        }
    }
}

/// Local estimate using the PAP point tables in myAir 5.7's trend help.
/// The service returns points, not rounding rules. Use whole-unit bands
/// for leak and AHI, and round half a six-minute interval up for usage.
struct AirSenseScore: Equatable {
    // Stable identifier used in saved archives. Display ScoreSource.estimated.label in the UI.
    static let label = "Estimated score"
    let usage: Int
    let seal: Int
    let events: Int
    let mask: Int
    var total: Int { usage + seal + events + mask }

    init?(minutes: Int, leak: Double?, ahi: Double?, pairs: Int?) {
        if minutes == 0, pairs == 0, (leak ?? 0) == 0, (ahi ?? 0) == 0 {
            usage = 0
            seal = 0
            events = 0
            mask = 0
            return
        }
        guard (1...1500).contains(minutes), let pairs, pairs > 0,
              let leak, leak.isFinite, leak >= 0, let ahi, ahi.isFinite, ahi >= 0
        else { return nil }

        usage = Self.usagePoints(minutes)
        // Below 17 L/min earns 20. Each two-unit band costs one point.
        seal = switch leak {
        case ..<17: 20
        case ..<55: 19 - (Int(leak) - 17) / 2
        default: 0
        }
        events = Self.eventPoints(ahi)
        mask = Self.countPoints(pairs)
    }

    static func usagePoints(_ minutes: Int) -> Int {
        minutes < 60 ? 0 : min(70, (minutes + 3) / 6)
    }

    static func eventPoints(_ ahi: Double) -> Int {
        switch ahi {
        case ..<7: 5
        case ..<10: 4
        case ..<13: 3
        case ..<16: 2
        case ..<19: 1
        default: 0
        }
    }

    static func countPoints(_ count: Int) -> Int {
        switch count {
        case 1, 2: 5
        case 3: 4
        case 4: 3
        case 5: 1
        default: 0
        }
    }
}
