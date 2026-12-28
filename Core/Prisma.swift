import Foundation
import CryptoKit
import CoreFoundation

/// WM090TD (P28). All timestamps in the statistics file are floating wall seconds.
enum Prisma {
    static let source = "Löwenstein prisma"
    static let modelType = "prisma"
    typealias Object = [String: Any]
    enum Problem: LocalizedError {
        case invalid, device, empty, pairing, rejected, transport
        var errorDescription: String? {
            switch self {
            case .invalid: String(localized: "Couldn’t verify the prisma recording. Try statistic.psstat on its own.")
            case .device: String(localized: "Choose one prisma SMART or SOFT machine.")
            case .empty: String(localized: "No therapy records found.")
            case .pairing: String(localized: "Pair again using the code on your prisma.")
            case .rejected: String(localized: "Wait for standby and try again.")
            case .transport: String(localized: "Move closer and try again.")
            }
        }
    }

    struct Device: Sendable, Equatable {
        let type: Int
        var variant: Int?
        var firmware: String?
        var id: String?
        var wireless: Bool { variant == 2 || variant == 3 }
        var name: String {
            let base = [146,274].contains(type) ? "prisma SMART" : "prisma SOFT"
            return base + (variant == 2 ? " plus" : variant == 3 ? " max" : "")
        }

        init(_ fields: Object) throws {
            guard let t = integer(fields["devid"]), [145,146,273,274].contains(t) else { throw Problem.device }
            type = t
            variant = integer(fields["extwdev"])
            guard fields["extwdev"] == nil || (0...3).contains(variant ?? -1) else { throw Problem.device }
            firmware = version(fields["fwversion"])
            if let serial = integer(fields["sn"]), serial > 0 && serial < 4294967295 {
                id = Self.identifier(serial)
            }
        }
        static func identifier(_ serial: Int) -> String {
            SHA256.hash(data: Data("OpenSnooze/prisma/\(serial)".utf8)).map { String(format: "%02x", $0) }.joined()
        }

        mutating func combine(_ other: Device) throws {
            guard type == other.type, variant == nil || other.variant == nil || variant == other.variant,
                  id == nil || other.id == nil || id == other.id else { throw Problem.device }
            variant = variant ?? other.variant
            firmware = firmware ?? other.firmware
            id = id ?? other.id
        }
    }

