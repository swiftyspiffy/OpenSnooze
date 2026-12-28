import Foundation

/// QR+ is shared by several machines. Keep each chosen model's history
/// separate even when the dates, readings and time zone match.
enum LunaModel: String, CaseIterable, Sendable {
    case g3x = "Luna G3X"
    case bpap = "Luna G3 BPAP"

    var source: String { rawValue + " · QR+" }
    var modelType: String { self == .g3x ? "luna_g3x" : "luna_g3_bpap" }
}

extension Archive {
    var lunaModel: LunaModel? { LunaModel.allCases.first { $0.source == source } }
}

/// One local iCode QR+ scan. Only daily readings cross the archive boundary.
/// Header identifiers are used in memory to keep multipart scans together.
struct LunaQR {
    enum Problem: Error, Equatable { case invalid, unsupported, mixed, empty }

    private var identity: Data?
    private var nights = [Day: Night]()
    private(set) var count = 0
    private(set) var expected = 0
    var complete: Bool { expected > 0 && count == expected }

    /// Pages need not arrive in order. Repeated camera frames and overlapping
    /// date ranges never count as additional pages.
    @discardableResult
    mutating func add(_ text: String) throws -> Bool {
        let bytes = try Self.payload(text)
        let version = Int(bytes[0]), total = Int(bytes[1])
        guard [1, 2, 4, 16].contains(version) else { throw Problem.unsupported }
        guard (1...16).contains(total) else { throw Problem.invalid }
        _ = try Self.day(bytes.word(38))
        var key = Data(bytes[4..<36])
        guard total == 1 || key.contains(where: { $0 != 0 }) else { throw Problem.invalid }
        key.append(contentsOf: bytes[38..<40])
        key.append(bytes[0])
        guard identity == nil || (identity == key && expected == total) else { throw Problem.mixed }
        let page = try Self.parse(bytes, version: version)
        guard !page.isEmpty else { throw Problem.empty }
        if page.allSatisfy({ nights[$0.key] == $0.value }) { return false }
        guard !complete, page.keys.allSatisfy({ nights[$0] == nil }) else { throw Problem.mixed }

        identity = key
        expected = total
        count += 1
        nights.merge(page) { existing, _ in existing }
        if complete { identity = nil }
        return true
    }

    func archive(model: LunaModel = .g3x, zone: TimeZone = .current, now: Date = .now) throws -> Archive {
        guard complete else { throw Problem.invalid }
        let today = Day(local: now, zone: zone)
        var sorted = nights.values.sorted { $0.day < $1.day }
        for index in sorted.indices where sorted[index].day >= today { sorted[index].provisional = true }
        guard sorted.contains(where: { $0.minutes > 0 }) else { throw Problem.empty }
        return try Transfer.validated(Archive(source: model.source, created: now, zone: zone.identifier,
                                               nights: sorted, device: "React Health " + model.rawValue))
    }

    private static func payload(_ raw: String) throws -> [UInt8] {
        guard raw.utf8.count <= 4096 else { throw Problem.invalid }
        var string = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // A QR+ link is a data envelope. Never visit the link or pass it to a web view.
        if string.hasPrefix("https://") {
            guard let url = URLComponents(string: string), url.host?.isEmpty == false,
                  let message = url.queryItems?.first(where: { $0.name == "msg" })?.value,
                  message.hasPrefix("rh") else { throw Problem.invalid }
            string = String(message.dropFirst(2))
        }
        string = string.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while !string.utf8.count.isMultiple(of: 4) { string += "=" }
        guard let data = Data(base64Encoded: string), data.count >= 50 else { throw Problem.invalid }
        return Array(data)
    }

    private static func day(_ packed: Int) throws -> Day {
        guard packed >> 9 <= 127,
              let day = Day(String(format: "%04d-%02d-%02d", 2000 + (packed >> 9), packed >> 5 & 15, packed & 31))
        else { throw Problem.invalid }
        return day
    }

    private static func parse(_ bytes: [UInt8], version: Int) throws -> [Day: Night] {
        // V4 uses the decoded length. Legacy formats give the full length at
        // offset 36. The reader stops before the two trailing bytes.
        let size = version == 4 ? bytes.count : bytes.word(36)
        guard size == bytes.count else { throw Problem.invalid }
        let end = size - 2
        var offset = 40
        var result = [Day: Night]()
        while offset < end {
            guard end - offset >= 8 else { throw Problem.invalid }
            let type = Int(bytes[offset + 1]), stride = Int(bytes[offset + 2]), rows = Int(bytes[offset + 3])
            let stamp = bytes.word(offset + 4) | bytes.word(offset + 6) << 16
            offset += 8
            switch (version, type, stride) {
            case (4, 28, 24), (4, 29, 30), (1, 12, 8), (2, 12, 8), (16, 12, 12): break
            case (4, 18, 54), (16, 2, 64):
                // Skip therapy/system configuration in full, without interpreting it.
                let length = stride * (version == 16 ? 1 : rows)
                guard length <= end - offset else { throw Problem.invalid }
                offset += length
                continue
            default: throw Problem.unsupported
            }
            guard rows <= (end - offset) / stride else { throw Problem.invalid }
            let base = version == 4 ? nil : try day(stamp)
            for _ in 0..<rows {
                let record = Array(bytes[offset..<(offset + stride)])
                let date = try base?.advanced(record.word(0) >> 11) ?? day(record.word(0))
                let minutes = record.word(version == 4 ? 2 : 0) & 0x7ff
                guard minutes <= 1500 else { throw Problem.invalid }
                let night = summary(record, date: date, minutes: minutes)
                offset += stride
                if let previous = result[date] {
                    if previous.minutes > minutes { continue }
                    guard previous.minutes < minutes || previous == night else { throw Problem.mixed }
                }
                result[date] = night
            }
        }
        return result
    }

