import Foundation

enum Transfer {
    static func filename(from start: Day, through end: Day, extension suffix: String) -> String {
        let dates = start == end ? start.iso : "\(start.iso) to \(end.iso)"
        return "OpenSnooze \(dates).\(suffix)"
    }

    enum Problem: LocalizedError {
        case invalid, invalidCSV, cloud, tooLarge
        var errorDescription: String? {
            switch self {
            case .invalid: String(localized: "We couldn’t read this file. Choose an OpenSnooze backup, nightly CSV, AirMini sync JSON, myAir account ZIP, myAir PDF or JSON, or a Transcend capture.")
            case .invalidCSV: String(localized: "Use the OpenSnooze nightly CSV columns, one row per date. Check for duplicate nights, inconsistent leak types or invalid numbers.")
            case .cloud: String(localized: "This MySleepDash report contains period totals. Choose a Transcend Bluetooth capture or read the Micro to get individual nights.")
            case .tooLarge: String(localized: "This file exceeds the 128 MB backup limit.")
            }
        }
    }
    static let limit = 128 * 1024 * 1024
    private struct Backup: Codable {
        let kind: String
        let version: Int
        let archive: Archive
    }

    static func backup(_ archive: Archive) throws -> Data {
        let data = try JSONEncoder().encode(Backup(kind:"opensnooze", version:1, archive:archive))
        guard data.count <= limit else { throw Problem.tooLarge }
        return data
    }

    // A two-part report kind may have an optional exporter namespace.
    // Keep the OpenSnooze backup identifier exact.
    static func reportKind(_ identifier: String?) -> String? {
        guard let identifier else { return nil }
        let parts = identifier.split(separator: ".", maxSplits: 2, omittingEmptySubsequences: false)
        guard parts.count == 3, !parts[0].isEmpty else { return identifier }
        return parts.dropFirst().joined(separator: ".")
    }

