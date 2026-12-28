import Foundation

// Bluetooth v3 family 0 version 6 blocks. Adapted from HMS Homelab's
// hms-cpapdash-parser (MIT, see DreamStationNotices.txt).
struct DreamStationLog {
    static let source = "DreamStation 2 · Bluetooth"
    static let model = "dreamstation_2"
    typealias Problem = DreamStationTransfer.Problem

    private struct Period {
        let span: DateInterval
        var summary: Night.DreamStationPeriod
        var events = [Moment]()
        var pressure = [Trace.Point]()
        var delivered = [Trace.Point]()
        var leak = [Trace.Point]()
    }

    private struct Session {
        var periods = [Period]()
        var events = [Moment]()
        var pressure = [Trace.Point]()
        var leak = [Trace.Point]()
        var delivered = [Trace.Point]()
        var end: Date?
        var hasEvents = false
    }

    private var sessions = [Int: Session]()
    func lastUse(_ id: Int) -> Date? { sessions[id]?.end }

    private static func crc(_ data: ArraySlice<UInt8>) -> UInt32 {
        var value = UInt32.max
        for byte in data {
            value ^= UInt32(byte)
            // Philips feeds each byte as a zero-extended 32-bit word.
            for _ in 0..<32 {
                value = value << 1 ^ (value & 0x8000_0000 == 0 ? 0 : 0x04c1_1db7)
            }
        }
        return value
    }

    mutating func append(_ bytes: [UInt8], stream: UInt8, session id: Int) throws {
        var session = sessions[id] ?? Session()
        guard UInt32(exactly: id) != nil, !bytes.isEmpty, stream == 1 ? session.end == nil : stream == 2 && !session.hasEvents
        else { throw Problem.invalid }
        var offset = 0
        func word(_ i: Int) -> Int { Int(bytes[i]) | Int(bytes[i+1]) << 8 }
        func long(_ i: Int) -> Int { word(i) | word(i+2) << 16 }
        while offset < bytes.count {
            let start = offset
            guard bytes.count - start >= 21, bytes[start] == 3,
                  bytes[start+3...start+6].elementsEqual([0, 0, 6, stream]), long(start+7) == id
            else { throw Problem.invalid }
            let end = start + word(start+1)
            let table = start + 16, sum = table + 2 * Int(bytes[start+15])
            guard end <= bytes.count, sum + 5 <= end,
                  bytes[start..<sum].reduce(0, &+) == bytes[sum],
                  Self.crc(bytes[sum+1..<end-4]) == UInt32(long(end-4)) else { throw Problem.invalid }
            var sizes = [UInt8: Int]()
            for i in stride(from: table, to: sum, by: 2) {
                guard sizes.updateValue(Int(bytes[i+1]), forKey: bytes[i]) == nil else { throw Problem.invalid }
            }
            var time = Date(timeIntervalSince1970: Double(long(start+11)))
            var mask: Date?
            var awaitingStats: Int?
            offset = sum + 1
            while offset < end - 4 {
                let code = bytes[offset], i = offset + 1
                guard let size = sizes[code], i + size <= end - 4 else { throw Problem.invalid }
                offset = i + size
                if stream == 1 {
                    if code == 1 {
                        // Validate the boundaries of nested historical TLVs
                        // without interpreting or retaining settings.
                        var field = i
                        while field < offset {
                            guard field + 2 <= offset else { throw Problem.invalid }
                            field += 2 + Int(bytes[field+1])
                            guard field <= offset else { throw Problem.invalid }
                        }
                    } else if (2...4).contains(code) {
                        guard size >= 2 else { throw Problem.invalid }
                        time.addTimeInterval(Double(word(i)))
                        if code == 3 {
                            guard mask == nil else { throw Problem.invalid }
                            mask = time
                        } else if code == 4 {
                            guard let on = mask, on.timeIntervalSince1970 > 0, time >= on,
                                  time.timeIntervalSince(on) <= 86_400, time <= Date.now.addingTimeInterval(300),
                                  on >= (session.periods.last?.span.end ?? .distantPast) else { throw Problem.invalid }
                            awaitingStats = session.periods.count
                            session.periods.append(Period(span: DateInterval(start: on, end: time),
                                                          summary: .init(session: UInt32(id))))
                            mask = nil
                        }
                    } else if code == 5 {
                        guard size >= 4 else { throw Problem.invalid }
                    } else if code == 8 {
                        // One statistics row per mask period. Word 9 is a
                        // separate variant excluded from the machine's AHI.
                        // HMS defines the first twelve words. Skip any
                        // remaining bytes using this block’s declared size.
                        guard size >= 24, let stats = awaitingStats, mask == nil else { throw Problem.invalid }
                        session.periods[stats].summary.counts = .init(
                            obstructive: UInt16(word(i+2)), clear: UInt16(word(i+6)),
                            main: UInt16(word(i+16)), alternate: UInt16(word(i+18)))
                        awaitingStats = nil
                    }
                } else if code == 0x12 {
                    // Histogram pressure and count, no clock delta.
                    guard size >= 4 else { throw Problem.invalid }
                } else {
                    guard size >= 2 else { throw Problem.invalid }
                    time.addTimeInterval(Double(word(i)))
                    switch code {
                    case 0x01:
                        guard size >= 3 else { throw Problem.invalid }
                        session.delivered.append(.init(time: time, value: Double(bytes[i+2]) / 10))
                    case 0x0b:
                        guard size >= 4 else { throw Problem.invalid }
                        // Byte 2 is unresolved. Only the end offset is known.
                        let end = time.addingTimeInterval(-Double(bytes[i+3]))
                        session.events.append(Moment(kind: .alternateHypopnea, time: end, endOnly: true))
                    case 0x05, 0x06, 0x07, 0x0c, 0x14:
                        guard size >= 3 else { throw Problem.invalid }
                        let kind: Moment.Kind = switch code {
                        case 5: .rera
                        case 6: .obstructiveApnea
                        case 7: .clearAirway
                        case 12: .flowLimit
                        default: .hypopnea
                        }
                        let delay = Int(bytes[i+2])
                        session.events.append(Moment(kind: kind, time: time.addingTimeInterval(-Double(delay)),
                                                     seconds: code == 0x14 ? delay : nil, endOnly: code != 0x14))
                    case 0x0d: session.events.append(Moment(kind: .snore, time: time))
                    case 0x0e, 0x0f, 0x10:
                        guard size >= 5 else { throw Problem.invalid }
                        let kind: Moment.Kind = code == 0x0e ? .variableBreathing : code == 0x0f ? .periodic : .largeLeak
                        let seconds = 2 * word(i+2)
                        let onset = time.addingTimeInterval(-Double(seconds + Int(bytes[i+4])))
                        session.events.append(Moment(kind: kind, time: onset, seconds: seconds))
                    case 0x11:
                        guard size >= 5 else { throw Problem.invalid }
                        session.leak.append(.init(time: time, value: Double(bytes[i+2])))
                        session.pressure.append(.init(time: time, value: Double(bytes[i+4]) / 10))
                    default: break // No verified DS2 meaning for 0A, 15 or unknown codes.
                    }
                }
            }
            guard mask == nil else { throw Problem.invalid }
            if stream == 1 { session.end = max(time, session.end ?? time) }
            offset = end
        }
        if stream == 2 { session.hasEvents = true }
        sessions[id] = session
    }

