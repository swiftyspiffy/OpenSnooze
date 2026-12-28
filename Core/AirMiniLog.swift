import Foundation

/// AirMiniKit LoggedData notifications and airmini-sync JSON contain the
/// same event and one-minute rows. Ignore settings and device identifiers.
struct AirMiniLog: Sendable {
    static let bluetoothSource = "AirMini · Bluetooth"

    enum Channel: String, CaseIterable, Sendable {
        case usage = "UsageEvents-TherapyStatusEvent"
        case breathing = "TherapyEvents-RespiratoryEvent"
        case pressure = "TherapyOneMinutePeriodic-InspiratoryPressure"
        case leak = "TherapyOneMinutePeriodic-Leak"
    }

    enum Problem: LocalizedError {
        case invalid, noNights
        var errorDescription: String? {
            switch self {
            case .invalid: String(localized: "Some AirMini data couldn’t be read. Try a fresh sync or choose a Dashboard screenshot.")
            case .noNights: String(localized: "No complete AirMini mask sessions were found. Try again after a full night.")
            }
        }
    }

    private struct Row: Decodable {
        struct Event: Decodable {
            let time, event: String
            let durationSeconds: Double?
        }
        struct Periodic: Decodable {
            let startTime: String
            let interval: Double?
            let values: [Double]
        }
        let dataId: String?
        let events: [Event]?
        let periodic: Periodic?
        let complete: Bool?
    }

    private var status = [Date: Moment.Kind]()
    private var breathing = [Date: Moment]()
    private var samples = [Channel: [Date: Double]]()
    private var pending = Set(Channel.allCases)
    private var receivedBytes = 0
    private var completeBreathing = false
    private var partial = false
    var finished: Bool { pending.isEmpty }

    static func historyStart(now: Date = .now) -> String {
        now.addingTimeInterval(-30 * 86_400).ISO8601Format(.init(includingFractionalSeconds: true))
    }

    static func read(_ data: Data, zone: TimeZone) throws -> Archive {
        guard data.count <= 32 * 1024 * 1024 else { throw Transfer.Problem.tooLarge }
        let rows = try JSONDecoder().decode([String: [Row]].self, from: data)
        var log = Self()
        for channel in Channel.allCases {
            for row in rows[channel.rawValue] ?? [] { try log.append(row, channel: channel) }
        }
        log.completeBreathing = rows[Channel.breathing.rawValue]?.contains { $0.events != nil || $0.complete == true } == true
        return try log.report(zone: zone, source: "AirMini · JSON")
    }

    mutating func acceptChannels(_ response: String) throws {
        struct Answer: Decodable {
            struct Item: Decodable { let dataId: String; let valid: Bool? }
            let dataIds: [Item]?
        }
        struct Reply: Decodable { let result: Answer? }
        let data = Data(response.utf8)
        let answer = try JSONDecoder().decode(Reply.self, from: data).result ?? JSONDecoder().decode(Answer.self, from: data)
        if let ids = answer.dataIds {
            let valid = ids.filter { $0.valid != false }.compactMap { Channel(rawValue: $0.dataId) }
            guard valid.contains(.usage) else { throw Problem.noNights }
            pending.formIntersection(valid)
        }
    }

    mutating func receive(_ json: String) throws {
        struct Message: Decodable {
            struct Body: Decodable { let data: [Row] }
            let params: Body
        }
        receivedBytes += json.utf8.count
        guard receivedBytes <= 32 * 1024 * 1024 else { throw Problem.invalid }
        for row in try JSONDecoder().decode(Message.self, from: Data(json.utf8)).params.data {
            guard let key = row.dataId, let channel = Channel(rawValue: key), pending.contains(channel) else { continue }
            try append(row, channel: channel)
            if row.complete == true {
                pending.remove(channel)
                if channel == .breathing { completeBreathing = true }
            }
        }
    }

