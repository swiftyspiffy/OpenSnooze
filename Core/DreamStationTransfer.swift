import Foundation

// Philips DreamStation 2 BLE. Adapted from HMS Homelab's cpapdash-ds2-ble
// (MIT, see DreamStationNotices.txt). All requests are reads.
struct DreamStationTransfer {
    enum Problem: Error, Equatable {
        case invalid, empty, unsupportedHistory, compliance, cursor, damagedPacket
        case rejected(Phase, UInt8)
    }

    struct Descriptor: Equatable {
        let id: UInt8
        let size: UInt32
        let flag: UInt8
        var crucial: Bool { flag == 0 }
    }

    static func descriptors(_ value: [UInt8]) throws -> [UInt8: Descriptor] {
        guard value.count.isMultiple(of: 6) else { throw Problem.invalid }
        var result = [UInt8: Descriptor]()
        for i in stride(from: 0, to: value.count, by: 6) {
            let size = value[i+1...i+4].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
            let item = Descriptor(id: value[i], size: size, flag: value[i+5])
            if let prior = result[item.id], prior != item { throw Problem.invalid }
            result[item.id] = item
        }
        return result
    }

    // Only app-local cursor positions. Never include them in reports or logs.
    typealias Bookmarks = [UInt8: [UInt8]]
    // Local only. Stage the mapping before the file write, then publish
    // it in one update. A failed save leaves the prior mapping intact.
    struct Checkpoint: Codable {
        let device: UUID
        let bookmarks: Bookmarks

        func saving(to profile: UUID, replacing old: UUID?, in positions: [String: Data],
                    commit: () throws -> Void) throws -> [String: Data] {
            for key in [profile, old].compactMap({ $0 }) {
                guard let data = positions[key.uuidString] else { continue }
                let saved = try JSONDecoder().decode(Self.self, from: data)
                guard saved.device == device else { throw Problem.invalid }
            }
            var next = positions
            if let old { next.removeValue(forKey: old.uuidString) }
            next[profile.uuidString] = try JSONEncoder().encode(self)
            try commit()
            return next
        }
    }

    // One write without response can span multiple ATT values. The next
    // ready callback continues with the unsent suffix, including for an ACK.
    struct Outbox {
        private var pending = Data()
        var isEmpty: Bool { pending.isEmpty }

        mutating func enqueue(_ request: Data) throws {
            guard isEmpty, !request.isEmpty else { throw Problem.invalid }
            pending = request
        }

        mutating func next(maximum: Int, ready: Bool) throws -> Data? {
            guard maximum > 0 else { throw Problem.invalid }
            guard ready, !isEmpty else { return nil }
            let bytes = pending.prefix(maximum)
            pending.removeFirst(bytes.count)
            return bytes
        }
    }

    enum Phase {
        case serial, commands, firmware, model, newest, counters
        case open, chunk, bookmark, endBookmark, done, failed
    }
    private var phase = Phase.serial
    private var expected: [UInt8] = [0, 0x2b, 1]
    private var decoder = Decoder()
    private var remaining = [UInt8]()
    private let startingPositions: Bookmarks
    private var bookmarks: Bookmarks
    private var seen = Set<[UInt8]>()
    private var positions = [(stream: UInt8, id: Int, cursor: [UInt8])]()
    private var chunks = 0, length = 0, session = 0, index = 0, bytes = 0
    private var body = [UInt8]()
    private(set) var stream: UInt8 = 0
    private(set) var count = 0
    private var log = DreamStationLog()
    var done: Bool { phase == .done }
    var firstRequest: Data { Self.frame([0, 0x2b, 1]) }

    init(bookmarks: Bookmarks = [:]) {
        startingPositions = bookmarks.filter { (1...2).contains($0.key) && $0.value.count == 10 }
        self.bookmarks = startingPositions
    }

    private static func check(_ payload: [UInt8]) -> [UInt8] {
        var a = 0x55, b = 0x55
        for byte in payload {
            a = (a + Int(byte)) % 255
            b = (b + a) % 255
        }
        let first = 255 - (a + b) % 255
        return [UInt8(first), UInt8(255 - (a + first) % 255)]
    }

    static func frame(_ header: [UInt8], _ data: [UInt8] = []) -> Data {
        var result = Data([16, 1])
        for (i, byte) in (header + data).enumerated() {
            result.append(byte)
            if byte == 16 { result.append(16) }
            if i == 2 { result.append(contentsOf: [16, 2]) }
        }
        result.append(contentsOf: [16, 3])
        result.append(contentsOf: check(header + data)) // check bytes are never escaped
        return result
    }

    // One in-flight request. Literal DLE is doubled only inside the ID
    // and value. Both check octets are raw, even across notification cuts.
    private struct Decoder {
        enum Step { case start, header, id, idEscape, value, valueEscape, firstCheck, lastCheck }
        var step = Step.start
        var payload = [UInt8]()
        var length = 0
        var last: UInt8 = 0

        mutating func feed(_ bytes: Data, expecting id: [UInt8]) throws -> [UInt8]? {
            guard !bytes.isEmpty, bytes.count <= 131_072 - length else { throw Problem.invalid }
            length += bytes.count
            for (offset, byte) in bytes.enumerated() {
                switch step {
                case .start:
                    guard byte == 16 else { throw Problem.invalid }
                    step = .header
                case .header:
                    guard byte == 1 else { throw Problem.invalid }
                    step = .id
                case .id, .value:
                    if byte == 16 { step = step == .id ? .idEscape : .valueEscape }
                    else { payload.append(byte) }
                case .idEscape, .valueEscape:
                    if byte == 16 {
                        payload.append(byte)
                        step = step == .idEscape ? .id : .value
                    } else if step == .idEscape, byte == 2, payload == id {
                        step = .value
                    } else if step == .valueEscape, byte == 3, payload.count > 3 {
                        step = .firstCheck
                    } else { throw Problem.invalid }
                case .firstCheck:
                    let checks = DreamStationTransfer.check(payload)
                    guard byte == checks[0] else { throw Problem.invalid }
                    last = checks[1]
                    step = .lastCheck
                case .lastCheck:
                    guard byte == last, offset == bytes.count - 1 else { throw Problem.invalid }
                    return Array(payload.dropFirst(3))
                }
                if step == .id, payload.count > 3 { throw Problem.invalid }
            }
            return nil
        }
    }

