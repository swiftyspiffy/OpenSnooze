import CryptoKit
import Foundation
import zlib

/// WmLite 2.8. The only outbound operations are enumerated here. The app owns
/// its P-256 key and registers it through the machine's normal pairing dialog.
struct PrismaSession {
    typealias Problem = Prisma.Problem
    enum Request: String, CaseIterable {
        case ack
        case code = "app_passkey_set"
        case key = "app_public_key_set"
        case identity = "device_ident_get"
        case therapy = "therapy_get"
        case lock = "lockstate_get"
        case durations = "statistic_durations_get"
        case history = "sd2cloud_get"
    }
    enum Phase: Equatable {
        case greeting, code, confirming(UInt32), registering(UInt32), identifying(UInt32), ready
    }
    enum Therapy: String { case idle, therapy }
    struct Live: Equatable {
        var pressure, leak, frequency, mask: Double?
        init(_ fields: [String:String] = [:]) {
            func number(_ name: String, max: Int) -> Double? {
                guard let x = fields[name].flatMap(Int.init), (0...max).contains(x) else { return nil }
                return Double(x)
            }
            pressure = number("P", max: 6000).map { $0 / 100 }
            leak = number("LFM", max: 1000)
            frequency = number("BF", max: 150)
            mask = number("ML", max: 100)
        }
    }

    let key: P256.Signing.PrivateKey
    let reconnecting: Bool
    let expectedID: String?
    var since: Day?
    private(set) var phase = Phase.greeting
    private(set) var device: Prisma.Device?
    private(set) var therapy: Therapy?
    private(set) var locked: Bool?
    private(set) var live = Live()
    private(set) var today, lifetime: Int?
    private(set) var download: UInt32?
    private(set) var report: Archive?
    private var due = true
    private var counterID: UInt32?
    private var attemptedFull = false
    private var next: UInt32 = 0
    private var pending = [Data]()
    private var queuedBytes = 0
    private var credits = 0
    private var granted = 0
    private var buffer = Data()
    private var partial: Message?

    init(key: P256.Signing.PrivateKey, expectedID: String? = nil, since: Day? = nil) {
        self.key = key
        self.expectedID = expectedID
        reconnecting = expectedID != nil
        self.since = since
    }

    static func crc(_ bytes: Data) -> UInt32 {
        bytes.withUnsafeBytes { UInt32(crc32(0, $0.bindMemory(to: Bytef.self).baseAddress, uInt(bytes.count))) }
    }

    static func word(_ x: UInt32) -> Data { withUnsafeBytes(of: x.bigEndian) { Data($0) } }

    @discardableResult
    private mutating func send(_ op: Request, _ payload: Data = Data(), reply: UInt32? = nil) throws -> UInt32 {
        let id = reply ?? next
        if reply == nil { next &+= 2 }
        var text = Data("|\(payload.count)|2.8|\(id)|\(op.rawValue)|".utf8)
        text += payload
        text.append(124)
        let signature = [.ack,.code,.key].contains(op) ? Data() : try key.signature(for: text).derRepresentation
        var frame = Self.word(UInt32(12 + text.count + signature.count))
        frame += [1,0,signature.isEmpty ? 0 : 1,UInt8(signature.count)]
        frame += text
        frame += signature
        frame += Self.word(Self.crc(frame))
        guard queuedBytes + frame.count <= 65536 else { throw Problem.transport }
        pending.append(frame)
        queuedBytes += frame.count
        return id
    }

    mutating func grant() -> Data? {
        guard granted <= 20 else { return nil }
        granted += 40
        return Data([40])
    }
    mutating func acceptCredits(_ bytes: Data) throws {
        guard bytes.count == 1, let amount = bytes.first, credits < 65536 else { throw Problem.transport }
        credits += Int(amount)
    }
    mutating func packet(limit: Int) -> Data? {
        guard limit > 0, credits > 0, !pending.isEmpty else { return nil }
        let chunk = pending[0].prefix(min(125,limit))
        pending[0].removeFirst(chunk.count)
        if pending[0].isEmpty { pending.removeFirst() }
        queuedBytes -= chunk.count
        credits -= 1
        return Data(chunk)
    }

    mutating func confirm(_ digits: String) throws {
        guard phase == .code, digits.wholeMatch(of: /[0-9]{4}/) != nil else { throw Problem.pairing }
        phase = .confirming(try send(.code, Data(digits.utf8)))
    }

    private mutating func register() throws {
        phase = .registering(try send(.key,key.publicKey.derRepresentation))
    }

    mutating func pollDuration() throws {
        guard phase == .ready, therapy == .therapy else { return }
        counterID = try send(.durations)
    }

    mutating func refresh() throws {
        guard phase == .ready, download == nil else { return }
        due = true
        attemptedFull = false
        try requestIfIdle()
    }

    private mutating func requestIfIdle() throws {
        guard due, download == nil, phase == .ready, therapy == .idle, locked == false else { return }
        let date = since?.advanced(-1).iso.replacingOccurrences(of: "-", with: "") ?? ""
        attemptedFull = date.isEmpty
        download = try send(.history, Data(date.utf8))
        due = false
    }

    mutating func takeReport() -> Archive? {
        defer { report = nil }
        return report
    }

