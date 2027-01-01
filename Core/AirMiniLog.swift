import Foundation

/// Read airmini-sync exports. Only the hardware test build also accepts live streams.
struct AirMiniLog: Sendable {
    // Keep the original source identifier for merging previously saved reports.
    static let bluetoothSource = "AirMini · Bluetooth"
    private static let limit = 32 * 1024 * 1024
    private static let inactivity: Duration = .seconds(35)

    enum Channel: String, CaseIterable, Sendable {
        case usage = "UsageEvents-TherapyStatusEvent"
        case breathing = "TherapyEvents-RespiratoryEvent"
        case pressure = "TherapyOneMinutePeriodic-InspiratoryPressure"
        case leak = "TherapyOneMinutePeriodic-Leak"
    }

    enum Problem: LocalizedError {
        case invalid, noNights
        #if AIRMINI_ACCESSORY || SWIFT_PACKAGE
        case missingStream, usageRejected, timeout
        #endif
        var errorDescription: String? {
            switch self {
            case .invalid: String(localized: "Some AirMini data couldn’t be read. Try a fresh sync or choose a Dashboard screenshot.")
            case .noNights: String(localized: "No complete AirMini mask sessions were found. Try again after a full night.")
            #if AIRMINI_ACCESSORY || SWIFT_PACKAGE
            case .missingStream: String(localized: "AirMini didn’t identify the download. Reconnect and try again.", table: "AirMini")
            case .usageRejected: String(localized: "AirMini declined the request for usage records.", table: "AirMini")
            case .timeout: String(localized: "The read took too long. Please try again.")
            #endif
            }
        }
    }

    // Accept numeric and Boolean completion flags. Settings history has
    // different semantics and is never decoded through this type.
    private struct Flag: Decodable {
        let value: Bool
        init(from decoder: Decoder) throws {
            let field = try decoder.singleValueContainer()
            if let flag = try? field.decode(Bool.self) { value = flag }
            else if let number = try? field.decode(Int.self), number == 0 || number == 1 { value = number == 1 }
            else { throw Problem.invalid }
        }
    }

    private enum Input {
        case bluetoothMinutes, jsonExport
    }

    private struct Row: Decodable {
        struct Event: Decodable {
            let time, event: String
            let durationSeconds, backdateSeconds: Double?
        }
        struct Periodic: Decodable {
            let startTime: String
            let interval: Double?
            let values: [Double]
        }
        let dataId: String?
        let events: [Event]?
        let periodic: Periodic?
        let complete: Flag?
    }

    private struct Marker: Hashable {
        let time: Date
        let kind: Moment.Kind
        let endOnly: Bool
    }

    private struct Detail {
        let duration: Int?
        let backdate: Int
    }

    private var status = [Date: Set<Moment.Kind>]()
    private var statusCount = 0
    private var breathing = [Marker: Detail]()
    private var samples = [Channel: [Date: Double]]()
    private var hasBreathing = false
    private var partial = false
    #if AIRMINI_ACCESSORY || SWIFT_PACKAGE
    private var stream: UInt64?
    private var early = [(id: UInt64, data: Data)]()
    private var receivedBytes = 0
    private(set) var pending = Set(Channel.allCases)
    private(set) var deadline: ContinuousClock.Instant
    var finished: Bool { stream != nil && pending.isEmpty }

    init(now: ContinuousClock.Instant = .now) {
        deadline = now.advanced(by: Self.inactivity)
    }

    static func historyStart(now: Date = .now) -> String {
        now.addingTimeInterval(-30 * 86_400).ISO8601Format(.init(includingFractionalSeconds: true))
    }
    #endif

    // Files are channel dictionaries, with no request, stream or terminal
    // requirement. Preserve the existing L/min convention for untagged exports.
    static func read(_ data: Data, zone: TimeZone) throws -> Archive {
        guard data.count <= limit else { throw Transfer.Problem.tooLarge }
        let rows = try JSONDecoder().decode([String: [Row]].self, from: data)
        var log = Self()
        for channel in Channel.allCases {
            for row in rows[channel.rawValue] ?? [] { try log.append(row, channel: channel, input: .jsonExport) }
        }
        return try log.build(zone: zone, source: "AirMini · JSON", now: .now)
    }