    private static func summary(_ row: [UInt8], date: Day, minutes: Int) -> Night {
        var night = Night(day: date, minutes: minutes)
        guard minutes > 0 else { return night }
        let extended = row.count == 30
        let v4 = row.count >= 24
        let shift = extended ? 2 : 0
        let events = v4 ? 7 + shift : 4
        night.ahi = Double(row[events]) / 5
        night.apnea = Double(row[events + 1]) / 5
        var readings = [Reading]()
        func add(_ name: String, _ value: Double, _ unit: String) {
            readings.append(Reading(name: name, value: value, unit: unit))
        }
        add("Central apnea index", Double(row[events + 2]) / 5, "/h")
        // V4 type 29 separates exhalation and inhalation. The record
        // layout, not the model selected on the welcome screen, decides.
        func pressure(_ name: String, at index: Int) {
            let raw = row[index]
            if raw > 0 && raw != 0xff { add(name, Double(raw) / 2, "cmH₂O") }
        }
        if extended {
            pressure("Mean IPAP", at: 6)
            pressure("IPAP P95", at: 7)
            pressure("Mean EPAP", at: 4)
            pressure("EPAP P95", at: 5)
        } else {
            pressure("Mean pressure", at: v4 ? 4 : 3)
            pressure("Pressure P95", at: v4 ? 5 : 2)
        }
        if v4 {
            night.hypopnea = Double(row[events + 3]) / 5
            add("Central hypopnea index", Double(row[events + 4]) / 5, "/h")
            add("Periodic breathing", Double(row.word(16 + shift)), "min")
            let oxygen = row[18 + shift], pulse = row[19 + shift]
            if (1...100).contains(oxygen) { add("Mean oxygen", Double(oxygen), "%") }
            if (1...254).contains(pulse) { add("Mean pulse", Double(pulse), "bpm") }
        }
        // The main leak property is P95. QR+ supplies a mean or a duration.
        if row.count == 8 {
            add("High leak time", Double(row[7]) * 2, "min")
        } else {
            let leak = row.word(v4 ? 20 + shift : 8)
            if leak != 0xffff { add("Average leak", Double(leak) / 10, "L/min") }
        }
        if extended {
            if row.word(24) > 0 { add("Tidal volume average", Double(row.word(24)), "mL") }
            if row[26] > 0 { add("Respiratory rate average", Double(row[26]), "breaths/min") }
            if row.word(28) > 0 { add("Minute ventilation average", Double(row.word(28)) / 10, "L/min") }
        }
        night.metrics = readings
        return night
    }
}

private extension Array where Element == UInt8 {
    func word(_ index: Int) -> Int { Int(self[index]) | Int(self[index + 1]) << 8 }
}

/// Reuse the missing-report route (including the user's optional radius).
/// Do not schedule a scan merely because a Luna appears in old history.
struct LunaReminder: Equatable, Sendable {
    static let key = "luna.weeklyScan"
    static let interval: TimeInterval = 7 * 86400
    let machine: UUID
    let model: LunaModel
    let latest: Day

    init?(_ profile: MachineProfile?) {
        guard let profile, let model = profile.archive.lunaModel, !profile.archive.isSample,
              let latest = profile.archive.nights.last(where: { $0.minutes > 0 }) else { return nil }
        machine = profile.id
        self.model = model
        self.latest = latest.day
    }

    func due(on today: Day) -> Bool { today >= latest.advanced(7) }
}

extension Trend {
    static let lunaRespiratoryRate = Trend.reading("Respiratory rate average", "breaths/min")
    static let lunaPressure = Trend.reading("Pressure P95", "cmH₂O")
    static let lunaMeanLeak = Trend.reading("Average leak", "L/min")
    static let lunaHighLeak = Trend.reading("High leak time", "min")
}

extension Night {
    var lunaLeak: Trend? {
        [Trend.lunaMeanLeak, .lunaHighLeak].first { $0.value(self) != nil }
    }
}