    private mutating func append(_ row: Row, channel: Channel) throws {
        func date(_ text: String) throws -> Date {
            guard let value = (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))) ??
                    (try? Date(text, strategy: .iso8601)),
                  (1_199_145_600...7_321_190_400).contains(value.timeIntervalSince1970) else { throw Problem.invalid }
            return value
        }
        guard row.dataId == nil || row.dataId == channel.rawValue else { throw Problem.invalid }
        if let periodic = row.periodic, channel == .pressure || channel == .leak {
            let start = try date(periodic.startTime)
            let step = periodic.interval ?? 60
            guard step == 60, periodic.values.count <= 100_000 else { throw Problem.invalid }
            for (index, value) in periodic.values.enumerated() {
                guard (0...1000).contains(value) else { partial = true; continue }
                samples[channel, default: [:]][start.addingTimeInterval(Double(index) * step)] = value
            }
            guard (samples[channel]?.count ?? 0) <= 150_000 else { throw Problem.invalid }
        }
        for event in row.events ?? [] {
            let time = try date(event.time)
            if channel == .usage {
                switch event.event {
                case "MaskOn": status[time] = .maskOn
                case "MaskOff": status[time] = .maskOff
                case "PowerOff": if status[time] == nil { status[time] = .powerOff }
                default: break
                }
            } else if channel == .breathing {
                let kind: Moment.Kind
                switch event.event {
                case "ApneaEnd":
                    // A classification can accompany the generic apnea at the same time.
                    if breathing[time] != nil { continue }
                    kind = .apnea
                case "CentralApneaEnd": kind = .centralApnea
                case "ObstructiveApneaEnd": kind = .obstructiveApnea
                case "HypopneaEnd": kind = .hypopnea
                case "ReraEnd": kind = .rera
                default: continue
                }
                guard (0...86_400).contains(event.durationSeconds ?? 0) else { throw Problem.invalid }
                breathing[time] = Moment(kind: kind, time: time, seconds: event.durationSeconds.map { Int($0.rounded()) }, endOnly: true)
            }
        }
        guard status.count <= 30_000, breathing.count <= 200_000 else { throw Problem.invalid }
    }

    func report(zone: TimeZone, source: String = AirMiniLog.bluetoothSource, now: Date = .now) throws -> Archive {
        var calendar = Day.calendar
        calendar.timeZone = zone
        var result = Archive(source: source, created: now, zone: zone.identifier, nights: [],
                             device: AirMiniDashboard.device, incomplete: partial)
        var nights = [Day: [Moment]]()
        var opened: Date?
        for (date, kind) in status.sorted(by: { $0.key < $1.key }) {
            if kind == .maskOn {
                if opened != nil { result.incomplete = true }
                opened = date
            } else if let start = opened {
                opened = nil
                guard date.timeIntervalSince(start) <= 24 * 3600, date <= now.addingTimeInterval(300) else { throw Problem.invalid }
                let day = Day(local: start, zone: zone).advanced(calendar.component(.hour, from: start) < 12 ? -1 : 0)
                nights[day, default: []].append(contentsOf: [Moment(kind: .maskOn, time: start), Moment(kind: kind, time: date)])
            } else if kind == .maskOff { result.incomplete = true }
        }
        if opened != nil { result.incomplete = true }
        guard !nights.isEmpty else { throw Problem.noNights }
        let events = breathing.values.sorted { $0.time < $1.time }
        let series = samples.mapValues { $0.sorted { $0.key < $1.key } }
        var cursor = 0, positions = [Channel: Int]()
        for (day, maskEvents) in nights.sorted(by: { $0.key < $1.key }) {
            var nightEvents = maskEvents
            var points = [Channel: [Trace.Point]]()
            var seconds = 0.0
            for i in stride(from: 0, to: maskEvents.count, by: 2) {
                let start = maskEvents[i].time, end = maskEvents[i+1].time
                seconds += end.timeIntervalSince(start)
                while cursor < events.count, events[cursor].time <= end {
                    if events[cursor].time >= start { nightEvents.append(events[cursor]) }
                    cursor += 1
                }
                for (channel, values) in series {
                    var pos = positions[channel] ?? 0
                    while pos < values.count, values[pos].key < end {
                        if values[pos].key >= start { points[channel, default: []].append(.init(time: values[pos].key, value: values[pos].value)) }
                        pos += 1
                    }
                    positions[channel] = pos
                }
            }
            let minutes = Int((seconds / 60).rounded())
            guard minutes > 0 else { continue }
            var traces = [Trace]()
            for (key, name, unit) in [(Channel.pressure, "Pressure", "cmH₂O"), (.leak, "Leak", "L/min")] {
                if let values = points[key] { traces.append(Trace(name: name, unit: unit, points: values)) }
            }
            let leaks = (points[.leak] ?? []).map(\.value).sorted()
            let p95 = leaks.isEmpty ? nil : leaks[Int(ceil(Double(leaks.count) * 0.95)) - 1]
            let apneas = nightEvents.filter { [.apnea, .centralApnea, .obstructiveApnea].contains($0.kind) }.count
            let hypopneas = nightEvents.filter { $0.kind == .hypopnea }.count
            func rate(_ n: Int) -> Double? { completeBreathing ? Double(n) * 3600 / seconds : nil }
            result.nights.append(Night(day: day, minutes: minutes, ahi: rate(apneas + hypopneas), apnea: rate(apneas),
                                       hypopnea: rate(hypopneas), leak: p95, pairs: maskEvents.count / 2,
                                       timeline: nightEvents.sorted { $0.time < $1.time }, traces: traces,
                                       provisional: opened.map { $0 >= maskEvents[0].time && $0.timeIntervalSince(maskEvents[0].time) < 86400 }))
        }
        guard !result.nights.isEmpty else { throw Problem.noNights }
        return try Transfer.validated(result)
    }
}
