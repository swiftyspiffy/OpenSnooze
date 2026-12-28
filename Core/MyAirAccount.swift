import Foundation
import zlib

/// The account data request contains unrelated personal information. Read only
/// the three therapy tables in memory, and keep only the fields shown in the app.
enum MyAirAccount {
    static let source = "myAir account export"

    enum Problem: LocalizedError {
        case format, damaged, duplicate, table
        var errorDescription: String? {
            switch self {
            case .format: String(localized: "Choose the original account ZIP from myAir. It must include SLEEP_RECORD.csv and open without a password.")
            case .damaged: String(localized: "We couldn’t verify this ZIP. Download a fresh copy from myAir and try again.")
            case .duplicate: String(localized: "This export has different readings for the same date. We couldn’t safely combine them. Nothing was saved.")
            case .table: String(localized: "We couldn’t read the daily records in this myAir export. Nothing was saved.")
            }
        }
    }

    static func read(_ data: Data, zone: TimeZone) throws -> Archive {
        let files = try tables(data)
        guard let sleep = files["SLEEP_RECORD.csv"] else { throw Problem.format }
        var nights = [Day: Night]()
        try rows(sleep, requiring: ["SESSION_DATE", "USAGE_HOURS", "AHI", "SLEEP_SCORE"]) { row in
            guard let date = row["SESSION_DATE"], let day = Day(date), day.iso == date,
                  let hours = try row.number("USAGE_HOURS"), hours <= 25 else { throw Problem.table }
            // Some zero-use rows still have points for leak. They are not sessions.
            let minutes = Int((hours * 60).rounded())
            guard minutes > 0 else { return }
            var readings = [Reading]()
            for (key, label) in [("LEAK_50_PERCENTILE", "Leak median"), ("LEAK_70_PERCENTILE", "Leak P70"),
                                 ("LEAK_95_PERCENTILE", "Leak P95")] {
                if let value = try row.number(key) { readings.append(Reading(name: label, value: value, unit: "L/min")) }
            }
            let night = try Night(day: day, minutes: minutes, score: row.integer("SLEEP_SCORE"),
                                  usagePoints: row.integer("USAGE_SCORE"), sealPoints: row.integer("LEAK_SCORE"),
                                  eventPoints: row.integer("AHI_SCORE"), maskPoints: row.integer("MASK_SCORE"),
                                  ahi: row.number("AHI"), leak: row.number("LEAK_95_PERCENTILE"),
                                  pairs: row.integer("MASK_SESSION_COUNT"), metrics: readings.isEmpty ? nil : readings)
            if let existing = nights[day], existing != night { throw Problem.duplicate }
            nights[day] = night
        }
        guard let end = nights.keys.max() else { throw MyAirImport.Problem.empty }
        var report = Archive(source: source, created: end.value, zone: zone.identifier, nights: nights.values.sorted { $0.day < $1.day })
        if let awards = files["ACHIEVEMENT.csv"] {
            try rows(awards, requiring: ["NAME", "EARNED_DATE"]) { row in
                guard let name = row["NAME"], let date = row["EARNED_DATE"], let day = Day(date), date == day.iso else { return }
                let title = name.lowercased().replacingOccurrences(of: "achievement_", with: "")
                    .replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "-", with: " ")
                    .replacingOccurrences(of: " day therapy goal", with: " nights")
                report.awards.append(Award(milestone: .recognize(title), date: day))
            }
            report.awards.sort { ($0.date?.iso ?? "") > ($1.date?.iso ?? "") }
        }
        if let streak = files["STREAK.csv"] {
            try rows(streak, requiring: ["STREAK_SESSIONS", "MAX_STREAK_SESSIONS"]) { row in
                if let best = try row.integer("MAX_STREAK_SESSIONS") { report.best = max(report.best ?? 0, best) }
                if row["LAST_SESSION_DATE"] == end.iso { report.streak = try row.integer("STREAK_SESSIONS") }
            }
        }
        return try Transfer.validated(report)
    }

    private typealias Row = [String: String]

    // The export uses a CRLF header followed by LF records. Quoted fields may
    // contain commas, newlines and doubled quotes, including in unused columns.
    private static func rows(_ data: Data, requiring required: Set<String>, visit: (Row) throws -> Void) throws {
        var header = [String](), fields = [String](), field = [UInt8]()
        var quoted = false, closed = false, count = 0
        func finishField() throws {
            guard fields.count < 256, let value = String(bytes: field, encoding: .utf8) else { throw Problem.table }
            fields.append(value)
            field.removeAll(keepingCapacity: true)
            closed = false
        }
        func finishRow() throws {
            if fields.isEmpty && field.isEmpty { return }
            try finishField()
            defer { fields.removeAll(keepingCapacity: true) }
            if header.isEmpty {
                guard Set(fields).count == fields.count, required.isSubset(of: fields) else { throw Problem.table }
                header = fields
                return
            }
            count += 1
            guard count <= 100_000, fields.count == header.count else { throw Problem.table }
            let row = Dictionary(uniqueKeysWithValues: zip(header, fields))
            if ["Y", "1", "TRUE"].contains(row["RECORD_DELETE_IND"]?.uppercased()) { return }
            try visit(row)
        }
        for byte in data.dropFirst(data.starts(with: [0xef, 0xbb, 0xbf]) ? 3 : 0) {
            guard field.count <= 65_536 else { throw Problem.table }
            if byte == 34 {
                if quoted { quoted = false; closed = true }
                else {
                    if closed { field.append(34) } else if !field.isEmpty { throw Problem.table }
                    quoted = true
                    closed = false
                }
            } else if quoted { field.append(byte) }
            else if byte == 44 { try finishField() }
            else if byte == 10 || byte == 13 { try finishRow() }
            else if closed { throw Problem.table }
            else { field.append(byte) }
        }
        guard !quoted else { throw Problem.table }
        try finishRow()
        guard !header.isEmpty else { throw Problem.table }
    }

    // Read exact top-level tables or selected DATALOG files from a classic ZIP. Never
    // extract paths or allocate according to the size of an unrelated entry.
    static func tables(_ data: Data, cardDates: ClosedRange<String>? = nil, prisma: Day? = nil) throws -> [String: Data] {
        let card = cardDates != nil || prisma != nil
        let limits = ["SLEEP_RECORD.csv": MyAirImport.byteLimit, "ACHIEVEMENT.csv": 1 << 20, "STREAK.csv": 1 << 20]
        let bytes = data[data.startIndex...]
        func u16(_ i: Int) -> Int {
            let start = bytes.startIndex + i
            return Int(bytes[start]) | (Int(bytes[start + 1]) << 8)
        }
        func u32(_ i: Int) -> Int { u16(i) | (u16(i + 2) << 16) }
        func slice(_ i: Int, _ n: Int) -> Data {
            let start = bytes.startIndex + i
            return bytes[start..<(start + n)]
        }
        guard data.count >= 22,
              let end = stride(from: data.count - 22, through: max(0, data.count - 65_557), by: -1)
                .first(where: { u32($0) == 0x06054b50 && $0 + 22 + u16($0 + 20) == data.count }),
              u32(end + 4) == 0, u16(end + 8) == u16(end + 10), (1...(card ? 30000 : 512)).contains(u16(end + 10))
        else { throw Problem.format }
        let directory = u32(end + 16)
        guard directory + u32(end + 12) == end else { throw Problem.damaged }
        var offset = directory
        var result = [String: Data]()
        var remaining = card ? AirSenseCard.byteLimit : Transfer.limit
        for _ in 0..<u16(end + 10) {
            let entry = offset
            guard entry + 46 <= end, u32(entry) == 0x02014b50 else { throw Problem.damaged }
            let length = u16(entry + 28)
            offset += 46 + length + u16(entry + 30) + u16(entry + 32)
            guard offset <= end else { throw Problem.damaged }
            guard length <= (card ? 1024 : 64),
                  let name = String(data: slice(entry + 46, length), encoding: .utf8) else { continue }
            let limit: Int
            if let prisma {
                guard PrismaCard.accepts(name, through: prisma) else { continue }
                limit = AirSenseCard.fileLimit
            } else if let cardDates {
                guard AirSenseCard.accepts(name), let leaf = name.split(separator: "/").last,
                      cardDates.contains(String(leaf.prefix(8))) else { continue }
                limit = AirSenseCard.fileLimit
            } else if let maximum = limits[name] { limit = maximum }
            else { continue }
            let local = u32(entry + 42), method = u16(entry + 10), flags = u16(entry + 8)
            let size = u32(entry + 24), packed = u32(entry + 20), crc = u32(entry + 16)
            guard size <= remaining else { throw AirSenseCard.Problem.size }
            remaining -= size
            guard result[name] == nil, u16(entry + 34) == 0, flags & ~0x080e == 0,
                  method == 0 || method == 8, size <= limit, packed <= limit + 65_536 else { throw Problem.format }
            guard local + 30 <= directory, u32(local) == 0x04034b50,
                  u16(local + 6) == flags, u16(local + 8) == method, u16(local + 26) == length else { throw Problem.damaged }
            let start = local + 30 + length + u16(local + 28)
            guard start + packed <= directory, slice(local + 30, length) == slice(entry + 46, length),
                  flags & 8 != 0 || (u32(local + 14) == crc && u32(local + 18) == packed && u32(local + 22) == size)
            else { throw Problem.damaged }
            let input = slice(start, packed)
            let plain = method == 0 ? input : try decompress(input, size: size)
            let checksum = plain.withUnsafeBytes { crc32(0, $0.bindMemory(to: Bytef.self).baseAddress, uInt($0.count)) }
            guard plain.count == size, checksum == crc else { throw Problem.damaged }
            result[name] = plain
        }
        guard offset == end else { throw Problem.damaged }
        return result
    }

    private static func decompress(_ input: Data, size: Int) throws -> Data {
        var stream = z_stream()
        guard inflateInit2_(&stream, -MAX_WBITS, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK
        else { throw Problem.damaged }
        defer { inflateEnd(&stream) }
        // One spare byte distinguishes exact output from a truncated stream.
        var output = Data(count: size + 1)
        let status = input.withUnsafeBytes { source in
            output.withUnsafeMutableBytes { dest in
                stream.next_in = UnsafeMutablePointer(mutating: source.bindMemory(to: Bytef.self).baseAddress)
                stream.avail_in = uInt(source.count)
                stream.next_out = dest.bindMemory(to: Bytef.self).baseAddress
                stream.avail_out = uInt(dest.count)
                return inflate(&stream, Z_FINISH)
            }
        }
        guard status == Z_STREAM_END, stream.total_out == size, stream.avail_in == 0 else { throw Problem.damaged }
        output.removeLast()
        return output
    }
}

private extension Dictionary where Key == String, Value == String {
    func number(_ key: String) throws -> Double? {
        guard let value = self[key], !value.isEmpty else { return nil }
        guard let n = Double(value), (0..<1_000_000).contains(n) else { throw MyAirAccount.Problem.table }
        return n
    }

    func integer(_ key: String) throws -> Int? {
        guard let n = try number(key) else { return nil }
        guard let value = Int(exactly: n) else { throw MyAirAccount.Problem.table }
        return value
    }
}