    func report(zone: TimeZone, now: Date = .now) throws -> Archive {
        var calendar = Day.calendar
        calendar.timeZone = zone
        var days = [Day: [Period]]()
        for session in sessions.values {
            for var period in session.periods where period.span.duration > 0 {
                let start = period.span.start
                guard start.timeIntervalSince1970 > 0, period.span.end <= now.addingTimeInterval(300),
                      period.span.duration <= 86400 else { throw Problem.invalid }
                let day = Day(local: start, zone: zone).advanced(calendar.component(.hour, from: start) < 12 ? -1 : 0)
                let end = period.span.end
                period.summary.details = session.hasEvents
                period.events = session.events.filter { $0.time >= start && $0.time < end }
                period.delivered = session.delivered.filter { $0.time >= start && $0.time < end }
                period.pressure = session.pressure.filter { $0.time > start && $0.time <= end }
                period.leak = session.leak.filter { $0.time > start && $0.time <= end }
                days[day, default: []].append(period)
            }
        }
        var result = Archive(source: Self.source, created: now, zone: zone.identifier,
                             nights: [], device: "Philips DreamStation 2")
        var lastEnd = Date.distantPast
        for day in days.keys.sorted() {
            let periods = days[day, default: []].sorted { $0.span.start < $1.span.start }
            for period in periods {
                guard period.span.start >= lastEnd else { throw Problem.invalid }
                lastEnd = period.span.end
            }
            if let night = Self.night(day, periods) { result.nights.append(night) }
        }
        guard !result.nights.isEmpty else { throw Problem.empty }
        return try Transfer.validated(result)
    }