    private mutating func request(_ next: Phase, _ command: UInt8, _ sub: UInt8, _ data: [UInt8] = []) -> Data {
        phase = next
        expected = [0, command, sub]
        return Self.frame(expected, data)
    }

    private mutating func open() -> Data {
        request(.open, 0x9a, 1, [stream] + (bookmarks[stream] ?? []))
    }

    private mutating func advance() -> Data? {
        guard !remaining.isEmpty else { phase = .done; return nil }
        stream = remaining.removeFirst()
        count = 0
        seen.removeAll()
        if let cursor = bookmarks[stream] { seen.insert(cursor) }
        return open()
    }

    private mutating func chunk() -> Data {
        let number = withUnsafeBytes(of: UInt32(index).bigEndian) { Array($0) }
        return request(.chunk, 0x9a, 2, number)
    }

    /// One outstanding request. A nil response means wait for more bytes, or finish if done.
    mutating func receive(_ data: Data) throws -> Data? {
        guard !done, phase != .failed else { throw Problem.invalid }
        do {
            guard let message = try decoder.feed(data, expecting: expected) else { return nil }
            decoder = Decoder()
            return try handle(message)
        } catch {
            // In particular, never retry an acknowledgement on this link.
            phase = .failed
            throw error
        }
    }

    private mutating func handle(_ message: [UInt8]) throws -> Data? {
        let status = message[0]
        // HMS observed rejection as exhaustion only here, outside a packet.
        if status == 6, message.count == 1, stream != 0, phase == .open || phase == .endBookmark {
            return advance()
        }
        guard status == 0 else { throw Problem.rejected(phase, status) }
        let value = Array(message.dropFirst())
        switch phase {
        case .serial: return request(.commands, 0, 0)
        case .commands:
            // The app checks individual bytes, HMS reads pairs. The history
            // descriptors are authoritative, regardless of interface width.
            guard !value.isEmpty else { throw Problem.unsupportedHistory }
            return request(.firmware, 0x0d, 3)
        case .firmware: return request(.model, 0x2c, 1)
        case .model: return request(.newest, 0x9a, 9)
        case .newest:
            guard value.count == 4 else { throw Problem.invalid }
            return request(.counters, 0x98, 0, [0, 0xa0, 0, 0, 0, 0, 0, 1])
        case .counters:
            let logs = try Self.descriptors(value)
            guard logs[1] != nil else { throw Problem.unsupportedHistory }
            // Descriptor size is not the length of a packet. Open even an
            // advertised zero-size log, and never walk diagnostics or errors.
            remaining = [0, 1, 2].filter { logs[$0] != nil }
            return advance()
        case .open:
            guard value.count == 12 else { throw Problem.invalid }
            if value.allSatisfy({ $0 == 0 }) {
                return request(.endBookmark, 0x9a, 3)
            }
            guard stream != 0 else { throw Problem.compliance }
            func word(_ i: Int) -> Int { value[i..<i+4].reduce(0) { $0 << 8 | Int($1) } }
            chunks = word(0)
            length = word(4)
            session = word(8)
            bytes += length
            guard (21...1_048_576).contains(length), (1...length).contains(chunks),
                  bytes <= 32 * 1_048_576, count < 20_000 else { throw Problem.invalid }
            index = 0
            body.removeAll(keepingCapacity: true)
            return chunk()
        case .chunk:
            // No echoed index. Require enough space for every remaining
            // nonempty chunk, and exact exhaustion on the last one.
            guard index < chunks, !value.isEmpty,
                  value.count <= length - body.count - (chunks - index - 1) else { throw Problem.invalid }
            body += value
            index += 1
            if index < chunks { return chunk() }
            guard body.count == length else { throw Problem.invalid }
            // This request can move the device's position. Validate the
            // entire packet first. The staged log stays private until done.
            do { try log.append(body, stream: stream, session: session) }
            catch { throw Problem.damagedPacket }
            return request(.bookmark, 0x9a, 3)
        case .bookmark:
            guard value.count == 10, seen.insert(value).inserted else { throw Problem.cursor }
            bookmarks[stream] = value
            positions.append((stream, session, value))
            count += 1
            return open()
        case .endBookmark:
            // An empty tail has no record to checkpoint. It may echo the
            // last key. Accept status alone or the observed ten-byte form.
            guard value.isEmpty || value.count == 10 else { throw Problem.cursor }
            return advance()
        case .done, .failed: throw Problem.invalid
        }
    }

    func result(zone: TimeZone) throws -> (archive: Archive, bookmarks: Bookmarks) {
        guard done else { throw Problem.invalid }
        let report = try log.report(zone: zone)
        // Replay the latest nights on the next read so another mask period
        // augments that day rather than replacing it with just the new session.
        var saved = startingPositions
        if let latest = report.nights.last?.day {
            for stream: UInt8 in [1, 2] {
                for record in positions where record.stream == stream {
                    guard let end = log.lastUse(record.id), Day(local: end, zone: zone) < latest.advanced(-1) else { break }
                    saved[stream] = record.cursor
                }
            }
        }
        return (report, saved)
    }
}
