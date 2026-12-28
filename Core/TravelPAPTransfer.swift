import Foundation

private extension Array where Element == UInt8 {
    func u16(_ i: Int) -> Int { Int(self[i]) | Int(self[i + 1]) << 8 }
    func u32(_ i: Int) -> UInt32 { UInt32(u16(i)) | UInt32(u16(i + 2)) << 16 }
}

/// A single, foreground, standby-only LT2000 read. No arbitrary command encoder.
struct TravelPAPTransfer {
    typealias Problem = TravelPAP.Problem

    /// Local to this installation. Never included in Archive or nearby reports.
    struct Checkpoint: Codable {
        let device: UUID
        let maximum: UInt32

        func saving(to profile: UUID, replacing old: UUID?, in positions: [String: Data],
                    commit: () throws -> Void) throws -> [String: Data] {
            var next = positions
            for key in [profile, old].compactMap({ $0?.uuidString }) {
                if let data = next.removeValue(forKey: key) {
                    guard try JSONDecoder().decode(Self.self, from: data).device == device else { throw Problem.invalid }
                }
            }
            next[profile.uuidString] = try JSONEncoder().encode(self)
            try commit()
            return next
        }
    }

    enum Query: Equatable {
        case identity, state, status, maximum, history(UInt32), heartbeat

        var packet: Data {
            var bytes: [UInt8]
            switch self {
            case .identity: bytes = [1, 0, 0, 0x42]
            case .state: bytes = [1, 0, 0, 0x46]
            case .status: bytes = [1, 0, 0, 0x44]
            case .maximum: bytes = [1, 0, 0, 0x49]
            case .history(let cursor):
                bytes = [8, 4, 0, 0x49]
                for shift in stride(from: 0, to: 32, by: 8) { bytes.append(UInt8(truncatingIfNeeded: cursor >> shift)) }
            case .heartbeat: bytes = [6, 0, 0, 0]
            }
            bytes.insert(contentsOf: [0xa5, 0x5a], at: 0)
            let crc = checksum(bytes)
            return Data(bytes + [UInt8(truncatingIfNeeded: crc), UInt8(crc >> 8)])
        }
    }

    static func checksum(_ bytes: some Sequence<UInt8>) -> UInt16 {
        var crc: UInt16 = 0
        for byte in bytes {
            crc ^= UInt16(byte) << 8
            for _ in 0..<8 { crc = crc & 0x8000 == 0 ? crc << 1 : (crc << 1) ^ 0x1021 }
        }
        return crc
    }

    static func candidate(_ name: String?, manufacturer: Data?) -> String? {
        guard let name else { return nil }
        var label = name
        if name.contains("Hi"), let manufacturer {
            let text = String(decoding: manufacturer, as: UTF8.self)
            if let start = ["BMC", "M1A"].compactMap({ text.range(of: $0)?.lowerBound }).min() {
                label = String(text[start...].prefix { (32...126).contains($0.asciiValue ?? 0) })
            }
        }
        guard ["M1A", "BMC", "LT2000", "TravelPAP"].contains(where: { label.localizedCaseInsensitiveContains($0) })
        else { return nil }
        guard label.utf8.allSatisfy({ (32...126).contains($0) }) else { return nil }
        return String(label.prefix(40))
    }

    struct Live: Equatable {
        enum Ramp: Equatable { case auto, display(UInt8, UInt8) }
        let ramp: Ramp
        let pressure: Double?

        init(_ bytes: [UInt8]) throws {
            guard bytes.count >= 62 else { throw Problem.invalid }
            ramp = bytes[51] & 0x80 != 0 ? .auto : .display(bytes[51], bytes[50])
            let raw = bytes.u16(60) == 0 ? Int(bytes[52]) : bytes.u16(60)
            pressure = raw == 255 || raw == 65535 ? nil : Double(raw) / 10
        }
    }

    // Keep the wire fields typed for verification. The time base and units of
    // h/m/t and start have not been established. Never emit timed Moments.
    enum Detail: Equatable {
        case pressure(value: UInt8, weight: UInt8)
        case apnea(h: UInt8, m: UInt8, t: UInt8)
        case hypopnea(h: UInt8, m: UInt8, t: UInt8)
        case central(h: UInt8, m: UInt8, t: UInt8)
        case snore(start: Int, value: UInt8, t: UInt8)
        case leak(start: Int, value: UInt8, t: UInt8)

