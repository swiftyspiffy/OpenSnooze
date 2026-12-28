import Foundation

enum PrismaCard {
    typealias Problem = Prisma.Problem

    private struct Path {
        let day: Day
        let serial: Int?
        let key: String
        let signal: Bool

        init?(_ name: String) {
            let parts = name.lowercased().split(separator: "/")
            guard parts.count >= 3, let file = parts.last else { return nil }
            signal = file.hasPrefix("signal_")
            guard file.wholeMatch(of: /(signal_[0-9]{1,8}\.wmedf|event_[0-9]{1,8}\.xml)/) != nil else { return nil }
            let suffix = file.split(separator: "_")[1].prefix(while: \.isNumber)
            let i = parts.count-1
            let date: Substring
            if parts[i-2] == (signal ? "signals" : "events") {
                guard i >= 3, parts[i-3] == "therapy" else { return nil }
                date = parts[i-1]
                serial = nil
                key = parts.dropLast(3).joined(separator: "/") + "/\(date)/\(suffix)"
            } else {
                guard parts[i-1].wholeMatch(of: /[0-9]+/) != nil else { return nil }
                date = parts[i-2]
                serial = i >= 3 ? Int(parts[i-3]) : nil
                key = parts.dropLast().joined(separator: "/") + "/\(suffix)"
            }
            guard date.wholeMatch(of: /[0-9]{8}/) != nil,
                  let day = Day("\(date.prefix(4))-\(date.dropFirst(4).prefix(2))-\(date.suffix(2))") else { return nil }
            self.day = day
        }
    }

    static func accepts(_ name: String, through end: Day) -> Bool {
        guard !name.contains("__MACOSX"), !name.split(separator: "/").contains(where: { $0.hasPrefix(".") }),
              let leaf = name.lowercased().split(separator: "/").last else { return false }
        if ["statistic.psstat","config.pscfg"].contains(leaf) { return true }
        guard let path = Path(name) else { return false }
        return (end.advanced(-6)...end).contains(path.day)
    }

    static func read(_ url: URL, zone: TimeZone, through end: Day) throws -> Archive {
        let scope = url.startAccessingSecurityScopedResource()
        defer { if scope { url.stopAccessingSecurityScopedResource() } }
        func load(_ url: URL, max: Int) throws -> Data {
            guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { throw Problem.invalid }
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            let data = try file.read(upToCount: max+1) ?? Data()
            guard data.count <= max else { throw AirSenseCard.Problem.size }
            return data
        }
        if try url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory != true {
            if url.pathExtension.lowercased() == "zip" {
                do {
                    let files = try MyAirAccount.tables(load(url, max: Transfer.limit), prisma: end)
                    return try decode(files, zone: zone, through: end)
                } catch is MyAirAccount.Problem { throw Problem.invalid }
            }
            return try Prisma.decode(load(url, max: AirSenseCard.fileLimit), zone: zone)
        }
        let keys: Set<URLResourceKey> = [.isDirectoryKey,.isSymbolicLinkKey]
        guard let walk = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { throw Problem.invalid }
        var files = [String:Data]()
        var budget = AirSenseCard.byteLimit
        for case let file as URL in walk {
            try Task.checkCancellation()
            let attrs = try file.resourceValues(forKeys: keys)
            if attrs.isSymbolicLink == true || walk.level > 8 { walk.skipDescendants(); continue }
            if attrs.isDirectory == true { continue }
            let name = file.pathComponents.suffix(walk.level).joined(separator: "/")
            guard accepts(name, through: end) else { continue }
            let data = try load(file, max: min(budget,AirSenseCard.fileLimit))
            budget -= data.count
            files[name] = data
        }
        return try decode(files, zone: zone, through: end)
    }

