import Foundation

/// AirSense 10 and 11 DATALOG. Only numeric signals and recognized event types
/// survive the read. Never retain header identifiers, paths or free text.
enum AirSenseCard {
    // Standalone DATALOG folders don't reliably identify the generation. Require
    // the user's choice at import and keep the original 11 source key for backups.
    enum Model: String, CaseIterable, Sendable {
        case ten = "AirSense 10", eleven = "AirSense 11"

        var source: String { rawValue + " · SD" }
        var modelType: String { self == .ten ? "airsense_10" : "airsense_11" }
    }

    static let byteLimit = 64 << 20
    static let fileLimit = 16 << 20

    enum Problem: LocalizedError {
        case format, size, overlap, empty
        var errorDescription: String? {
            switch self {
            case .format: String(localized: "Couldn’t read the AirSense EDF records. Check the card and try again.")
            case .size: String(localized: "Choose a smaller folder or ZIP.")
            case .overlap: String(localized: "Overlapping sessions found. Choose one machine and check its time zone.")
            case .empty: String(localized: "Select the AirSense DATALOG folder or a ZIP containing it.")
            }
        }
    }

    static func accepts(_ path: String) -> Bool {
        guard let name = path.split(separator: "/").last, !name.hasPrefix("."),
              !path.contains("__MACOSX") else { return false }
        return name.uppercased().wholeMatch(of: /[0-9]{8}_[0-9]{6}_(BRP|PLD|EVE)\.EDF/) != nil
    }