    private struct Message {
        let name: String
        let id: UInt32
        let size: Int
        var data: Data
        var text: String { String(decoding: data.prefix { $0 != 0 }, as: UTF8.self) }
        var fields: [String:String] {
            var result = [String:String]()
            for pair in text.split(separator: ";") {
                let parts = pair.split(separator: ",", maxSplits: 1)
                if parts.count == 2 { result[String(parts[0])] = String(parts[1]) }
            }
            return result
        }
    }

    mutating func receive(_ bytes: Data, zone: TimeZone = .current) throws {
        guard !bytes.isEmpty, bytes.count <= 65536 else { throw Problem.transport }
        granted -= 1
        buffer += bytes
        while buffer.count >= 4 {
            let length = Int(buffer.prefix(4).reduce(UInt32(0)) { $0 << 8 | UInt32($1) })
            guard (13...65536).contains(length) else { throw Problem.transport }
            guard buffer.count >= length else { return }
            let frame = Data(buffer.prefix(length))
            buffer.removeFirst(length)
            let signature = Int(frame[7])
            guard frame[4] == 1, frame[5] == 0, frame[6] == (signature == 0 ? 0 : 1),
                  length > 12 + signature, frame.suffix(4) == Self.word(Self.crc(frame.dropLast(4))) else {
                throw Problem.transport
            }
            let text = frame[8..<(length-signature-4)]
            try assemble(text, zone: zone)
        }
    }

    private mutating func assemble(_ text: Data, zone: TimeZone) throws {
        let parts = text.split(separator: 124, maxSplits: 5, omittingEmptySubsequences: false)
        if parts.count == 6 && parts[0].isEmpty {
            let fields = parts.prefix(5).map { String(decoding: $0, as: UTF8.self) }
            guard fields[2] == "2.8", let id = UInt32(fields[3]), let size = Int(fields[1]),
                  (0...AirSenseCard.fileLimit).contains(size),
                  fields[4].wholeMatch(of: /[a-z0-9_]{1,64}/) != nil else { throw Problem.transport }
            let message = Message(name: fields[4], id: id, size: size, data: Data(parts[5]))
            if message.data.count >= size {
                try complete(message, zone: zone)
            } else {
                guard partial == nil else { throw Problem.transport }
                partial = message
            }
        } else {
            guard partial != nil else { throw Problem.transport }
            partial?.data += text
            if let message = partial, message.data.count >= message.size {
                partial = nil
                try complete(message, zone: zone)
            }
        }
    }

    private mutating func complete(_ input: Message, zone: TimeZone) throws {
        var m = input
        let extra = m.data.dropFirst(m.size)
        guard extra.isEmpty || (extra.first == 124 && extra.dropFirst().allSatisfy({ $0 == 0 })) else { throw Problem.transport }
        m.data = m.data.prefix(m.size)
        if m.name == "ack" {
            switch phase {
            case .confirming(let id) where m.id == id: try register()
            case .registering(let id) where m.id == id: phase = .identifying(try send(.identity))
            default: break
            }
            return
        }
        if m.name == "nack" {
            if m.id == download, !attemptedFull, therapy == .idle, locked == false {
                attemptedFull = true
                download = try send(.history)
                return
            }
            if m.id == counterID { counterID = nil; return }
            if m.id == download && therapy == .therapy {
                due = true
                download = nil
                return
            }
            throw phase == .ready ? Problem.rejected : Problem.pairing
        }
        try send(.ack, reply: m.id)
        if phase == .greeting, m.name == "app_passkey_get" {
            switch m.text {
            case "true" where !reconnecting: phase = .code
            case "false" where reconnecting: try register()
            default: throw Problem.pairing
            }
            return
        }
        if phase == .identifying(m.id), m.name == "device_ident_set" {
            let f = m.fields
            let info = try Prisma.Device(["devid":f["DT"] ?? "", "extwdev":f["EDT"] ?? "", "sn":f["DSN"] ?? ""])
            guard info.wireless, let id = info.id, expectedID == nil || expectedID == id else { throw Problem.device }
            device = info
            phase = .ready
            try send(.lock)
            try send(.therapy)
            return
        }
        guard phase == .ready else { return }
        switch m.name {
        case "lockstate_set":
            guard ["locked", "unlocked"].contains(m.text) else { throw Problem.rejected }
            locked = m.text == "locked"
            try requestIfIdle()
        case "therapy_set":
            let wasActive = therapy == .therapy
            therapy = Therapy(rawValue: m.text)
            if therapy == .therapy {
                due = true
                if !wasActive { counterID = try send(.durations) }
            } else {
                live = Live()
                try requestIfIdle()
            }
        case "onlinevalues_set" where therapy == .therapy: live = Live(m.fields)
        case "statistic_durations_set":
            let fields = m.text.split(separator: ",", omittingEmptySubsequences: false)
            guard fields.count == 2, let first = Int(fields[0]), let second = Int(fields[1]),
                  (0...90000).contains(first), second >= 0 else { return }
            today = first
            lifetime = second
            counterID = nil
        case "sd2cloud_set" where download == m.id:
            guard let device else { throw Problem.device }
            report = try Prisma.decode(m.data, paired: device, zone: zone)
            download = nil
            counterID = try send(.durations)
            try requestIfIdle()
        default: break
        }
    }
}
