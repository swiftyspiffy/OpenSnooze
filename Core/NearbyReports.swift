import Foundation
#if canImport(CryptoKit)
import CryptoKit

/// A locked device may only use an explicitly enabled local credential that
/// still matches this installation's pairing. Never fall back to it while unlocked.
enum NearbyAccess {
    static func localKey(sync: Bool, background: Bool, lockedSync: Bool, unlocked: Bool,
                         binding: Data?, credential: Data?) -> Data? {
        guard sync, background, lockedSync, !unlocked,
              let credential, credential.count == 32, let binding,
              binding == Data(SHA256.hash(data: credential)) else { return nil }
        return credential
    }
}

/// Only a short-lived Bluetooth service identifier is broadcast. Discovery
/// hints never authorize transfers. Each connection still has to authenticate.
struct NearbyDiscovery {
    private let slot: Int
    private let key: SymmetricKey
    private let phone: Bool

    init(key: Data, phone: Bool, now: Date = .now) {
        self.key = SymmetricKey(data: key)
        self.phone = phone
        slot = Int(now.timeIntervalSince1970 / 7200)
    }

    private func service(phone: Bool, at index: Int) -> Data {
        let context = Data("OpenSnooze/discovery/v1/\(phone ? "phone" : "tablet")/\(index)".utf8)
        return Data(HMAC<SHA256>.authenticationCode(for: context, using: key).prefix(16))
    }

    var advertised: Data { service(phone: phone, at: slot) }

    // A suspended app can't rotate its scan filters on a timer. Allow for
    // clock skew and one day away, then refresh them on the next opportunity.
    var filters: [Data] {
        (-1...12).map { service(phone: !phone, at: slot + $0) }
    }
}
#endif

enum NearbyFailure: Error {
    case incompatible, conflict, invalid, tooLarge, interrupted, busy, keyChanged, unavailable
}

/// An explicit allowlist, independent of local preferences, Bluetooth credentials and backups.
struct NearbyReport: Codable, Sendable {
    let ids: [UUID]
    let name: String
    let revision: UInt64
    let separate: Bool
    var metadata: Archive
    let blocks: [Data]

    init(_ machine: MachineProfile, blocks: [Data]) {
        ids = machine.reportIDs.sorted { $0.uuidString < $1.uuidString }
        name = machine.name
        revision = machine.nameRevision ?? 0
        separate = machine.keepSeparate == true
        metadata = machine.archive
        metadata.nights = []
        self.blocks = blocks
    }

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    /// Pick the same winner regardless of which device initiated the exchange.
    /// Never add two reports of the same machine/day or sum their usage.
    static func merge(_ a: Archive, _ b: Archive) throws -> Archive {
        guard a.source == b.source, a.zone == b.zone, a.device == b.device,
              !a.isSample, !b.isSample else { throw NearbyFailure.conflict }
        if a == b { return a }
        var left = a, right = b
        left.nights = []
        right.nights = []
        let encoder = encoder()
        let preferRight: Bool
        if a.created == b.created {
            preferRight = try encoder.encode(left).lexicographicallyPrecedes(encoder.encode(right))
        } else { preferRight = a.created < b.created }
        var result = preferRight ? right : left
        var days = Dictionary(uniqueKeysWithValues: a.nights.map { ($0.day, $0) })
        for night in b.nights {
            guard let old = days[night.day] else { days[night.day] = night; continue }
            if old == night { continue }
            func rank(_ n: Night) -> (Int, Int, Int, Int, Int) {
                (n.minutes > 0 ? 1 : 0, n.provisional == true ? 0 : 1, n.minutes,
                 n.timeline?.count ?? 0, (n.metrics?.count ?? 0) + (n.score == nil ? 0 : 1))
            }
            let useNew: Bool
            if result.source == TravelPAP.source, a.created != b.created {
                useNew = preferRight
            } else if AirMiniDashboard.canExtend(result), old.dashboardEdit != night.dashboardEdit {
                useNew = (night.dashboardEdit ?? .distantPast) > (old.dashboardEdit ?? .distantPast)
            } else if rank(old) != rank(night) { useNew = rank(old) < rank(night) }
            else if a.created != b.created { useNew = preferRight }
            else { useNew = try encoder.encode(old).lexicographicallyPrecedes(encoder.encode(night)) }
            var best = useNew ? night : old
            let other = useNew ? old : night
            if result.source == Prisma.source {
                days[night.day] = Prisma.merge(other, best)
                continue
            }
            if result.source == TravelPAP.source { best = best.retainingTravelDetails(from: other) }
            if result.source == AirSenseSummary.source && !best.intervals.isEmpty {
                best.retainSamples(from: other)
            } else if best.traces == nil && best.minutes == other.minutes && best.timeline == other.timeline {
                best.traces = other.traces
            }
            if best.airflow == nil && best.recordedIntervals == other.recordedIntervals {
                best.airflow = other.airflow
            }
            days[night.day] = best
        }
        result.nights = days.values.sorted { $0.day < $1.day }
        if result.source == Prisma.source {
            guard a.prismaID == nil || b.prismaID == nil || a.prismaID == b.prismaID else { throw Transfer.Problem.invalid }
            result.prismaID = a.prismaID ?? b.prismaID
        }
        if result.airSenseCard != nil || result.source == Prisma.source { _ = try Transfer.backup(result) }
        return try Transfer.validated(result)
    }
}