    static func integer(_ value: Any?) -> Int? {
        if let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
            return Int(exactly: number)
        }
        guard let s = value as? String, s.count <= 20 else { return nil }
        return s.lowercased().hasPrefix("0x") ? Int(s.dropFirst(2), radix: 16) : Int(s)
    }

    static func version(_ value: Any?) -> String? {
        guard let s = value as? String, s.count <= 40, s.wholeMatch(of: /[0-9]+(\.[0-9]+)*/) != nil else { return nil }
        return s
    }

    static func object(_ value: Any?) -> Object? {
        if let result = value as? Object { return result }
        guard let text = value as? String else { return nil }
        return try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? Object
    }

    static func json(_ data: Data) throws -> Object {
        guard data.count <= AirSenseCard.fileLimit else { throw Problem.invalid }
        guard let last = data.lastIndex(where: { ![0,32,13,10].contains($0) }) else { throw Problem.invalid }
        let data = data[...last]
        guard let result = try? JSONSerialization.jsonObject(with: data) as? Object else { throw Problem.invalid }
        return result
    }

    static func decode(_ data: Data, config: Data? = nil, paired: Device? = nil,
                       zone: TimeZone = .current, now: Date = .now) throws -> Archive {
        let envelope = try json(data)
        let radio = envelope["statistics"] != nil
        guard let stats = radio ? object(envelope["statistics"]) : envelope,
              paired == nil || radio else { throw Problem.invalid }
        let configuration = try config.map(json) ?? object(envelope["configuration"])
        var device = paired
        for raw in [stats["dev"], configuration?["dev"]] {
            guard let raw else { continue }
            guard let fields = object(raw) else { throw Problem.device }
            let next = try Device(fields)
            if device == nil { device = next } else { try device?.combine(next) }
        }
        guard let device, paired == nil || device.wireless else { throw Problem.device }
        guard let entries = stats["days"] as? [Any], entries.count <= 100_000 else { throw Problem.invalid }
        let schema = version(stats["version"])
        var days = [Day: Night]()
        var incomplete = false
        for raw in entries {
            guard let item = object(raw), let row = object(item["day"] ?? item),
                  let stamp = integer(row["5"]), (946684800...4102444799).contains(stamp),
                  let minutes = integer(row["6"]),
                  (0...1500).contains(minutes) else {
                incomplete = true
                continue
            }
            let day = Day(local: Date(timeIntervalSince1970: Double(stamp - 43200)), zone: .gmt)
            let info = Night.PrismaDay(firmware: device.firmware, cardVersion: radio ? nil : schema,
                                       radioVersion: radio ? schema : nil, card: !radio, radio: radio,
                                       cardMinutes: radio ? nil : minutes)
            var night = Night(day: day, minutes: minutes, prisma: info)
            // Only wall time and minutes have matching card and radio evidence.
            if !radio && minutes >= 3 {
                let fields = readings(row, minutes: minutes, firmware: device.firmware)
                if !fields.isEmpty { night.metrics = fields }
            }
            days[day] = days[day].map { merge($0, night) } ?? night
        }
        guard !days.isEmpty else { throw Problem.empty }
        return try Transfer.validated(Archive(source: source, created: now, zone: zone.identifier,
            nights: days.values.sorted { $0.day < $1.day }, device: device.name, incomplete: incomplete, prismaID: device.id))
    }

    static let columns = [
        ("obstructive_ahi", "Obstructive AHI", "/h"), ("central_ahi", "Central AHI", "/h"),
        ("high_pressure_rate", "High-pressure events", "/h"), ("pressure_p05_hpa", "Pressure P05", "hPa"),
        ("pressure_p50_hpa", "Pressure P50", "hPa"), ("pressure_p90_hpa", "Pressure P90", "hPa"),
        ("high_leak_percent", "High leak percentage", "%"), ("recover_minutes", "prisma RECOVER", "min"),
        ("rera_count", "RERA", ""), ("fixed_hpa", "Fixed pressure", "hPa"),
        ("configured_min_hpa", "Minimum setting", "hPa"), ("configured_max_hpa", "Maximum setting", "hPa"),
        ("recorded_ahi", "Recorded event index", "/h")
    ]

    private static func readings(_ row: Object, minutes: Int, firmware: String?) -> [Reading] {
        var result = [Reading]()
        func add(_ index: Int, _ value: Double) {
            let column = columns[index]
            result.append(Reading(name: column.1, value: value, unit: column.2))
        }
        func count(_ key: String) -> Int? {
            guard let n = integer(row[key]), (0...100_000).contains(n) else { return nil }
            return n
        }
        func rate(_ key: String, _ index: Int) {
            if let n = count(key) { add(index, (60 * Double(n) / Double(minutes)).rounded()) }
        }
        rate("16", 0)
        if let firmware {
            let parts = firmware.split(separator: ".").compactMap { Int($0) }
            let version = (parts.first ?? 0, parts.dropFirst().first ?? 0)
            rate(version < (3,0) ? "17" : "38", 1)
            if version >= (3,5) { rate("41", 2) }
        }
        func bins(_ key: String, _ size: Int) -> [Int]? {
            guard let items = row[key] as? [Any], items.count == size else { return nil }
            let values = items.compactMap(integer)
            return values.count == size && values.allSatisfy { (0...100_000).contains($0) } ? values : nil
        }
        if let pressure = bins("21", 33) {
            let total = pressure.reduce(0,+)
            for (index, percent) in [5,50,90].enumerated() {
                var sum = 0
                for (bin, value) in pressure.enumerated() {
                    sum += value
                    if sum * 100 > percent * total {
                        add(3 + index, 4 + Double(bin)/2)
                        break
                    }
                }
            }
        }
        if let leak = bins("10", 20), leak.contains(where: { $0 > 0 }) {
            let high = (Double(leak[14...19].reduce(0,+)) / 30).rounded()
            if high <= Double(minutes) { add(6, (100 * high / Double(minutes)).rounded()) }
        }
        if let deep = count("42"), deep <= minutes { add(7, Double(deep)) }
        if let rera = count("18") { add(8, Double(rera)) }
        if let cfg = object(object(row["cfg"])?["cfg"]), let mode = integer(cfg["6"]) {
            func setting(_ key: String, _ index: Int) {
                if let pa = integer(cfg[key]), (100...4000).contains(pa) { add(index, Double(pa) / 100) }
            }
            if mode == 1 { setting("9", 9) }
            if mode == 2 { setting("9", 10); setting("10", 11) }
        }
        return result
    }

    /// Summaries, recorded sessions and wireless updates can arrive in any order.
    static func merge(_ old: Night, _ new: Night) -> Night {
        guard let a = old.prisma, let b = new.prisma else { return new }
        let preferNew = a.recordedOnly != b.recordedOnly ? a.recordedOnly : new.minutes >= old.minutes
        var result = preferNew ? new : old
        let other = preferNew ? old : new
        var info = result.prisma!
        info.card = a.card || b.card
        info.radio = a.radio || b.radio
        info.cardVersion = b.cardVersion ?? a.cardVersion
        info.cardMinutes = result.prisma?.cardMinutes ?? other.prisma?.cardMinutes
        info.radioVersion = b.radioVersion ?? a.radioVersion
        info.firmware = b.firmware ?? a.firmware
        result.prisma = info
        let index = columns.last!.1
        var metrics = (result.metrics ?? []).filter { $0.name != index }
        if result.minutes == other.minutes || metrics.isEmpty {
            for reading in other.metrics ?? [] where reading.name != index && !metrics.contains(where: { $0.name == reading.name }) {
                metrics.append(reading)
            }
        }
        let detail = PrismaCard.mergeRecordings(old, new)
        if info.recordedOnly {
            let seconds = detail.intervals.reduce(0) { $0 + $1.duration }
            result = Night(day:old.day, minutes:Int((seconds/60).rounded()), prisma:info)
        }
        result.timeline = detail.timeline
        result.airflow = detail.airflow
        result.traces = detail.traces
        if let reading = detail.metrics?.first(where: { $0.name == index }) { metrics.append(reading) }
        result.metrics = metrics.isEmpty ? nil : metrics
        return result
    }
}