        static func decode(item: UInt8, body: [UInt8]) throws -> [Detail] {
            guard (0x4a...0x4f).contains(item) else { throw Problem.incompatible }
            let width = item == 0x4a ? 2 : (item == 0x4d || item == 0x4e ? 4 : 3)
            guard body.count.isMultiple(of: width), body.count / width <= 65535 else { throw Problem.invalid }
            return stride(from: 0, to: body.count, by: width).map { i in
                switch item {
                case 0x4a: .pressure(value: body[i], weight: body[i+1])
                case 0x4b: .apnea(h: body[i], m: body[i+1], t: body[i+2])
                case 0x4c: .hypopnea(h: body[i], m: body[i+1], t: body[i+2])
                case 0x4d: .snore(start: body.u16(i), value: body[i+2], t: body[i+3])
                case 0x4e: .leak(start: body.u16(i), value: body[i+2], t: body[i+3])
                default: .central(h: body[i], m: body[i+1], t: body[i+2])
                }
            }
        }
    }

    private struct Pending {
        let item: UInt8
        let stamp, analysis, total: Int
        var next = 1
        var body = [UInt8]()
    }
    private struct Record {
        let day: Day
        let minutes: Int
        var row: Night.TravelDay
    }
    private let saved: UInt32
    private var buffer = [UInt8]()
    private var pending: Pending?
    private var current: Record?
    private var days = [Day: Night]()
    private var last: UInt32?
    private(set) var maximum: UInt32?
    private(set) var query = Query.identity
    private(set) var count = 0
    private(set) var historyFrames = 0
    private(set) var complete = false
    private var failed = false
    private(set) var live: Live?

    init(saved: UInt32 = 0) { self.saved = saved }

    mutating func receive(_ data: Data) throws -> Query? {
        guard !failed, !complete, !data.isEmpty, data.count <= 65_536 else {
            failed = true
            throw Problem.invalid
        }
        let before = query
        do {
            buffer.append(contentsOf: data)
            var i = 0
            while buffer.count - i >= 6 {
                guard buffer[i] == 0xa5, buffer[i + 1] == 0x5a else { throw Problem.invalid }
                let length = buffer.u16(i + 3)
                guard length <= 504 else { throw Problem.invalid }
                let end = i + 6 + length
                guard end + 2 <= buffer.count else { break }
                guard Self.checksum(buffer[i..<end]) == buffer.u16(end) else { throw Problem.invalid }
                // Never pipeline setup replies to queries we haven't sent.
                guard query == before || buffer[i + 2] == 0x86 || buffer[i + 2] == 0xbf else { throw Problem.order }
                try accept(buffer[i + 2], buffer[i + 5], Array(buffer[(i + 6)..<end]))
                i = end + 2
            }
            buffer.removeFirst(i)
            guard !complete || buffer.isEmpty else { throw Problem.invalid }
            return before == query ? nil : query
        } catch {
            failed = true
            throw error
        }
    }

    private mutating func accept(_ family: UInt8, _ item: UInt8, _ body: [UInt8]) throws {
        if family == 0xbf {
            if item == 0x41 { live = try Live(body) }
            throw Problem.busy
        }
        if family == 0x86, item == 0 { return }
        guard !complete else { throw Problem.order }
        if family == 0x81 {
            switch item {
            case 0x42:
                // The US reader recognizes generations 1...4. E5 selects a branch,
                // not a model identifier. Validate the serial field only in memory.
                guard query == .identity, body.count >= 144, (1...4).contains(body[140]) else { throw Problem.incompatible }
                let serial = body[8..<32].prefix { $0 != 0 && $0 != 0xff }
                guard serial.count >= 4, serial.allSatisfy({ (32...126).contains($0) }),
                      serial.contains(where: { (48...57).contains($0) }) else { throw Problem.incompatible }
                query = .state
            case 0x46:
                guard !body.isEmpty else { throw Problem.invalid }
                guard body[0] == 0 else { throw Problem.busy }
                if query == .state { query = .status }
            case 0x44:
                guard body.count >= 32 else { throw Problem.incompatible }
                guard body[5] == 0, body[8] == 0 else { throw Problem.busy }
                if query == .status { query = .maximum }
            case 0x49:
                guard query == .maximum, body.count == 4 else { throw Problem.order }
                let max = body.u32(0)
                maximum = max
                guard max != 0 else { throw Problem.empty }
                // Re-read the last record even when the maximum didn't change.
                query = .history(saved > 0 && saved <= max ? saved - 1 : 0)
            default: throw Problem.incompatible
            }
            return
        }
        guard family == 0x88, case let .history(cursor) = query, let maximum else { throw Problem.order }
        historyFrames += 1
        switch item {
        case 0x49:
            guard pending == nil, count < 100_000 else { throw Problem.incomplete }
            let next = try Self.summary(body)
            let id = next.row.record
            guard id > cursor, id <= maximum else { throw Problem.order }
            // The oldest retained record need not be number 1. Require continuity
            // after that and at the overlap on an incremental read.
            if let previous = last ?? (cursor == 0 ? nil : cursor) {
                guard id > previous, id - previous == 1 else { throw Problem.order }
            }
            if current != nil { try finishRecord() } // Firmware may end a batch with a single marker.
            current = next
            last = id
            count += 1
        case 0x4a...0x4f:
            try fragment(item, body)
        case 0x50:
            guard body.isEmpty else { throw Problem.invalid }
            try finishRecord()
            complete = last == maximum
        default: throw Problem.incompatible
        }
    }

