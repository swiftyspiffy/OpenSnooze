import Foundation

// Bluetooth v3 family 0 version 6 blocks. Adapted from HMS Homelab's
// hms-cpapdash-parser (MIT, see DreamStationNotices.txt).
struct DreamStationLog {
    static let source = "DreamStation 2 · Bluetooth"
    static let model = "dreamstation_2"
    typealias Problem = DreamStationTransfer.Problem

    private struct Period {
        let span: DateInterval
        var apneas: Int?
        var hypopneas: Int?
    }

    private struct Session {
        var periods = [Period]()
        var events = [Moment]()
        var pressure = [Trace.Point]()
        var leak = [Trace.Point]()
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
        guard !bytes.isEmpty, stream == 1 ? session.end == nil : stream == 2 && !session.hasEvents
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
            var stats = session.periods.count
            offset = sum + 1
            while offset < end - 4 {
                let code = bytes[offset], i = offset + 1
                guard let size = sizes[code], i + size <= end - 4 else { throw Problem.invalid }
                offset = i + size
                if stream == 1 {
                    if (2...4).contains(code) {
                        guard size >= 2 else { throw Problem.invalid }
                        time.addTimeInterval(Double(word(i)))
                        if code == 3 {
                            guard mask == nil else { throw Problem.invalid }
                            mask = time
                        } else if code == 4 {
                            guard let on = mask, time >= on else { throw Problem.invalid }
                            session.periods.append(Period(span: DateInterval(start: on, end: time)))
                            mask = nil
                        }
                    } else if code == 8 {
                        // One statistics row per mask period. Word 9 is a
                        // separate variant excluded from the machine's AHI.
                        guard size >= 24, stats < session.periods.count else { throw Problem.invalid }
                        session.periods[stats].apneas = word(i+2) + word(i+6)
                        session.periods[stats].hypopneas = word(i+16)
                        stats += 1
                    }
                } else if code != 0x12 { // snore histogram has no elapsed time
                    guard size >= 2 else { throw Problem.invalid }
                    time.addTimeInterval(Double(word(i)))
                    switch code {
                    case 0x05, 0x06, 0x07, 0x0a, 0x0c, 0x14, 0x15:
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
                    case 0x0f, 0x10:
                        guard size >= 5 else { throw Problem.invalid }
                        let seconds = 2 * word(i+2)
                        let onset = time.addingTimeInterval(-Double(seconds + Int(bytes[i+4])))
                        session.events.append(Moment(kind: code == 0x10 ? .largeLeak : .periodic, time: onset, seconds: seconds))
                    case 0x11:
                        guard size >= 5 else { throw Problem.invalid }
                        session.leak.append(.init(time: time, value: Double(bytes[i+2])))
                        session.pressure.append(.init(time: time, value: Double(bytes[i+4]) / 10))
                    default: break
                    }
                }
            }
            guard mask == nil else { throw Problem.invalid }
            if stream == 1 { session.end = time }
            offset = end
        }
        if stream == 2 { session.hasEvents = true }
        sessions[id] = session
    }

    func report(zone: TimeZone, now: Date = .now) throws -> Archive {
        var calendar = Day.calendar
        calendar.timeZone = zone
        var days = [Day: [(Int, Period)]]()
        for (id, session) in sessions {
            for period in session.periods where period.span.duration > 0 {
                let start = period.span.start
                guard start.timeIntervalSince1970 > 0, period.span.end <= now.addingTimeInterval(300),
                      period.span.duration <= 86400 else { throw Problem.invalid }
                let day = Day(local: start, zone: zone).advanced(calendar.component(.hour, from: start) < 12 ? -1 : 0)
                days[day, default: []].append((id, period))
            }
        }
        var result = Archive(source: Self.source, created: now, zone: zone.identifier,
                             nights: [], device: "Philips DreamStation 2")
        var lastEnd = Date.distantPast
        for day in days.keys.sorted() {
            let periods = days[day, default: []].sorted { $0.1.span.start < $1.1.span.start }
            var timeline = [Moment](), pressure = [Trace.Point](), leak = [Trace.Point]()
            var seconds = 0.0, apneas = 0, hypopneas = 0, complete = true
            for (id, period) in periods {
                let span = period.span
                guard let session = sessions[id], span.start >= lastEnd else { throw Problem.invalid }
                lastEnd = span.end
                seconds += span.duration
                if let a = period.apneas, let h = period.hypopneas {
                    apneas += a
                    hypopneas += h
                } else { complete = false }
                timeline.append(Moment(kind: .maskOn, time: span.start))
                timeline.append(Moment(kind: .maskOff, time: span.end))
                timeline += session.events.filter { $0.time >= span.start && $0.time < span.end }
                pressure += session.pressure.filter { $0.time > span.start && $0.time <= span.end }
                leak += session.leak.filter { $0.time > span.start && $0.time <= span.end }
            }
            let minutes = Int((seconds / 60).rounded())
            guard minutes > 0 else { continue }
            var traces = [Trace]()
            if !pressure.isEmpty { traces.append(Trace(name: "Pressure", unit: "cmH₂O", points: pressure, sampleSeconds: 120)) }
            if !leak.isEmpty { traces.append(Trace(name: "Total leak", unit: "L/min", points: leak, sampleSeconds: 120)) }
            let values = leak.map(\.value).sorted()
            let p95 = values.isEmpty ? nil : values[Int(ceil(Double(values.count) * 0.95)) - 1]
            func rate(_ count: Int) -> Double? { complete ? Double(count) * 3600 / seconds : nil }
            result.nights.append(Night(day: day, minutes: minutes, ahi: rate(apneas + hypopneas),
                                       apnea: rate(apneas), hypopnea: rate(hypopneas), leak: p95,
                                       pairs: periods.count, timeline: timeline.sorted { $0.time < $1.time },
                                       traces: traces.isEmpty ? nil : traces, totalLeak: true))
        }
        guard !result.nights.isEmpty else { throw Problem.empty }
        return try Transfer.validated(result)
    }
}