    static func decode(_ files: [String:Data], zone: TimeZone, through end: Day) throws -> Archive {
        var stats, config: Data?
        var signals = [String:(Path,Data)](), events = [String:Data]()
        var serials = Set<Int>()
        for (name,data) in files where accepts(name, through: end) {
            if let path = Path(name) {
                if let serial = path.serial {
                    guard serial > 0 && serial < 4294967295 else { continue }
                    serials.insert(serial)
                }
                if path.signal {
                    guard signals.updateValue((path,data), forKey: path.key) == nil else { throw Problem.device }
                } else if events.updateValue(data, forKey: path.key) != nil { throw Problem.device }
            } else if name.lowercased().hasSuffix(".psstat") {
                guard stats == nil || stats == data else { throw Problem.device }
                stats = data
            } else {
                guard config == nil || config == data else { throw Problem.device }
                config = data
            }
        }
        guard serials.count <= 1 else { throw Problem.device }
        var archive: Archive
        var firmware: String?
        if let stats {
            archive = try Prisma.decode(stats, config: config, zone: zone)
        } else if let config, let fields = Prisma.object(try Prisma.json(config)["dev"]) {
            let device = try Prisma.Device(fields)
            firmware = device.firmware
            archive = Archive(source: Prisma.source, created: .now, zone: zone.identifier, nights: [],
                              device: device.name, prismaID: device.id)
        } else { throw Problem.invalid }
        if let serial = serials.first {
            let id = Prisma.Device.identifier(serial)
            guard archive.prismaID == nil || archive.prismaID == id else { throw Problem.device }
            archive.prismaID = id
        }
        var sessions = [Day:[PrismaRecording]]()
        var cal = Day.calendar
        cal.timeZone = zone
        for (key,(path,data)) in signals {
            try Task.checkCancellation()
            var recording = try PrismaRecording(data, zone: zone)
            let start = recording.span.start
            let label = Day(local: start, zone: zone).advanced(cal.component(.hour, from: start) < 12 ? -1 : 0)
            guard label == path.day else { throw Problem.invalid }
            if let xml = events[key] { try recording.readEvents(xml) }
            sessions[path.day, default: []].append(recording)
        }
        var nights = Dictionary(uniqueKeysWithValues: archive.nights.map { ($0.day,$0) })
        for (day,list) in sessions {
            let sorted = list.sorted { $0.span.start < $1.span.start }
            guard zip(sorted,sorted.dropFirst()).allSatisfy({ $0.span.end <= $1.span.start }) else {
                throw AirSenseCard.Problem.overlap
            }
            let duration = sorted.reduce(0.0) { $0 + $1.span.duration }
            let minutes = Int((duration/60).rounded())
            if nights[day] == nil && minutes == 0 { continue }
            guard minutes <= 1500 else { throw Problem.invalid }
            var night = nights[day] ?? Night(day: day, minutes: minutes,
                prisma: .init(firmware: firmware ?? archive.nights.first?.prisma?.firmware,
                              card: true, radio: false, recordedOnly: true))
            var timeline = [Moment](), channels = [String:Trace]()
            for item in sorted {
                timeline.append(Moment(kind: .therapyStart, time: item.span.start))
                timeline += item.events ?? []
                timeline.append(Moment(kind: .therapyStop, time: item.span.end))
                for trace in item.traces {
                    if let prior = channels[trace.name], prior.unit != trace.unit { throw Problem.invalid }
                    channels[trace.name, default: Trace(name: trace.name, unit: trace.unit, points: [], sampleSeconds: 60)].points += trace.points
                }
            }
            night.timeline = timeline
            if !channels.isEmpty { night.traces = channels.values.sorted { $0.name < $1.name } }
            let flow = sorted.compactMap(\.flow)
            guard Set(flow.map(\.relative)).count <= 1 else { throw Problem.invalid }
            if !flow.isEmpty { night.airflow = flow }
            // Index for the recording only, never the manufacturer's total AHI.
            if sorted.allSatisfy({ $0.events != nil }) {
                let count = timeline.filter { [.obstructiveApnea,.centralApnea,.hypopnea].contains($0.kind) }.count
                let field = Prisma.columns.last!
                night.metrics = (night.metrics ?? []) + [Reading(name: field.1, value: Double(count)*3600/duration, unit: field.2)]
            }
            nights[day] = night
        }
        archive.nights = nights.values.sorted { $0.day < $1.day }
        guard !archive.nights.isEmpty else { throw Problem.empty }
        _ = try Transfer.backup(archive)
        return try Transfer.validated(archive)
    }

    static func mergeRecordings(_ old: Night, _ new: Night) -> Night {
        func rank(_ night: Night) -> (Double,Int,Int,Int) {
            (night.intervals.reduce(0) { $0 + $1.duration }, night.airflow?.count ?? 0,
             night.timeline?.count ?? 0, night.traces?.count ?? 0)
        }
        let useNew = rank(new) >= rank(old)
        var best = useNew ? new : old
        let other = useNew ? old : new
        guard !other.intervals.isEmpty else { return best }
        // Fill missing channels and non-overlapping sessions across two partial copies.
        // Never add the daily usage or count a recording twice.
        let known = best.intervals
        let additional = other.intervals.filter { interval in
            !known.contains { max($0.start,interval.start) < min($0.end,interval.end) }
        }
        if !additional.isEmpty {
            var timeline = best.timeline ?? []
            for span in additional {
                timeline.append(Moment(kind:.therapyStart,time:span.start))
                timeline += (other.timeline ?? []).filter { $0.kind.breathing && span.contains($0.time) }
                timeline.append(Moment(kind:.therapyStop,time:span.end))
            }
            best.timeline = timeline.sorted {
                if $0.time != $1.time { return $0.time < $1.time }
                return $0.kind == .therapyStop && $1.kind != .therapyStop
            }
            let index = Prisma.columns.last!
            let complete = [best,other].allSatisfy { night in
                night.metrics?.contains { $0.name == index.1 } == true
            }
            best.metrics?.removeAll { $0.name == index.1 }
            if complete {
                let seconds = best.intervals.reduce(0) { $0 + $1.duration }
                let count = timeline.filter { [.obstructiveApnea,.centralApnea,.hypopnea].contains($0.kind) }.count
                best.metrics = (best.metrics ?? []) + [Reading(name:index.1, value:Double(count)*3600/seconds, unit:index.2)]
            }
        }
        if best.intervals == other.intervals {
            if (best.timeline?.count ?? 0) < (other.timeline?.count ?? 0) { best.timeline = other.timeline }
            if best.metrics?.contains(where: { $0.name == Prisma.columns.last!.1 }) != true {
                best.metrics = other.metrics
            }
        }
        let spans = best.intervals
        let allowed = other.intervals.filter { spans.contains($0) }
        if !allowed.isEmpty {
            var subset = other
            subset.traces = other.traces?.map { input in
                var trace = input
                trace.points = trace.points.filter { point in allowed.contains { $0.start <= point.time && point.time < $0.end } }
                return trace
            }
            best.retainSamples(from: subset)
            var flow = best.airflow ?? []
            for item in other.airflow ?? [] where allowed.contains(where: { $0.start == item.start && $0.end == item.end }) {
                if !flow.contains(where: { $0.start == item.start }), flow.isEmpty || flow.first?.relative == item.relative {
                    flow.append(item)
                }
            }
            if !flow.isEmpty { best.airflow = flow.sorted { $0.start < $1.start } }
        }
        return best
    }
}