    #if AIRMINI_ACCESSORY || SWIFT_PACKAGE
    mutating func acceptChannels(_ response: String, now: ContinuousClock.Instant = .now) throws {
        struct Answer: Decodable {
            struct Item: Decodable { let dataId: String; let valid: Flag? }
            let logStreamId: UInt64?
            let dataIds: [Item]?
        }
        guard now < deadline else { throw Problem.timeout }
        guard stream == nil, response.utf8.count <= 64 * 1024 else { throw Problem.invalid }
        let answer = try JSONDecoder().decode(Answer.self, from: Data(response.utf8))
        guard let id = answer.logStreamId else { throw Problem.missingStream }
        if let ids = answer.dataIds {
            let rejected = Set(ids.filter { $0.valid?.value == false }.map(\.dataId))
            let valid = ids.filter { !rejected.contains($0.dataId) }.compactMap { Channel(rawValue: $0.dataId) }
            guard valid.contains(.usage) else { throw Problem.usageRejected }
            pending.formIntersection(valid)
        }
        stream = id
        receivedBytes = 0
        defer { early.removeAll() }
        for packet in early where packet.id == id && !finished {
            _ = try consume(packet.data)
        }
        deadline = now.advanced(by: Self.inactivity)
    }

    /// Return true only if the active download made progress. Inspect the
    /// envelope before decoding rows, even when a packet beat its acceptance.
    @discardableResult
    mutating func receive(_ json: String, now: ContinuousClock.Instant = .now) throws -> Bool {
        struct Header: Decodable {
            struct Params: Decodable { let logStreamId: UInt64? }
            let method: String
            let params: Params?
        }
        guard !finished else { return false }
        guard now < deadline else { throw Problem.timeout }
        guard json.utf8.count <= Self.limit else { throw Problem.invalid }
        let data = Data(json.utf8)
        guard let header = try? JSONDecoder().decode(Header.self, from: data),
              header.method == "LoggedData", let id = header.params?.logStreamId else { return false }
        guard let stream else {
            guard early.count < 128, receivedBytes + data.count <= 512 * 1024 else { throw Problem.invalid }
            early.append((id, data))
            receivedBytes += data.count
            return false
        }
        guard id == stream, try consume(data) else { return false }
        deadline = now.advanced(by: Self.inactivity)
        return true
    }

    // Read the channel first. A malformed payload on an unrelated, rejected
    // or already-closed channel must not abort this download.
    private struct Batch: DecodableWithConfiguration {
        private enum Keys: CodingKey { case params, data, dataId }
        var rows = [(Channel, Row)]()

        init(from decoder: Decoder, configuration pending: Set<Channel>) throws {
            let envelope = try decoder.container(keyedBy: Keys.self)
            let params = try envelope.nestedContainer(keyedBy: Keys.self, forKey: .params)
            var data = try params.nestedUnkeyedContainer(forKey: .data)
            while !data.isAtEnd {
                let item = try data.superDecoder()
                let fields = try item.container(keyedBy: Keys.self)
                guard let name = try? fields.decode(String.self, forKey: .dataId),
                      let channel = Channel(rawValue: name), pending.contains(channel) else { continue }
                rows.append((channel, try Row(from: item)))
            }
        }
    }

    private mutating func consume(_ data: Data) throws -> Bool {
        receivedBytes += data.count
        guard receivedBytes <= Self.limit else { throw Problem.invalid }
        var completed = Set<Channel>()
        let before = count
        let batch = try JSONDecoder().decode(Batch.self, from: data, configuration: pending)
        for (channel, row) in batch.rows {
            try append(row, channel: channel, input: .bluetoothMinutes)
            if row.complete?.value == true { completed.insert(channel) }
        }
        // A batch can contain several rows for one signal, in any order.
        pending.subtract(completed)
        return !completed.isEmpty || count > before
    }

    private var count: Int {
        statusCount + breathing.count + (samples[.pressure]?.count ?? 0) + (samples[.leak]?.count ?? 0)
    }
    #endif