    private mutating func finishRecord() throws {
        guard let current, pending == nil else { throw Problem.incomplete }
        days[current.day] = current.row.night(current.day, minutes: current.minutes)
        self.current = nil
    }

    func report(zone: TimeZone, now: Date = .now) throws -> Archive {
        guard complete, !failed, pending == nil, buffer.isEmpty, current == nil else { throw Problem.incomplete }
        return try Transfer.validated(Archive(source: TravelPAP.source, created: now, zone: zone.identifier,
                                              nights: days.values.sorted { $0.day < $1.day }, device: TravelPAP.model))
    }

    private static func summary(_ body: [UInt8]) throws -> Record {
        guard body.count == 72, (2000...2127).contains(body.u16(0)),
              let day = Day(String(format: "%04d-%02d-%02d", body.u16(0), body[2], body[3])) else { throw Problem.invalid }
        let b = Array(body.dropFirst(8))
        let minutes = b.u16(10)
        guard minutes <= 1500, b.u32(20) != 0 else { throw Problem.invalid }
        func word(_ i: Int) -> Int? { minutes == 0 || b.u16(i) == 65535 ? nil : b.u16(i) }
        func positive(_ i: Int, _ max: Int = 254) -> Int? {
            minutes > 0 && (1...max).contains(Int(b[i])) ? Int(b[i]) : nil
        }
        let ox = word(26).flatMap { (1...1500).contains($0) ? $0 : nil }
        let row = Night.TravelDay(record: b.u32(20), pressure2: positive(6), p95Pressure2: positive(7),
                                  highLeakMinutes: word(8), ahi10: word(24), ai10: word(56), cai10: word(46),
                                  leak10: word(44), p95Leak10: word(58), oxygenMinutes: ox,
                                  pulse: ox == nil ? nil : positive(12), oxygen: ox == nil ? nil : positive(15, 100))
        guard (row.highLeakMinutes ?? 0) <= 1500 else { throw Problem.invalid }
        return Record(day: day, minutes: minutes, row: row)
    }

    private mutating func fragment(_ item: UInt8, _ body: [UInt8]) throws {
        guard var record = current, body.count >= 8 else { throw Problem.order }
        let stamp = body.u16(0), analysis = body.u16(2), total = body.u16(4), index = body.u16(6)
        if pending == nil {
            let day = Day(String(format: "%04d-%02d-%02d", 2000 + (stamp >> 9), (stamp >> 5) & 15, stamp & 31))
            guard day == record.day, index == 1, total > 0 else { throw Problem.order }
            pending = Pending(item: item, stamp: stamp, analysis: analysis, total: total)
        }
        guard pending?.item == item, pending?.stamp == stamp, pending?.analysis == analysis,
              pending?.total == total, pending?.next == index,
              (pending?.body.count ?? 0) + body.count - 8 <= 65535 * 4 else { throw Problem.order }
        pending?.body.append(contentsOf: body.dropFirst(8))
        pending?.next += 1
        guard index == total, let group = pending else { return }
        let rows = try Detail.decode(item: item, body: group.body)
        let key: WritableKeyPath<Night.TravelDay, Int?>
        switch item {
        case 0x4a:
            key = \.pressureRows
            var weight = 0
            for case let .pressure(value, time) in rows where value != 0 { weight += Int(time) }
            guard weight <= 1500 else { throw Problem.invalid }
            if weight > 0 { record.row.runMinutes = weight }
        case 0x4b: key = \.apneaRows
        case 0x4c: key = \.hypopneaRows
        case 0x4d: key = \.snoreRows
        case 0x4e: key = \.leakRows
        default: key = \.centralRows
        }
        guard record.row[keyPath: key] == nil else { throw Problem.order }
        record.row[keyPath: key] = rows.count
        current = record
        pending = nil
    }
}