    static func read(contentsOf url: URL) throws -> Archive {
        guard url.isFileURL, try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw Problem.invalid
        }
        let stream = try FileHandle(forReadingFrom: url)
        defer { try? stream.close() }
        return try read(stream.read(upToCount: limit + 1) ?? Data())
    }

    static func read(_ data: Data, zone: TimeZone = .current) throws -> Archive {
        guard data.count <= limit else { throw Problem.tooLarge }
        if data.starts(with: [0x50, 0x4b, 0x03, 0x04]) {
            if data.range(of: Data("statistic.psstat".utf8)) != nil {
                let end = Day(local: .now, zone: zone)
                let files = try MyAirAccount.tables(data, prisma:end)
                if files.keys.contains(where: { $0.lowercased().hasSuffix(".psstat") }) {
                    return try PrismaCard.decode(files,zone:zone,through:end)
                }
            }
            return try MyAirAccount.read(data, zone: zone)
        }
        if data.starts(with: "%PDF-".utf8) { return try MyAirPDF.read(data, zone: zone) }
        if data.starts(with: "date,".utf8) || data.starts(with: [0xef,0xbb,0xbf] + Array("date,".utf8)) {
            return try readCSV(data, zone:zone)
        }
        struct Header: Decodable {
            let kind: String?
            let airMini: Bool
            enum Keys: String, CodingKey { case kind, usage = "UsageEvents-TherapyStatusEvent" }
            init(from decoder: Decoder) throws {
                let keys = try decoder.container(keyedBy: Keys.self)
                kind = try keys.decodeIfPresent(String.self, forKey: .kind)
                airMini = keys.contains(.usage)
            }
        }
        let header = try? JSONDecoder().decode(Header.self, from: data)
        if header?.kind == nil, header?.airMini == true { return try AirMiniLog.read(data, zone: zone) }
        if header?.kind == nil, let raw = try? Prisma.json(data),
           raw["statistics"] != nil || (raw["days"] != nil && raw["dev"] != nil) {
            return try Prisma.decode(data, zone: zone)
        }
        switch reportKind(header?.kind) {
        case "myair.cloud": return try MyAirImport.read(data)
        case "transcend.cloud": throw Problem.cloud
        case "transcend.capture":
            guard data.count <= MyAirImport.byteLimit,
                  let root = try? JSONSerialization.jsonObject(with:data) as? [String:Any] else { throw Problem.invalid }
            return try TranscendLog.archive(from:root, zone:zone)
        case "opensnooze":
            guard let file = try? JSONDecoder().decode(Backup.self, from:data), file.version == 1 else { throw Problem.invalid }
            return try validated(file.archive)
        default: throw Problem.invalid
        }
    }

    static func validated(_ archive: Archive) throws -> Archive {
        func valid(_ instant: Date) -> Bool { (-2_208_988_800...7_321_190_400).contains(instant.timeIntervalSince1970) }
        func validDay(_ day: Day) -> Bool { valid(day.value) && Day(day.iso) == day }
        guard !archive.nights.isEmpty, archive.nights.count <= 100_000, valid(archive.created),
              TimeZone(identifier:archive.zone) != nil, archive.source.count <= 100,
              archive.awards.compactMap(\.date).allSatisfy(validDay), archive.supplies.compactMap(\.due).allSatisfy(validDay)
        else { throw Problem.invalid }
        if let periods = archive.periods {
            guard periods.map(\.days) == [30, 90, 365], let end = periods.first?.end, validDay(end),
                  periods.allSatisfy({ $0.end == end && (0...1440).contains($0.minutes) &&
                      (0...100).contains($0.ahi) && (0...1000).contains($0.leak) &&
                      (0...$0.days).contains($0.fourHours) && (0...$0.fourHours).contains($0.sixHours) })
            else { throw Problem.invalid }
        }
        var archive = archive
        archive.source = MyAirImport.reportLabel(archive.source)
        if let id = archive.prismaID {
            guard archive.source == Prisma.source, id.wholeMatch(of: /[0-9a-f]{64}/) != nil else { throw Problem.invalid }
        }
        var last: Day?
        for index in archive.nights.indices {
            let n = archive.nights[index]
            if let origin = n.origin {
                let label = MyAirImport.reportLabel(origin)
                if label != origin { archive.nights[index].origin = label }
            }
            guard n.dashboardEdit.map(valid) ?? true, validDay(n.day), n.originZone.map({ TimeZone(identifier: $0) != nil }) ?? true, last.map({ $0 < n.day }) ?? true, (0...1500).contains(n.minutes),
                  (0...100).contains(n.score ?? 0), (0...100_000).contains(n.pairs ?? 0),
                  (0...70).contains(n.usagePoints ?? 0), (0...20).contains(n.sealPoints ?? 0),
                  (0...5).contains(n.eventPoints ?? 0), (0...5).contains(n.maskPoints ?? 0),
                  [n.ahi,n.apnea,n.hypopnea,n.leak].compactMap({ $0 }).allSatisfy({ (0..<1_000_000).contains($0) }),
                  (n.metrics ?? []).allSatisfy({ abs($0.value) < 10_000_000 })
            else { throw Problem.invalid }
            if n.prisma != nil || archive.source == Prisma.source {
                guard let row = n.prisma, row.card || row.radio, (0...1500).contains(row.cardMinutes ?? 0),
                      !row.recordedOnly || (row.card && !n.intervals.isEmpty),
                      row.card || (n.timeline == nil && n.metrics == nil && n.traces == nil && n.airflow == nil),
                      (n.metrics ?? []).allSatisfy({ reading in
                          reading.value >= 0 && Prisma.columns.contains { $0.1 == reading.name && $0.2 == reading.unit }
                      }),
                      archive.source == Prisma.source || archive.source == "All machines",
                      [row.firmware,row.cardVersion,row.radioVersion].compactMap({ $0 }).allSatisfy({ Prisma.version($0) != nil }),
                      n.score == nil, n.ahi == nil, n.leak == nil, n.apnea == nil, n.hypopnea == nil, n.pairs == nil else { throw Problem.invalid }
            }
            if n.travelPAP != nil || archive.source == TravelPAP.source {
                guard let row = n.travelPAP, row.valid(for: n),
                      archive.source == TravelPAP.source || archive.source == "All machines"
                else { throw Problem.invalid }
            }
            last = n.day
            if let flow = n.airflow {
                let intervals = n.recordedIntervals
                guard !flow.isEmpty, flow.count <= 1440, flow.allSatisfy(\.valid),
                      flow.allSatisfy({ recording in intervals.contains { interval in
                          interval.start <= recording.start && recording.end <= interval.end
                      }}),
                      zip(flow, flow.dropFirst()).allSatisfy({ $0.end <= $1.start })
                else { throw Problem.invalid }
            }
            let events = n.timeline ?? []
            guard events.allSatisfy({ valid($0.time) }), zip(events, events.dropFirst()).allSatisfy({ $0.time <= $1.time })
            else { throw Problem.invalid }
            var names = Set<String>()
            for series in n.traces ?? [] {
                guard names.insert(series.name).inserted, !series.points.isEmpty,
                      series.points.allSatisfy({ valid($0.time) && abs($0.value) < 10_000_000 }),
                      zip(series.points,series.points.dropFirst()).allSatisfy({ $0.time <= $1.time })
                else { throw Problem.invalid }
            }
        }
        return archive.source == TranscendLog.source ? TranscendLog.scoring(archive) : AirSenseSummary.scoring(archive)
    }

    private static let columns = "date,usage_minutes,score,ahi,apnea_index,hypopnea_index,leak_p95_lpm,total_leak_p95_lpm,mask_pairs,provisional,sample"
    private static let extended = columns + ",score_source,reading_scope"
    private static let travelColumns = [
        ("pressure_mean_cmh2o", "Mean pressure", "cmH₂O"), ("pressure_p95_cmh2o", "Pressure P95", "cmH₂O"),
        ("central_apnea_index", "Central apnea index", "/h"), ("leak_mean_lpm", "Average leak", "L/min"),
        ("travelpap_leak_p95_lpm", "Leak P95", "L/min"), ("high_leak_minutes", "High leak time", "min"),
        ("high_leak_percent", "High leak percentage", "%"), ("machine_run_minutes", "Machine run time", "min"),
        ("oximetry_minutes", "Oximetry time", "min"), ("mean_pulse_bpm", "Mean pulse", "bpm"),
        ("mean_oxygen_percent", "Mean oxygen", "%")
    ]
    private static let prismaHeader = extended + "," + Prisma.columns.map { $0.0 }.joined(separator: ",")
    private static let travelHeader = extended + "," + travelColumns.map { $0.0 }.joined(separator: ",")

    static func csv(_ archive: Archive) -> Data {
        func text<T>(_ v: T?) -> String { v.map { String(describing:$0) } ?? "" }
        let travel = archive.source == TravelPAP.source
        let prisma = archive.source == Prisma.source
        var lines = [prisma ? prismaHeader : travel ? travelHeader : extended]
        for n in archive.nights {
            let total = n.totalLeak == true
            var cells = [n.day.iso, String(n.minutes), text(n.score), text(n.ahi), text(n.apnea), text(n.hypopnea),
                         total ? "" : text(n.leak), total ? text(n.leak) : "", text(n.pairs),
                         n.provisional == true ? "1" : "0", archive.isSample ? "1" : "0",
                         n.score == nil ? "" : n.scoreSource.rawValue, n.readingScope?.rawValue ?? ""]
            if travel || prisma {
                cells += (prisma ? Prisma.columns : travelColumns).map { _, name, unit in
                    text(Trend.reading(name, unit).value(n))
                }
            }
            lines.append(cells.joined(separator:","))
        }
        return Data((lines.joined(separator:"\r\n") + "\r\n").utf8)
    }

    private static func readCSV(_ data: Data, zone: TimeZone) throws -> Archive {
        guard let text = String(data:data, encoding:.utf8) else { throw Problem.invalidCSV }
        let lines = text.drop(while: { $0 == "\u{feff}" }).split(whereSeparator:\.isNewline)
        let travel = lines.first == Substring(travelHeader)
        let prisma = lines.first == Substring(prismaHeader)
        let v2 = prisma || travel || lines.first == Substring(extended)
        guard v2 || lines.first == Substring(columns), lines.count > 1 else { throw Problem.invalidCSV }
        var sample: Bool?
        var nights: [Night] = []
        for line in lines.dropFirst() {
            let f = line.split(separator:",",omittingEmptySubsequences:false)
            guard f.count == (prisma ? 13 + Prisma.columns.count : travel ? 13 + travelColumns.count : v2 ? 13 : 11), let day = Day(String(f[0])), day.iso == f[0], let minutes = Int(f[1]),
                  f[6].isEmpty || f[7].isEmpty, ["0","1"].contains(f[9]), ["0","1"].contains(f[10]),
                  sample == nil || sample == (f[10] == "1") else { throw Problem.invalidCSV }
            sample = f[10] == "1"
            func parse<T: LosslessStringConvertible>(_ i: Int) throws -> T? {
                if f[i].isEmpty { return nil }
                guard let value = T(String(f[i])) else { throw Problem.invalidCSV }
                return value
            }
            let source = v2 ? ScoreSource(rawValue: String(f[11])) : nil
            let scope = v2 ? Night.ReadingScope(rawValue: String(f[12])) : nil
            guard !v2 || ((f[11].isEmpty || source != nil) && (f[12].isEmpty || scope != nil)) else { throw Problem.invalidCSV }
            let name: String = switch source {
            case .estimated: "Estimated score"
            case .micro: TranscendLog.scoreLabel
            case .myAir: "myAir score"
            case .mini: "AirMini score"
            case .lightTrip: "LightTrip score"
            case .dashboard: "CpapDash index"
            default: "Imported score"
            }
            var night = try Night(day:day, minutes:minutes, score:parse(2), ahi:parse(3), apnea:parse(4), hypopnea:parse(5),
                                  leak:parse(f[7].isEmpty ? 6 : 7), pairs:parse(8), scoreName:name,
                                  provisional:f[9] == "1", totalLeak:!f[7].isEmpty, importedScope:scope)
            if travel || prisma {
                var readings = [Reading]()
                for (index, column) in (prisma ? Prisma.columns : travelColumns).enumerated() {
                    if let value: Double = try parse(13 + index) {
                        guard value >= 0 else { throw Problem.invalidCSV }
                        readings.append(Reading(name: column.1, value: value, unit: column.2))
                    }
                }
                if !readings.isEmpty { night.metrics = readings }
            }
            nights.append(night)
        }
        let archive = Archive(source:"OpenSnooze CSV", created:.now, zone:zone.identifier,
                              nights:nights.sorted { $0.day < $1.day }, isSample:sample == true)
        do { return try validated(archive) } catch { throw Problem.invalidCSV }
    }
}

struct SessionChanges {
    private var previous: Bool?
    mutating func observe(_ active: Bool?) -> Bool? {
        defer { previous = active }
        guard let active, let previous, active != previous else { return nil }
        return active
    }
}
