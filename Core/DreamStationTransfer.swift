import Foundation

// Philips DreamStation 2 BLE. Adapted from HMS Homelab's cpapdash-ds2-ble
// (MIT, see DreamStationNotices.txt). All requests are reads.
struct DreamStationTransfer {
    enum Problem: Error { case invalid, empty }

    // Only app-local cursor positions. Never include them in reports or logs.
    typealias Bookmarks = [UInt8: [UInt8]]
    private enum Phase {
        case serial, commands, firmware, model, newest, counters
        case open, chunk, bookmark, endBookmark, done
    }
    private var phase = Phase.serial
    private var expected: [UInt8] = [0, 0x2b, 1]
    private var reply = [UInt8]()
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
        self.bookmarks = bookmarks.filter { (1...2).contains($0.key) && $0.value.count == 10 }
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

    // A notification may end between the two bytes of any escape sequence.
    private func decode() throws -> [UInt8]? {
        guard reply.count >= 2 else { return nil }
        guard reply.starts(with: [16, 1]) else { throw Problem.invalid }
        var payload = [UInt8](), data = false, i = 2
        while i < reply.count {
            let byte = reply[i]
            i += 1
            if byte != 16 { payload.append(byte); continue }
            guard i < reply.count else { return nil }
            let marker = reply[i]
            i += 1
            switch marker {
            case 16: payload.append(16)
            case 2 where !data && payload == expected: data = true
            case 3 where data:
                guard reply.count >= i + 2 else { return nil }
                guard reply.count == i + 2, payload.count > 3,
                      reply.suffix(2).elementsEqual(Self.check(payload)) else { throw Problem.invalid }
                return Array(payload.dropFirst(3))
            default: throw Problem.invalid
            }
        }
        return nil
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
        if stream == 2 { phase = .done; return nil }
        stream += 1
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
        guard !done, reply.count + data.count <= 131_072 else { throw Problem.invalid }
        reply.append(contentsOf: data)
        guard let message = try decode() else { return nil }
        reply.removeAll(keepingCapacity: true)
        if message[0] == 6, stream != 0, phase == .open || phase == .endBookmark { return advance() }
        guard message[0] == 0 else { throw Problem.invalid }
        let value = Array(message.dropFirst())
        switch phase {
        case .serial: return request(.commands, 0, 0)
        case .commands: return request(.firmware, 0x0d, 3)
        case .firmware: return request(.model, 0x2c, 1)
        case .model: return request(.newest, 0x9a, 9)
        case .newest:
            guard value.count >= 4 else { throw Problem.invalid }
            return request(.counters, 0x98, 0, [0, 0xa0, 0, 0, 0, 0, 0, 1])
        case .counters: return open()
        case .open:
            if stream == 0 || value == [UInt8](repeating: 0, count: 12) {
                guard value.allSatisfy({ $0 == 0 }) else { throw Problem.invalid }
                // Even the empty header needs one last bookmark request.
                return request(.endBookmark, 0x9a, 3)
            }
            guard value.count == 12 else { throw Problem.invalid }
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
            guard !value.isEmpty, body.count + value.count <= length else { throw Problem.invalid }
            body += value
            index += 1
            if index < chunks { return chunk() }
            guard body.count == length else { throw Problem.invalid }
            return request(.bookmark, 0x9a, 3)
        case .bookmark:
            guard value.count == 10, seen.insert(value).inserted else { throw Problem.invalid }
            try log.append(body, stream: stream, session: session)
            bookmarks[stream] = value
            positions.append((stream, session, value))
            count += 1
            return open()
        case .endBookmark: return advance()
        case .done: throw Problem.invalid
        }
    }

    func result(zone: TimeZone) throws -> (archive: Archive, bookmarks: Bookmarks) {
        guard done else { throw Problem.invalid }
        let report = try log.report(zone: zone)
        // Replay the latest nights on the next read so another mask period
        // augments that day rather than replacing it with just the new session.
        var saved = Bookmarks()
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