    private mutating func append(_ row: Row, channel: Channel, input: Input) throws {
        func date(_ text: String) throws -> Date {
            guard let value = (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))) ??
                    (try? Date(text, strategy: .iso8601)),
                  (1_199_145_600...7_321_190_400).contains(value.timeIntervalSince1970) else { throw Problem.invalid }
            return value
        }
        guard row.dataId == nil || row.dataId == channel.rawValue else { throw Problem.invalid }
        if let periodic = row.periodic {
            guard channel == .pressure || channel == .leak,
                  periodic.interval == 60 || (input == .jsonExport && periodic.interval == nil),
                  periodic.values.count <= 100_000 else { throw Problem.invalid }
            let start = try date(periodic.startTime)
            // The one-minute Bluetooth channel is stored as litresPerSecond
            // by AirMini 1.8.0. Neither the kit nor libairmini rescales it.
            let scale = channel == .leak && input == .bluetoothMinutes ? 60.0 : 1.0
            for (index, raw) in periodic.values.enumerated() {
                let value = raw * scale
                guard (0...1000).contains(value) else { partial = true; continue }
                let time = start.addingTimeInterval(Double(index) * 60)
                if let prior = samples[channel]?[time], prior != value { throw Problem.invalid }
                samples[channel, default: [:]][time] = value
            }
            guard (samples[channel]?.count ?? 0) <= 150_000 else { throw Problem.invalid }
        }
        guard let events = row.events else { return }
        guard channel == .usage || channel == .breathing else { throw Problem.invalid }
        if channel == .breathing && events.isEmpty { hasBreathing = true }
        for event in events {
            let time = try date(event.time)
            if channel == .usage {
                let kind: Moment.Kind
                switch event.event {
                case "MaskOn": kind = .maskOn
                case "MaskOff": kind = .maskOff
                case "PowerOff": kind = .powerOff
                default: continue
                }
                if status[time, default: []].insert(kind).inserted { statusCount += 1 }
            } else {
                let kind: Moment.Kind
                switch event.event {
                case "ApneaEnd": kind = .apnea
                case "CentralApneaEnd": kind = .centralApnea
                case "ObstructiveApneaEnd": kind = .obstructiveApnea
                case "HypopneaEnd": kind = .hypopnea
                case "ReraEnd": kind = .rera
                case "SpO2DesaturationEnd": kind = .desaturation
                case "CsrStart", "CsrEnd": kind = .csr
                case "NoEvent": hasBreathing = true; continue
                default: continue
                }
                hasBreathing = true
                let backdate = kind == .csr ? event.backdateSeconds ?? 0 : 0
                guard (0...86_400).contains(event.durationSeconds ?? 0), (0...86_400).contains(backdate)
                else { throw Problem.invalid }
                let key = Marker(time: time, kind: kind, endOnly: event.event != "CsrStart")
                let duration = event.durationSeconds.map { Int($0.rounded()) }
                if breathing[key] == nil || breathing[key]?.duration == nil {
                    breathing[key] = Detail(duration: duration, backdate: Int(backdate))
                }
            }
        }
        guard statusCount <= 30_000, breathing.count <= 200_000 else { throw Problem.invalid }
    }

    #if AIRMINI_ACCESSORY || SWIFT_PACKAGE
    func report(zone: TimeZone, now: Date = .now) throws -> Archive {
        guard finished else { throw Problem.invalid }
        return try build(zone: zone, source: Self.bluetoothSource, now: now)
    }
    #endif

    private func build(zone: TimeZone, source: String, now: Date) throws -> Archive {
        var calendar = Day.calendar
        calendar.timeZone = zone
        var result = Archive(source: source, created: now, zone: zone.identifier, nights: [],
                             device: AirMiniDashboard.device, incomplete: partial)
        var nights = [Day: [Moment]]()
        var opened: Date?
        func reportingDay(_ start: Date) -> Day {
            Day(local: start, zone: zone).advanced(calendar.component(.hour, from: start) < 12 ? -1 : 0)
        }
        for (date, kinds) in status.sorted(by: { $0.key < $1.key }) {
            // Close before reopening at a shared instant. Prefer a real mask
            // stop when a power interruption reports the same endpoint.
            if kinds.contains(.maskOff) || kinds.contains(.powerOff) {
                if let start = opened {
                    opened = nil
                    guard date.timeIntervalSince(start) <= 24 * 3600, date <= now.addingTimeInterval(300) else { throw Problem.invalid }
                    let stop: Moment.Kind = kinds.contains(.maskOff) ? .maskOff : .powerOff
                    nights[reportingDay(start), default: []].append(contentsOf: [Moment(kind: .maskOn, time: start), Moment(kind: stop, time: date)])
                } else if kinds.contains(.maskOff) { result.incomplete = true }
            }
            if kinds.contains(.maskOn) {
                if opened != nil { result.incomplete = true }
                opened = date
            }
        }
        if opened != nil { result.incomplete = true }
        guard !nights.isEmpty else { throw Problem.noNights }
        // A classified end supersedes its generic apnea marker, but other
        // simultaneous observations are distinct regardless of arrival order.
        let classified = Set(breathing.keys.filter { $0.kind == .centralApnea || $0.kind == .obstructiveApnea }.map(\.time))
        let events = breathing.keys.filter { $0.kind != .apnea || !classified.contains($0.time) }.sorted {
            if $0.time != $1.time { return $0.time < $1.time }
            if $0.kind != $1.kind { return $0.kind.rawValue < $1.kind.rawValue }
            return !$0.endOnly && $1.endOnly
        }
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
                    let marker = events[cursor]
                    if marker.time >= start, let detail = breathing[marker] {
                        // Match the original timestamp to its session first.
                        let corrected = max(start, marker.time.addingTimeInterval(-Double(detail.backdate)))
                        nightEvents.append(Moment(kind: marker.kind, time: corrected, seconds: detail.duration, endOnly: marker.endOnly))
                    }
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
                if let values = points[key] { traces.append(Trace(name: name, unit: unit, points: values, sampleSeconds: 60)) }
            }
            let leaks = (points[.leak] ?? []).map(\.value).sorted()
            let p95 = leaks.isEmpty ? nil : leaks[Int(ceil(Double(leaks.count) * 0.95)) - 1]
            let apneas = nightEvents.filter { [.apnea, .centralApnea, .obstructiveApnea].contains($0.kind) }.count
            let hypopneas = nightEvents.filter { $0.kind == .hypopnea }.count
            func rate(_ n: Int) -> Double? { hasBreathing ? Double(n) * 3600 / seconds : nil }
            result.nights.append(Night(day: day, minutes: minutes, ahi: rate(apneas + hypopneas), apnea: rate(apneas),
                                       hypopnea: rate(hypopneas), leak: p95, pairs: maskEvents.count / 2,
                                       timeline: nightEvents.sorted { $0.time < $1.time }, traces: traces,
                                       provisional: opened.map { reportingDay($0) == day }))
        }
        guard !result.nights.isEmpty else { throw Problem.noNights }
        return try Transfer.validated(result)
    }
}

extension Night {
    /// A later download may omit an optional channel. Reuse only data
    /// covering exactly the same mask intervals, never another day's rates.
    mutating func retainAirMiniChannels(from prior: Night) {
        guard minutes == prior.minutes, !intervals.isEmpty, intervals == prior.intervals else { return }
        if ahi == nil, prior.ahi != nil {
            ahi = prior.ahi
            apnea = prior.apnea
            hypopnea = prior.hypopnea
            let sessions = (timeline ?? []).filter { !$0.kind.breathing }
            let events = (prior.timeline ?? []).filter { $0.kind.breathing }
            timeline = (sessions + events).sorted { $0.time < $1.time }
        }
        for trace in prior.traces ?? [] {
            // Keep the better-covered whole series. Mixing individual samples
            // with a legacy Bluetooth trace could mix different leak scales.
            if let index = traces?.firstIndex(where: { $0.name == trace.name }) {
                guard let current = traces?[index], current.points.count < trace.points.count else { continue }
                traces?[index] = trace
            } else {
                if traces == nil { traces = [] }
                if trace.name == "Pressure" { traces?.insert(trace, at: 0) }
                else { traces?.append(trace) }
            }
            if trace.name == "Leak" { leak = prior.leak }
        }
    }
}
