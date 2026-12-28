import Foundation

/// WMEDF uses column-oriented headers but varies sample width within a record.
struct PrismaRecording {
    typealias Problem = Prisma.Problem
    let span: DateInterval
    var flow: FlowRecording?
    var traces = [Trace]()
    var events: [Moment]?

    private struct Channel {
        let name, unit: String
        let width, offset, count, minimum, maximum: Int
        let gain, bias: Double
        var identity: Bool { gain == 1 && bias == 0 }
    }

    init(_ data: Data, zone: TimeZone) throws {
        guard (256...AirSenseCard.fileLimit).contains(data.count) else { throw Problem.invalid }
        func field(_ index: Int, _ length: Int = 8) -> String {
            let i = data.startIndex + index
            return String(decoding: data[i..<(i+length)], as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard ["0","1"].contains(field(0)), let n = Int(field(252,4)), (1...64).contains(n),
              let header = Int(field(184)), header == 256 * (1+n), header < data.count,
              let records = Int(field(236)), records >= -1,
              let seconds = Double(field(244)), (0.01...60).contains(seconds) else { throw Problem.invalid }
        let date = field(168), time = field(176)
        guard date.wholeMatch(of: /[0-9]{2}\.[0-9]{2}\.[0-9]{2}/) != nil,
              time.wholeMatch(of: /[0-9]{2}\.[0-9]{2}\.[0-9]{2}/) != nil else { throw Problem.invalid }
        let d = date.split(separator: ".").compactMap { Int($0) }
        let t = time.split(separator: ".").compactMap { Int($0) }
        var cal = Day.calendar
        cal.timeZone = zone
        let parts = DateComponents(year: 2000 + d[2], month: d[1], day: d[0], hour: t[0], minute: t[1], second: t[2])
        guard let start = cal.date(from: parts), cal.date(start, matchesComponents: parts) else { throw Problem.invalid }
        var stride = 0, channels = [Channel]()
        for i in 0..<n {
            func column(_ c: Int, _ length: Int = 8) -> String { field(256 + c*n + length*i, length) }
            let tag = column(224,32)
            guard tag == "#1" || tag == "#2", let count = Int(column(216)), (1...6000).contains(count),
                  let lo = Int(column(120)), let hi = Int(column(128)), lo < hi,
                  let low = Double(column(104)), let high = Double(column(112)),
                  abs(low) < 1e7, abs(high) < 1e7, low < high else { throw Problem.invalid }
            let width = tag == "#1" ? 1 : 2
            let scale = 1 << (width * 8)
            guard lo >= -scale/2, hi < (lo < 0 ? scale/2 : scale) else { throw Problem.invalid }
            let gain = (high-low) / Double(hi-lo)
            channels.append(Channel(name: column(0,16), unit: column(96).lowercased(), width: width,
                                    offset: stride, count: count, minimum: lo, maximum: hi,
                                    gain: gain, bias: low - Double(lo)*gain))
            stride += count * width
        }
        let actual = (data.count - header) / stride
        let duration = Double(actual)*seconds
        guard actual > 0, duration <= 90000, (data.count-header).isMultiple(of: stride),
              records == -1 || records == actual else { throw Problem.invalid }
        span = DateInterval(start: start, duration: duration)
        func raw(_ c: Channel, _ i: Int) -> Int {
            let j = data.startIndex + header + (i / c.count)*stride + c.offset + (i % c.count)*c.width
            var sample = Int(data[j])
            if c.width == 2 { sample += Int(data[j+1]) << 8 }
            let scale = 1 << (8*c.width)
            return c.minimum < 0 && sample >= scale/2 ? sample-scale : sample
        }
        for c in channels {
            try Task.checkCancellation()
            let rate = Double(c.count)/seconds
            let count = actual*c.count
            if c.name == "RespFlow" || c.name == "FlowFull" {
                guard flow == nil || c.name == "RespFlow", (1...100).contains(rate), rate.rounded() == rate,
                      ["l/min","l/s"].contains(c.unit) else { continue }
                let factor = !c.identity && c.unit == "l/s" ? 60.0 : 1.0
                let shift = c.maximum > 32767 ? 32768 : 0
                var samples = Data(capacity: count * 2)
                for i in 0..<count {
                    let x = raw(c,i)
                    guard (c.minimum...c.maximum).contains(x) else { throw Problem.invalid }
                    samples.append(UInt8(truncatingIfNeeded: x-shift))
                    samples.append(UInt8(truncatingIfNeeded: (x-shift) >> 8))
                }
                let recording = FlowRecording(start: start, hz: Int(rate), gain: c.gain*factor,
                    offset: (c.bias+Double(shift)*c.gain)*factor, samples: samples, relative: c.identity)
                guard recording.valid else { throw Problem.invalid }
                flow = recording
                continue
            }

            let name, unit: String
            var factor = 1.0
            var limit = 1000.0
            switch (c.name,c.unit) {
            case ("Pressure", "hpa"),
                 ("Pressure", "pa"),
                 ("Pressure", "cmh2o"),
                 ("PressureMeasured", "hpa"),
                 ("PressureMeasured", "pa"),
                 ("PressureMeasured", "cmh2o"),
                 ("CPAPPressure", "hpa"),
                 ("CPAPPressure", "pa"),
                 ("CPAPPressure", "cmh2o"),
                 ("IPAP", "hpa"),
                 ("IPAP", "pa"),
                 ("IPAP", "cmh2o"),
                 ("EPAP", "hpa"),
                 ("EPAP", "pa"),
                 ("EPAP", "cmh2o"):
                name = ["Pressure":"Therapy pressure", "PressureMeasured":"Measured pressure",
                        "CPAPPressure":"CPAP pressure"][c.name] ?? c.name
                unit = c.unit == "cmh2o" ? "cmH₂O" : "hPa"
                if c.unit == "pa" { factor = 0.01 }
                limit = 60
            case ("LeakFlowBreath", "l/min"),
                 ("LeakFlowBreath", "l/s"),
                 ("TotalLeakage", "l/min"),
                 ("TotalLeakage", "l/s"):
                name = c.name == "TotalLeakage" ? "Total leak" : "Leak"
                unit = "L/min"
                if c.unit == "l/s" { factor = 60 }
            case ("ObstructLevel", "%"): name = "Obstruction"; unit = "%"; limit = 100
            case ("rRMV", "%"), ("rAMV", "%"): name = "Relative ventilation"; unit = "%"
            case ("SpO2", "%"): name = "SpO₂"; unit = "%"; limit = 100
            case ("HeartFrequency", "bpm"),
                 ("HeartFrequency", "/min"),
                 ("HeartFrequency", "1/min"): name = "Pulse"; unit = "bpm"; limit = 300
            case ("BreathVolume", "ml"): name = "Tidal volume"; unit = "mL"; limit = 5000
            case ("MV", "l/min"): name = "Minute ventilation"; unit = "L/min"
            case ("BreathFrequency", "bpm"), ("BreathFrequency", "/min"),
                 ("BreathFrequency", "1/min"): name = "Breathing rate"; unit = "breaths/min"
            default: continue
            }
            // Match OpenSnooze's card graphs: means of real samples within each minute.
            var points = [Trace.Point]()
            var bucket = 0, sum = 0.0, used = 0
            func flush() {
                if used > 0 {
                    points.append(.init(time: start.addingTimeInterval(Double(bucket)*60), value: sum / Double(used)))
                }
                sum = 0
                used = 0
            }
            for i in 0..<count {
                let minute = Int(Double(i)/rate/60)
                if minute != bucket { flush(); bucket = minute }
                let x = raw(c,i)
                let value = (Double(x)*c.gain + c.bias)*factor
                if (c.minimum...c.maximum).contains(x), (0...limit).contains(value),
                   !(value == 0 && ["SpO2","HeartFrequency"].contains(c.name)) {
                    used += 1
                    sum += value
                }
            }
            flush()
            if !points.isEmpty { traces.append(Trace(name: name, unit: unit, points: points, sampleSeconds: 60)) }
        }
        guard flow != nil || !traces.isEmpty else { throw Problem.invalid }
    }
}

private final class PrismaEvents: NSObject, XMLParserDelegate {
    let span: DateInterval
    var events = [Moment]()
    var recognized = false
    init(_ span: DateInterval) { self.span = span }
    static let kinds: [Int: Moment.Kind] = [
        101:.obstructiveApnea, 102:.centralApnea, 111:.hypopnea, 112:.hypopnea, 121:.rera,
        131:.snore, 151:.flowLimit, 161:.largeLeak, 171:.periodic, 181:.csr, 330:.largeLeak
    ]
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes fields: [String: String]) {
        guard elementName == "RespEvent" else { return }
        guard let id = fields["RespEventID"].flatMap(Int.init) else { parser.abortParsing(); return }
        if [231,241].contains(id) { recognized = true }
        guard let kind = Self.kinds[id] else { return }
        recognized = true
        guard let end = fields["EndTime"].flatMap(Int.init), let length = fields["Duration"].flatMap(Int.init),
              length >= 0, end >= length, Double(end) <= span.duration*10,
              events.count < 100_000 else { parser.abortParsing(); return }
        let time = span.start.addingTimeInterval(Double(end-length)/10)
        events.append(Moment(kind: kind, time: time, seconds: length > 0 ? Int((Double(length)/10).rounded()) : nil))
    }
}

extension PrismaRecording {
    mutating func readEvents(_ xml: Data) throws {
        guard xml.count <= AirSenseCard.fileLimit, let text = String(data: xml, encoding: .utf8),
              !text.contains("<!DOCTYPE"), !text.contains("<!ENTITY") else { throw Problem.invalid }
        let reader = PrismaEvents(span)
        let parser = XMLParser(data: xml)
        parser.shouldResolveExternalEntities = false
        parser.delegate = reader
        guard parser.parse(), parser.parserError == nil else { throw Problem.invalid }
        guard reader.recognized else { return }
        var seen = Set<Moment>()
        events = reader.events.filter { seen.insert($0).inserted }.sorted { $0.time < $1.time }
    }
}