    private static func night(_ day: Day, _ periods: [Period]) -> Night? {
        let seconds = periods.reduce(0.0) { $0 + $1.span.duration }
        let minutes = Int((seconds / 60).rounded())
        guard minutes > 0 else { return nil }
        var timeline = [Moment]()
        for period in periods {
            timeline.append(Moment(kind: .maskOn, time: period.span.start))
            timeline += period.events
            timeline.append(Moment(kind: .maskOff, time: period.span.end))
        }
        var traces = [Trace]()
        func add(_ name: String, _ unit: String, _ key: KeyPath<Period, [Trace.Point]>, interval: Int? = nil) {
            let points = periods.flatMap { $0[keyPath: key] }.sorted { $0.time < $1.time }
            if !points.isEmpty { traces.append(Trace(name: name, unit: unit, points: points, sampleSeconds: interval)) }
        }
        add("Interval average pressure", "cmH₂O", \.pressure, interval: 120)
        add("Total leak", "L/min", \.leak, interval: 120)
        add("Delivered pressure", "cmH₂O", \.delivered)
        let leaks = periods.flatMap(\.leak).map(\.value).sorted()
        let p95 = leaks.isEmpty ? nil : leaks[Int(ceil(Double(leaks.count) * 0.95)) - 1]
        var night = Night(day: day, minutes: minutes, leak: p95, pairs: periods.count,
                          timeline: timeline.sorted { $0.time < $1.time }, traces: traces.isEmpty ? nil : traces,
                          totalLeak: true, dreamStationPeriods: periods.map(\.summary))
        let counts = periods.compactMap(\.summary.counts)
        // Incomplete counters cannot establish a rate, including a zero rate.
        if counts.count == periods.count {
            let obstructive = counts.reduce(0) { $0 + Int($1.obstructive) }
            let clear = counts.reduce(0) { $0 + Int($1.clear) }
            let main = counts.reduce(0) { $0 + Int($1.main) }
            let alternate = counts.reduce(0) { $0 + Int($1.alternate) }
            func rate(_ n: Int) -> Double { Double(n) * 3600 / seconds }
            night.ahi = rate(obstructive + clear + main)
            night.apnea = rate(obstructive + clear)
            night.hypopnea = rate(main)
            night.metrics = [Reading(name: "Obstructive", value: Double(obstructive), unit: ""),
                             Reading(name: "Clear airway", value: Double(clear), unit: ""),
                             Reading(name: "Hypopneas", value: Double(main), unit: ""),
                             Reading(name: "Alternate hypopneas", value: Double(alternate), unit: "")]
        }
        return night
    }

    // A replay can omit details for one session, or contain only a late
    // mask period. Rebuild totals from the original counters and exact spans.
    static func merging(_ incoming: Night, with prior: Night) -> Night {
        func split(_ night: Night) -> [Period]? {
            let spans = night.intervals
            guard let summaries = night.dreamStationPeriods, summaries.count == spans.count,
                  !spans.isEmpty else { return nil }
            func points(_ name: String, in span: DateInterval, instant: Bool = false) -> [Trace.Point] {
                let series = night.traces?.first { $0.name == name }
                return series?.points.filter {
                    instant ? ($0.time >= span.start && $0.time < span.end) : ($0.time > span.start && $0.time <= span.end)
                } ?? []
            }
            return zip(spans, summaries).map { span, summary in
                let marks = night.timeline?.filter { $0.kind.breathing && $0.time >= span.start && $0.time < span.end }
                return Period(span: span, summary: summary, events: marks ?? [],
                              pressure: points("Interval average pressure", in: span),
                              delivered: points("Delivered pressure", in: span, instant: true),
                              leak: points("Total leak", in: span))
            }
        }
        guard var periods = split(incoming), let previous = split(prior) else {
            // Legacy backups carry no session numbers. Keep a richer whole
            // night on an identical summary-only replay, never splice it.
            if incoming.intervals == prior.intervals, incoming.traces == nil,
               incoming.timeline?.contains(where: { $0.kind.breathing }) != true,
               prior.traces != nil || prior.timeline?.contains(where: { $0.kind.breathing }) == true { return prior }
            return incoming
        }
        for old in previous {
            if let i = periods.firstIndex(where: { $0.span == old.span && $0.summary.session == old.summary.session }) {
                let counts = periods[i].summary.counts ?? old.summary.counts
                if !periods[i].summary.details { periods[i] = old }
                periods[i].summary.counts = counts
            } else if !periods.contains(where: { $0.span.start < old.span.end && old.span.start < $0.span.end }) {
                periods.append(old)
            }
        }
        return night(incoming.day, periods.sorted { $0.span.start < $1.span.start }) ?? incoming
    }
}