    static func read(_ url: URL, model: Model, zone: TimeZone, through end: Day) throws -> Archive {
        let scope = url.startAccessingSecurityScopedResource()
        defer { if scope { url.stopAccessingSecurityScopedResource() } }
        func readFile(_ url: URL, limit: Int) throws -> Data {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let data = try handle.read(upToCount: limit+1) ?? Data()
            guard data.count <= limit else { throw Problem.size }
            return data
        }
        let dates = end.advanced(-7).iso.filter(\.isNumber)...end.advanced(1).iso.filter(\.isNumber)
        if url.pathExtension.lowercased() == "zip" {
            let data = try readFile(url, limit: Transfer.limit)
            do {
                let files = try MyAirAccount.tables(data, cardDates: dates)
                return try decode(files, model: model, zone: zone, through: end)
            } catch is MyAirAccount.Problem { throw Problem.format }
        }
        let fm = FileManager.default
        func children(_ folder: URL) throws -> [URL] {
            try fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isSymbolicLinkKey, .isDirectoryKey],
                                       options: [.skipsHiddenFiles]).filter {
                try $0.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true
            }
        }
        let root = try children(url)
        let folder = root.first { $0.lastPathComponent.uppercased() == "DATALOG" }
        let items = try folder.map(children) ?? root
        var urls = items.filter { accepts($0.lastPathComponent) }
        for child in items where child.lastPathComponent.wholeMatch(of: /[0-9]{8}/) != nil {
            guard dates.contains(child.lastPathComponent) else { continue }
            if try child.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true {
                urls += try children(child).filter { accepts($0.lastPathComponent) }
            }
        }
        var files = [String: Data]()
        var remaining = byteLimit
        for url in urls {
            try Task.checkCancellation()
            let name = url.lastPathComponent
            let stamp = String(name.prefix(8))
            guard dates.contains(stamp) else { continue }
            let data = try readFile(url, limit: min(remaining, fileLimit))
            remaining -= data.count
            guard files.updateValue(data, forKey: name) == nil else { throw Problem.overlap }
        }
        return try decode(files, model: model, zone: zone, through: end)
    }

    static func decode(_ files: [String: Data], model: Model, zone: TimeZone, through end: Day, now: Date = .now) throws -> Archive {
        var byDay = [Day: [FlowRecording]]()
        var events = [Moment]()
        var eventStarts = Set<Date>()
        var channels = [Day: [String: Trace]]()
        var calendar = Day.calendar
        calendar.timeZone = zone
        func day(_ time: Date) -> Day {
            Day(local: time, zone: zone).advanced(calendar.component(.hour, from: time) < 12 ? -1 : 0)
        }
        for (name, data) in files.sorted(by: { $0.key < $1.key }) where accepts(name) {
            try Task.checkCancellation()
            let file = try EDF(data, zone: zone)
            let date = day(file.start)
            if name.uppercased().hasSuffix("_EVE.EDF") {
                let list = try file.events()
                events += list
                guard eventStarts.insert(file.start).inserted else { throw Problem.overlap }
                continue
            }
            guard date >= end.advanced(-6), date <= end else { continue }
            if name.uppercased().hasSuffix("_BRP.EDF") {
                byDay[date, default: []].append(try file.flow())
            }
            for trace in try file.minuteSignals() {
                channels[date, default: [:]][trace.name, default: Trace(name: trace.name, unit: trace.unit, points: [])].points += trace.points
            }
        }
        var nights = [Night]()
        for date in byDay.keys.sorted() {
            let spans = byDay[date]!.sorted { $0.start < $1.start }
            guard zip(spans, spans.dropFirst()).allSatisfy({ $0.end <= $1.start }) else { throw Problem.overlap }
            let minutes = Int((spans.reduce(0) { $0 + $1.end.timeIntervalSince($1.start) } / 60).rounded())
            guard (1...1500).contains(minutes) else { throw Problem.format }
            var timeline = spans.flatMap { [Moment(kind: .therapyStart, time: $0.start), Moment(kind: .therapyStop, time: $0.end)] }
            let markers = events.filter { event in spans.contains { $0.start <= event.time && event.time <= $0.end } }
            timeline += markers
            timeline.sort { $0.time < $1.time }
            let readings = channels[date, default: [:]].values.sorted { $0.name < $1.name }.compactMap { input -> Trace? in
                var trace = input
                var times = Set<Date>()
                trace.points = trace.points.filter { point in times.insert(point.time).inserted && spans.contains { $0.start <= point.time && point.time < $0.end } }
                    .sorted { $0.time < $1.time }
                return trace.points.isEmpty ? nil : trace
            }
            let classified = markers.filter { [.apnea, .obstructiveApnea, .centralApnea, .hypopnea].contains($0.kind) }
            // An event file for another session cannot establish a zero rate.
            // Accept session files or a single noon-to-noon annotation file.
            let noon = SleepWindow(day: date, timeZone: zone.identifier)?.interval.start
            let hasEvents = noon.map(eventStarts.contains) == true || spans.allSatisfy { eventStarts.contains($0.start) }
            let rate = hasEvents ? Double(classified.count) * 60 / Double(minutes) : nil
            nights.append(Night(day: date, minutes: minutes, ahi: rate, timeline: timeline,
                                traces: readings.isEmpty ? nil : readings, provisional: date >= day(now), airflow: spans))
        }
        guard !nights.isEmpty else { throw Problem.empty }
        return try Transfer.validated(Archive(source: model.source, created: now, zone: zone.identifier,
                                              nights: nights, device: "ResMed " + model.rawValue))
    }

    private struct EDF {
        struct Signal {
            let label, unit: String
            let count, offset: Int
            let gain, bias: Double
        }
        let data: Data
        let start: Date
        let seconds: Double
        let records, header, stride: Int
        let signals: [Signal]

        init(_ data: Data, zone: TimeZone) throws {
            guard data.count >= 256 && data.count <= fileLimit else { throw Problem.format }
            func text(_ start: Int, _ count: Int) -> String {
                let i = data.startIndex + start
                return String(decoding: data[i..<(i+count)], as: UTF8.self).trimmingCharacters(in: .whitespaces)
            }
            guard text(0,8) == "0", let n = Int(text(252,4)), (1...64).contains(n),
                  let size = Int(text(184,8)), size == 256*(1+n), size <= data.count,
                  let count = Int(text(236,8)), (0...100000).contains(count),
                  let length = Double(text(244,8)), (0...60).contains(length) else { throw Problem.format }
            let date = text(168,8).split(separator: ".").compactMap { Int($0) }
            let time = text(176,8).split(separator: ".").compactMap { Int($0) }
            guard date.count == 3, time.count == 3 else { throw Problem.format }
            var cal = Day.calendar
            cal.timeZone = zone
            let parts = DateComponents(year: 2000+date[2], month: date[1], day: date[0], hour: time[0], minute: time[1], second: time[2])
            guard let instant = cal.date(from: parts), cal.date(instant, matchesComponents: parts) else { throw Problem.format }
            var offset = 0, list = [Signal]()
            for i in 0..<n {
                func field(_ column: Int) -> String { text(256+column*n+i*8,8) }
                guard let per = Int(field(216)), (1...10000).contains(per),
                      let low = Double(field(104)), let high = Double(field(112)),
                      let lo = Double(field(120)), let hi = Double(field(128)),
                      hi > lo, lo >= -32768, hi <= 32767,
                      abs(low) < 1e7, abs(high) < 1e7 else { throw Problem.format }
                guard hi-lo >= 1 else { throw Problem.format }
                let gain = (high-low)/(hi-lo)
                list.append(Signal(label: text(256+16*i,16).lowercased(), unit: field(96).lowercased(), count: per,
                                   offset: offset, gain: gain, bias: low - lo*gain))
                offset += per*2
            }
            guard size + count*offset == data.count else { throw Problem.format }
            self.data = data
            signals = list
            header = size
            stride = offset
            records = count
            seconds = length
            start = instant
        }

        private func block(_ channel: Signal, _ record: Int) -> Data {
            let index = data.startIndex + header + record*stride + channel.offset
            return data[index..<(index + channel.count*2)]
        }

        func flow() throws -> FlowRecording {
            guard seconds == 60, records > 0, let flow = signals.first(where: { $0.label == "flow.40ms" || $0.label == "flow" }),
                  flow.count == 1500, ["l/s","l/min"].contains(flow.unit) else { throw Problem.format }
            var samples = Data(capacity: records * flow.count * 2)
            for i in 0..<records { samples.append(block(flow, i)) }
            let scale = flow.unit == "l/s" ? 60.0 : 1
            return FlowRecording(start: start, hz: 25, gain: flow.gain * scale, offset: flow.bias * scale, samples: samples)
        }

        func minuteSignals() throws -> [Trace] {
            guard seconds == 60 else { throw Problem.format }
            return signals.compactMap { signal in
                let name: String, unit: String, scale: Double
                switch signal.label {
                case "press.40ms", "press.2s", "maskpress.2s", "mask pres", "therapy pres":
                    guard ["cmh2o","hpa"].contains(signal.unit) else { return nil }
                    name = ["press.2s", "therapy pres"].contains(signal.label) ? "Therapy pressure" : "Mask pressure"
                    unit = "cmH₂O"
                    scale = signal.unit == "hpa" ? 1.019716 : 1
                case "leak.2s", "leak":
                    guard ["l/s","l/min"].contains(signal.unit) else { return nil }
                    name = "Leak"; unit = "L/min"; scale = signal.unit == "l/s" ? 60 : 1
                default: return nil
                }
                var trace = Trace(name: name, unit: unit, points: [])
                for i in 0..<records {
                    let bytes = block(signal, i)
                    let raw = bytes.withUnsafeBytes { $0.loadUnaligned(as: Int16.self) }
                    let value = (Double(Int16(littleEndian: raw))*signal.gain + signal.bias)*scale
                    trace.points.append(.init(time: start.addingTimeInterval(Double(i)*seconds), value: value))
                }
                return trace
            }
        }

        func events() throws -> [Moment] {
            guard records > 0, let annotation = signals.first(where: { $0.label == "edf annotations" }) else { throw Problem.format }
            var result = [Moment]()
            for record in 0..<records {
                for tal in block(annotation, record).split(separator: 0) where !tal.isEmpty {
                    let fields = tal.split(separator: 20, omittingEmptySubsequences: false)
                    guard fields.count >= 2, let first = fields.first else { throw Problem.format }
                    let time = first.split(separator: 21, omittingEmptySubsequences: false)
                    guard let offset = time.first.flatMap({ Double(String(decoding: $0, as: UTF8.self)) }),
                          abs(offset) <= 172800 else { throw Problem.format }
                    // EDF+ permits fractional seconds. Keep onset precision and
                    // round only the duration that Moment stores as whole seconds.
                    var duration: Int?
                    if time.count > 1 {
                        guard time.count == 2, let value = Double(String(decoding: time[1], as: UTF8.self)),
                              (0...86400).contains(value) else { throw Problem.format }
                        duration = Int(value.rounded())
                    }
                    for field in fields.dropFirst() where !field.isEmpty {
                        let kind: Moment.Kind
                        switch String(decoding: field, as: UTF8.self).lowercased() {
                        case "obstructive apnea": kind = .obstructiveApnea
                        case "central apnea": kind = .centralApnea
                        case "apnea": kind = .apnea
                        case "hypopnea": kind = .hypopnea
                        case "arousal", "rera": kind = .rera
                        default: continue
                        }
                        result.append(Moment(kind: kind, time: start.addingTimeInterval(offset), seconds: duration))
                    }
                }
            }
            return result
        }
    }
}

extension Archive {
    var airSenseCard: AirSenseCard.Model? {
        AirSenseCard.Model.allCases.first { $0.source == source }
    }
}