struct NearbyIndex: Codable, Sendable {
    let version: Int
    let reports: [NearbyReport]
    var cached: [Data] = []

    func checked() throws -> [Data] {
        guard version == 1 else { throw NearbyFailure.incompatible }
        guard reports.count <= 256, cached.count <= 4096, cached.allSatisfy({ $0.count == 32 })
        else { throw NearbyFailure.tooLarge }
        var seen = Set<UUID>()
        var blocks = [Data]()
        for report in reports {
            let ids = Set(report.ids)
            guard (1...128).contains(ids.count), report.ids.count == ids.count, seen.isDisjoint(with: ids),
                  !report.name.isEmpty, report.name.count <= 128, report.revision < UInt64.max - 1,
                  !report.metadata.isSample, report.metadata.nights.isEmpty, !report.blocks.isEmpty,
                  report.blocks.allSatisfy({ $0.count == 32 }),
                  Set(report.blocks).count == report.blocks.count else { throw NearbyFailure.invalid }
            seen.formUnion(ids)
            blocks += report.blocks
            guard blocks.count <= 100_000 else { throw NearbyFailure.tooLarge }
        }
        var unique = Set<Data>()
        return blocks.filter { unique.insert($0).inserted }
    }
}

#if canImport(CryptoKit)
/// Verified blocks survive a dropped connection in memory. This cache never
/// writes a second copy of a report to disk, and is discarded on lock or opt-out.
actor NearbyResume {
    private var verified = [Data: Data]()
    private var bytes = 0

    func keep(_ data: Data, digest: Data) throws {
        guard Data(SHA256.hash(data: data)) == digest else { throw NearbyFailure.invalid }
        guard verified[digest] == nil, verified.count < 4096,
              bytes + data.count <= 32 * 1024 * 1024 else { return }
        verified[digest] = data
        bytes += data.count
    }

    func snapshot() -> [Data: Data] { verified }

    func clear() {
        verified.removeAll()
        bytes = 0
    }
}

/// Fixed calendar buckets keep older blocks identical when a new night is imported.
/// All digests and metadata travel inside the authenticated connection.
struct NearbySnapshot: Sendable {
    static let maxBytes = 2 * Transfer.limit
    static let maxIndex = 8 * 1024 * 1024
    let index: NearbyIndex
    let blocks: [Data: Data]

    init(_ book: MachineLibrary) throws {
        let encoder = NearbyReport.encoder()
        var reports = [NearbyReport]()
        var contents = [Data: Data]()
        var total = 0
        for machine in book.machines {
            try Task.checkCancellation()
            guard !machine.archive.isSample else { throw NearbyFailure.invalid }
            let weeks = Dictionary(grouping: machine.archive.nights) {
                Int(floor($0.day.value.timeIntervalSinceReferenceDate / (7 * 86400)))
            }
            var hashes = [Data]()
            for week in weeks.keys.sorted() {
                try Task.checkCancellation()
                let data = try encoder.encode(weeks[week] ?? [])
                total += data.count
                guard data.count <= Transfer.limit, total <= Self.maxBytes else { throw NearbyFailure.tooLarge }
                let digest = Data(SHA256.hash(data: data))
                hashes.append(digest)
                contents[digest] = data
            }
            reports.append(NearbyReport(machine, blocks: hashes))
        }
        index = NearbyIndex(version: 1, reports: reports)
        _ = try index.checked()
        blocks = contents
    }

    func merging(_ remote: NearbyIndex, received: [Data: Data], into book: MachineLibrary) throws -> MachineLibrary {
        _ = try remote.checked()
        var result = book
        var total = 0
        for report in remote.reports {
            var archive = report.metadata
            for digest in report.blocks {
                try Task.checkCancellation()
                guard let payload = blocks[digest] ?? received[digest] else { throw NearbyFailure.invalid }
                total += payload.count
                guard total <= Self.maxBytes else { throw NearbyFailure.tooLarge }
                guard Data(SHA256.hash(data: payload)) == digest else { throw NearbyFailure.invalid }
                let nights = try JSONDecoder().decode([Night].self, from: payload)
                guard !nights.isEmpty else { throw NearbyFailure.invalid }
                archive.nights += nights
            }
            try result.mergeNearby(report, archive: Transfer.validated(archive))
        }
        // Refuse a union that couldn't be sent back on the next exchange.
        if result != book { _ = try NearbySnapshot(result) }
        return result
    }
}
#endif
