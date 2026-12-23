import Foundation

// ResMed FIG framing. Protocol reference and license in App/AirSenseNotices.txt.
enum AirSenseError: LocalizedError {
    case malformed, code, rejected, pairing, lostFragment, noHistory, refused, storage
    var errorDescription: String? {
        switch self {
        case .malformed: String(localized: "The AirSense sent an unreadable response. Reconnect and try again.")
        case .code: String(localized: "The screen code was rejected or expired. Start pairing again with a fresh code.")
        case .rejected: String(localized: "The AirSense rejected this pairing. If another app paired since then, forget the saved key here before pairing again.")
        case .pairing: String(localized: "Couldn’t verify the machine. No new pairing was saved.")
        case .lostFragment: String(localized: "The report was interrupted. Keep your device nearby and try reading again.")
        case .noHistory: String(localized: "No recent therapy summaries were available.")
        case .refused: String(localized: "The AirSense declined this request. Check its screen and try again.")
        case .storage: String(localized: "Can’t access the pairing in Keychain. Unlock this device and try again.")
        }
    }
}

struct AirSenseFrame {
    enum Kind: UInt16 { case device = 0x392, app = 0x393, deviceSecure = 0x396, appSecure = 0x397 }
    let kind: Kind
    let payload: Data
    private static let magic = Data([0xbe, 0xba, 0xfe, 0xca])

    private static func crc(_ data: Data) -> UInt32 {
        var value = UInt32.max
        for byte in data {
            value ^= UInt32(byte)
            for _ in 0..<8 { value = (value >> 1) ^ (value & 1 == 1 ? 0xedb88320 : 0) }
        }
        return ~value
    }

    func encoded() throws -> Data {
        guard let size = UInt16(exactly: payload.count) else { throw AirSenseError.malformed }
        var header = Data()
        withUnsafeBytes(of: kind.rawValue.littleEndian) { header.append(contentsOf: $0) }
        withUnsafeBytes(of: size.littleEndian) { header.append(contentsOf: $0) }
        withUnsafeBytes(of: Self.crc(payload).littleEndian) { header.append(contentsOf: $0) }
        withUnsafeBytes(of: Self.crc(header).littleEndian) { header.append(contentsOf: $0) }
        return Self.magic + header + payload
    }

    struct Decoder {
        private var bytes = Data()
        mutating func receive(_ chunk: Data) throws -> [AirSenseFrame] {
            bytes.append(chunk)
            var frames = [AirSenseFrame]()
            while bytes.count >= 16 {
                let start = bytes.startIndex
                func number<T: FixedWidthInteger>(_ offset: Int) -> T {
                    bytes.withUnsafeBytes { T(littleEndian: $0.loadUnaligned(fromByteOffset: offset, as: T.self)) }
                }
                guard bytes.starts(with: magic), crc(bytes[(start + 4)..<(start + 12)]) == number(12),
                      let kind = Kind(rawValue: number(4)) else { throw AirSenseError.malformed }
                let size: UInt16 = number(6)
                let length = 16 + Int(size)
                guard bytes.count >= length else { break }
                let payload = Data(bytes[(start + 16)..<(start + length)])
                guard crc(payload) == number(8) else { throw AirSenseError.lostFragment }
                frames.append(.init(kind: kind, payload: payload))
                bytes.removeFirst(length)
            }
            return frames
        }
    }
}

#if canImport(CommonCrypto)
import BigInt
import CommonCrypto
import CryptoKit
import Security

extension Data {
    init(airHex text: String) throws {
        let bytes = Array(text.utf8)
        guard !bytes.isEmpty, bytes.count <= 512, bytes.count.isMultiple(of: 2) else { throw AirSenseError.malformed }
        func digit(_ byte: UInt8) throws -> UInt8 {
            switch byte {
            case 48...57: byte - 48
            case 65...70: byte - 55
            case 97...102: byte - 87
            default: throw AirSenseError.malformed
            }
        }
        self.init()
        for i in stride(from: 0, to: bytes.count, by: 2) {
            append(try digit(bytes[i]) << 4 | digit(bytes[i+1]))
        }
    }

    var airHex: String { map { String(format: "%02X", $0) }.joined() }

    static func airRandom(_ length: Int) throws -> Data {
        var data = Data(count: length)
        let result = data.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, length, $0.baseAddress!) }
        guard result == errSecSuccess else { throw AirSenseError.pairing }
        return data
    }
}

struct AirSenseKey: Codable, Sendable {
    let clientID: String
    let secret: Data

    func response(to challenge: Data) -> String {
        Data(HMAC<SHA256>.authenticationCode(for: challenge, using: SymmetricKey(data: secret))).airHex
    }
}

