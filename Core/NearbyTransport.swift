#if canImport(Network) && canImport(CryptoKit)
import Foundation
import Network
import Security

/// Network.framework supplies mutual authentication and record encryption. No
/// report identifiers are advertised, or sent before the negotiated cipher check.
struct NearbyTransport: Sendable {
    static let service = "_opensnooze._tcp"
    private static let hello = Data("OpenSnooze/1".utf8)
    private static let receipt = Data("Saved/1".utf8)
    private static let cipher = tls_ciphersuite_t(rawValue: UInt16(TLS_PSK_WITH_AES_128_GCM_SHA256))!
    let connection: NWConnection
    let phone: Bool
    var resume = NearbyResume()

    static func parameters(key: Data) throws -> NWParameters {
        guard key.count == 32 else { throw NearbyFailure.unavailable }
        let options = NWProtocolTLS.Options()
        let tls = options.securityProtocolOptions
        sec_protocol_options_set_min_tls_protocol_version(tls, .TLSv12)
        sec_protocol_options_set_max_tls_protocol_version(tls, .TLSv12)
        sec_protocol_options_append_tls_ciphersuite(tls, cipher)
        sec_protocol_options_add_pre_shared_key(tls, key.withUnsafeBytes { DispatchData(bytes: $0) as dispatch_data_t },
                                                hello.withUnsafeBytes { DispatchData(bytes: $0) as dispatch_data_t })
        let tcp = NWProtocolTCP.Options()
        tcp.connectionTimeout = 10
        let params = NWParameters(tls: options, tcp: tcp)
        params.includePeerToPeer = true
        params.prohibitedInterfaceTypes = [.cellular]
        return params
    }

    struct Revisions: Equatable, Sendable {
        let local: UUID
        let peer: UUID
    }

    /// Exactly one reader and writer on a link. Each side must save a complete
    /// validated change before sending an acknowledgement. Lost receipts are safe to retry.
    func exchange(book: MachineLibrary, revision: UUID, previous: Revisions? = nil,
                  commit: @escaping @Sendable (MachineLibrary) async throws -> Void) async throws -> Revisions {
        let watchdog = Task {
            try await Task.sleep(for: .seconds(previous == nil ? 120 : 90))
            connection.forceCancel()
        }
        defer { watchdog.cancel() }
        return try await withTaskCancellationHandler {
            if previous == nil {
                guard try await swap(Self.hello, limit: 32) == Self.hello else { throw NearbyFailure.incompatible }
                guard let metadata = connection.metadata(definition: NWProtocolTLS.definition) as? NWProtocolTLS.Metadata,
                      sec_protocol_metadata_get_negotiated_tls_ciphersuite(metadata.securityProtocolMetadata) == Self.cipher
                else { throw NearbyFailure.unavailable }
            }
            let token = try await swap(Data(revision.uuidString.utf8), limit: 36)
            guard let peer = UUID(uuidString: String(decoding: token, as: UTF8.self)) else { throw NearbyFailure.invalid }
            let pair = Revisions(local: revision, peer: peer)
            if pair == previous { return pair }

            let local = try NearbySnapshot(book)
            let cached = await resume.snapshot()
            var offered = local.index
            offered.cached = Array(cached.keys)
            let theirs = try await swap(NearbyReport.encoder().encode(offered), limit: NearbySnapshot.maxIndex)
            let remote = try JSONDecoder().decode(NearbyIndex.self, from: theirs)
            let hashes = try remote.checked()
            let known = Set(hashes).union(remote.cached)
            let outgoing = try local.index.checked().filter { !known.contains($0) }
            let incoming = hashes.filter { local.blocks[$0] == nil && cached[$0] == nil }
            if !phone { try await sendBlocks(outgoing, from: local) }
            var received = cached
            var remaining = NearbySnapshot.maxBytes
            for hash in incoming {
                let data = try await receive(limit: min(Transfer.limit, remaining))
                remaining -= data.count
                try await resume.keep(data, digest: hash)
                received[hash] = data
            }
            if phone { try await sendBlocks(outgoing, from: local) }
            let merged = try local.merging(remote, received: received, into: book)
            try Task.checkCancellation()
            try await commit(merged)
            guard try await swap(Self.receipt, limit: 32) == Self.receipt else { throw NearbyFailure.interrupted }
            await resume.clear()
            return pair
        } onCancel: {
            connection.forceCancel()
        }
    }

    private func sendBlocks(_ hashes: [Data], from snapshot: NearbySnapshot) async throws {
        for hash in hashes {
            guard let data = snapshot.blocks[hash] else { throw NearbyFailure.invalid }
            try await send(data, limit: Transfer.limit)
        }
    }

    private func swap(_ outgoing: Data, limit: Int) async throws -> Data {
        if !phone { try await send(outgoing, limit: limit) }
        let incoming = try await receive(limit: limit)
        if phone { try await send(outgoing, limit: limit) }
        return incoming
    }

    private func send(_ data: Data, limit: Int) async throws {
        try Task.checkCancellation()
        guard !data.isEmpty, data.count <= limit else { throw NearbyFailure.tooLarge }
        var size = UInt32(data.count).bigEndian
        let prefix = withUnsafeBytes(of: &size) { Data($0) }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.send(content: prefix + data, completion: .contentProcessed { error in
                if let error { continuation.resume(throwing: error) }
                else { continuation.resume() }
            })
        }
    }

    private func receive(limit: Int) async throws -> Data {
        let prefix = try await read(4)
        let length = prefix.reduce(0) { $0 * 256 + Int($1) }
        guard length > 0, length <= limit else { throw NearbyFailure.tooLarge }
        return try await read(length)
    }

    private func read(_ count: Int) async throws -> Data {
        var result = Data()
        while result.count < count {
            try Task.checkCancellation()
            let remaining = count - result.count
            let part: Data = try await withCheckedThrowingContinuation { continuation in
                connection.receive(minimumIncompleteLength: min(remaining, 4096),
                                   maximumLength: min(remaining, 256 * 1024)) { data, _, _, error in
                    if let error { continuation.resume(throwing: error) }
                    else if let data, !data.isEmpty { continuation.resume(returning: data) }
                    else { continuation.resume(throwing: NearbyFailure.interrupted) }
                }
            }
            result.append(part)
        }
        return result
    }
}
#endif