/// SRP-6a with the machine's identity-free password encoding and RFC 5054 group.
/// A fresh instance belongs to exactly one user-approved pairing attempt.
struct AirSenseExchange: Sendable {
    private static let modulus = BigUInt(
        "AC6BDB41324A9A9BF166DE5E1389582FAF72B6651987EE07FC3192943DB56050A37329CB" +
        "B4A099ED8193E0757767A13DD52312AB4B03310DCD7F48A9DA04FD50E8083969EDB767B0" +
        "CF6095179A163AB3661A05FBD5FAAAE82918A9962F0B93B855F97993EC975EEAA80D740A" +
        "DBF4FF747359D041D5C33EA71D281E446B14773BCA97B43A23FB801676BD207A436C6481" +
        "F1D2B9078717461A5B9D32E688F87748544523B524B0D57D5EA77A2775D2ECFA032CFBDB" +
        "F52FB3786160279004E57AE6AF874E7303CE53299CCC041C7BC308D82A5698F3A8D0C382" +
        "71AE35F8E9DBFBB694B5C803D89F7AE435DE236D525F54759B65E372FCD68EF20FA7111F" +
        "9E4AFF73", radix: 16)!
    private static let generator = BigUInt(2)
    private let random: Data
    let publicKey: Data

    private static func pad(_ number: BigUInt) -> Data {
        let bytes = number.serialize()
        return Data(repeating: 0, count: 256 - bytes.count) + bytes
    }
    private static func hash(_ data: Data) -> Data { Data(SHA256.hash(data: data)) }

    init(random: Data? = nil) throws {
        let bytes = try random ?? Data.airRandom(32)
        guard bytes.count == 32, BigUInt(bytes) > 0 else { throw AirSenseError.pairing }
        self.random = bytes
        publicKey = Self.pad(Self.generator.power(BigUInt(bytes), modulus: Self.modulus))
    }

    struct Proof: Sendable {
        let confirmation: Data
        fileprivate let expected: SHA256.Digest
        fileprivate let secret: Data

        func verified(clientID: String, confirmation: Data) throws -> AirSenseKey {
            guard expected == confirmation, (1...128).contains(clientID.utf8.count) else { throw AirSenseError.pairing }
            return AirSenseKey(clientID: clientID, secret: secret)
        }
    }

    func proof(code: String, serverKey: Data, salt: Data) throws -> Proof {
        let n = Self.modulus, g = Self.generator
        let server = BigUInt(serverKey)
        guard server > 0, server < n, !salt.isEmpty, code.utf8.count == 4,
              code.utf8.allSatisfy({ (48...57).contains($0) }) else { throw AirSenseError.pairing }
        let b = Self.pad(server)
        let u = BigUInt(Self.hash(publicKey + b))
        let k = BigUInt(Self.hash(Self.pad(n) + Self.pad(g)))
        let x = BigUInt(Self.hash(salt + Self.hash(Data(code.utf8))))
        let base = (server + n - (k * g.power(x, modulus: n)) % n) % n
        guard u > 0, base > 0 else { throw AirSenseError.pairing }
        let shared = base.power(BigUInt(random) + u * x, modulus: n)
        let secret = Self.hash(Self.pad(shared))
        let group = Data(zip(Self.hash(Self.pad(n)), Self.hash(Self.pad(g))).map { $0 ^ $1 })
        let proof = Self.hash(group + salt + publicKey + b + secret)
        return Proof(confirmation: proof, expected: SHA256.hash(data: publicKey + proof + secret), secret: secret)
    }
}

struct AirSenseCipher: Sendable {
    private let key: Data
    init(_ pairing: AirSenseKey, nonce: Data) throws {
        guard pairing.secret.count == 32, !nonce.isEmpty else { throw AirSenseError.pairing }
        key = Data(SHA256.hash(data: pairing.secret + nonce))
    }

    private func crypt(_ operation: CCOperation, _ input: Data, iv: Data) throws -> Data {
        guard iv.count == 16, !input.isEmpty, input.count.isMultiple(of: 16) else { throw AirSenseError.malformed }
        var output = Data(count: input.count)
        var written = 0
        let status = output.withUnsafeMutableBytes { out in
            key.withUnsafeBytes { keyBytes in
                iv.withUnsafeBytes { ivBytes in
                    input.withUnsafeBytes { bytes in
                        CCCrypt(operation, CCAlgorithm(kCCAlgorithmAES), 0, keyBytes.baseAddress, keyBytes.count,
                                ivBytes.baseAddress, bytes.baseAddress, bytes.count, out.baseAddress, out.count, &written)
                    }
                }
            }
        }
        guard status == kCCSuccess, written == input.count else { throw AirSenseError.malformed }
        return output
    }

    func encrypt(_ json: Data) throws -> Data {
        guard let size = UInt16(exactly: json.count) else { throw AirSenseError.malformed }
        var body = withUnsafeBytes(of: size.littleEndian) { Data($0) } + json
        body.append(Data(repeating: 0, count: (16 - body.count % 16) % 16))
        let iv = try Data.airRandom(16)
        return try iv + crypt(CCOperation(kCCEncrypt), body, iv: iv)
    }

    func decrypt(_ payload: Data) throws -> Data {
        let body = try crypt(CCOperation(kCCDecrypt), payload.dropFirst(16), iv: payload.prefix(16))
        let end = 2 + Int(body[0]) + (Int(body[1]) << 8)
        guard end <= body.count, body.count - end < 16 else { throw AirSenseError.malformed }
        return Data(body[2..<end])
    }
}
#endif
