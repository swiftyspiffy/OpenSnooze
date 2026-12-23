import Foundation

#if canImport(CommonCrypto)
enum AirSenseState: String {
    case therapy = "Therapy", running = "Running", standby = "Standby", idle = "Idle"
    case maskFit = "MaskFit", testDrive = "TestDrive", unknown

    var active: Bool? {
        switch self {
        case .therapy, .running: true
        case .standby, .idle: false
        case .maskFit, .testDrive, .unknown: nil
        }
    }
}

/// A single outstanding RPC keeps replies ordered. Events and summary fragments
/// can arrive at any time, including before the corresponding pull reply.
struct AirSenseSession {
    typealias Object = [String: Any]
    enum Action {
        case write(Data), enterCode, save(AirSenseKey), status(AirSenseState), ready
        case readings(LiveReadings), stream(Bool), streamUnavailable
        case progress(Int), summary(Data, incomplete: Bool)
    }
    struct Challenge: Sendable {
        let exchange: AirSenseExchange
        let server: Data
        let salt: Data

        func proof(for code: String) throws -> AirSenseExchange.Proof {
            try exchange.proof(code: code, serverKey: server, salt: salt)
        }
    }
    private enum Step {
        case stream(Bool)
        case initial, exchange(AirSenseExchange), confirm(AirSenseExchange.Proof)
        case request(AirSenseKey), check(AirSenseCipher), subscribe, get, startSpool, pull
    }
    private var step = Step.initial
    private var requestID = 1
    private var cipher: AirSenseCipher?
    private var decoder = AirSenseFrame.Decoder()
    private var spool: Spool?
    private(set) var challenge: Challenge?
    private(set) var ready = false

    mutating func pair(_ exchange: AirSenseExchange) throws -> Action {
        guard case .initial = step else { throw AirSenseError.pairing }
        return try request(.exchange(exchange), "StartKeyExchange", ["clientPk": exchange.publicKey.airHex])
    }

    mutating func confirm(_ proof: AirSenseExchange.Proof) throws -> Action {
        guard challenge != nil else { throw AirSenseError.pairing }
        challenge = nil
        return try request(.confirm(proof), "ConfirmKeyExchange", ["clientConfirmation": proof.confirmation.airHex])
    }

    mutating func reconnect(_ key: AirSenseKey) throws -> Action {
        guard case .initial = step else { throw AirSenseError.rejected }
        return try request(.request(key), "RequestSession", ["clientId": key.clientID])
    }

    mutating func stream(_ on: Bool) throws -> Action {
        guard ready else { throw AirSenseError.refused }
        let params: Object = ["dataIds": on ? LiveReadings.ids : [], "sampleIntervalMs": 5000, "reportIntervalMs": 5000]
        return try request(.stream(on), "StartStream", params)
    }

    mutating func refresh() throws -> Action {
        guard ready else { throw AirSenseError.refused }
        return try request(.get, "Get", ["FGState"])
    }

    mutating func readNights(now: Date = .now, automatic: Bool = false) throws -> Action {
        guard ready else { throw AirSenseError.refused }
        // Cover a reporting-day boundary and a delayed reconnection without
        // transferring two weeks of history each time the user takes a break.
        let days: TimeInterval = automatic ? 3 : 14
        let since = now.addingTimeInterval(-days * 86_400).ISO8601Format().replacingOccurrences(of: "Z", with: ".000Z")
        let params: Object = ["maxSpoolSize": 65535, "spoolAddress": ["Summary": ["fromDateTime": since]]]
        return try request(.startSpool, "StartSpool", params)
    }

    /// A negative reply or an empty log ends this request, not the live
    /// subscription. Late fragments must not complete a subsequent request.
    mutating func finishUnavailableRead() {
        switch step {
        case .startSpool, .pull:
            spool = nil
            ready = true
        default: break
        }
    }

    private mutating func request(_ next: Step, _ method: String, _ params: Any) throws -> Action {
        ready = false
        step = next
        if cipher != nil { requestID += 1 }
        let rpc: Object = ["id": requestID, "jsonrpc": cipher == nil ? "2.0" : "1.0", "method": method, "params": params]
        let json = try JSONSerialization.data(withJSONObject: rpc, options: [.withoutEscapingSlashes])
        let payload = try cipher?.encrypt(json) ?? json
        return .write(try AirSenseFrame(kind: cipher == nil ? .app : .appSecure, payload: payload).encoded())
    }

    mutating func receive(_ chunk: Data) throws -> [Action] {
        var actions = [Action]()
        for frame in try decoder.receive(chunk) {
            let json: Data
            switch (frame.kind, cipher) {
            case (.device, nil): json = frame.payload
            case (.deviceSecure, let cipher?): json = try cipher.decrypt(frame.payload)
            default: continue // Never accept plaintext results or events in an open session.
            }
            guard let message = try JSONSerialization.jsonObject(with: json) as? Object else { throw AirSenseError.malformed }
            if let method = message["method"] as? String {
                guard cipher != nil, message["id"] == nil, let params = message["params"] as? Object else { continue }
                if method == "EventNotification", params["dataId"] as? String == "FGState",
                   let events = params["events"] as? [Object] {
                    for event in events { actions.append(.status(Self.state(event["value"]))) }
                } else if method == "StreamData", let groups = params["data"] as? [Object],
                          let readings = LiveReadings(groups) {
                    actions.append(.readings(readings))
                } else if method == "SpoolFragment", let id = params["spoolId"] as? Int, id == spool?.id {
                    try spool?.append(params)
                    actions += finishOrWait()
                }
            } else if message["id"] as? Int == requestID, !ready, challenge == nil {
                actions += try reply(message)
            }
        }
        return actions
    }

    private static func state(_ value: Any?) -> AirSenseState {
        AirSenseState(rawValue: value as? String ?? "") ?? .unknown
    }

    private mutating func reply(_ message: Object) throws -> [Action] {
        if let error = message["error"], !(error is NSNull) {
            switch step {
            case .stream:
                ready = true
                return [.streamUnavailable, .ready]
            case .confirm: throw AirSenseError.code
            case .request, .check:
                if (error as? Object)?["code"] as? Int == -11005 { throw AirSenseError.rejected }
                throw AirSenseError.refused
            default: throw AirSenseError.refused
            }
        }
        guard let result = message["result"] else { throw AirSenseError.malformed }
        let fields = result as? Object ?? [:]
        func hex(_ name: String) throws -> Data { try Data(airHex: fields[name] as? String ?? "") }
        var actions = [Action]()
        switch step {
        case .stream(let on):
            ready = true
            return [.stream(on), .ready]
        case .initial: throw AirSenseError.malformed
        case .exchange(let exchange):
            challenge = try Challenge(exchange: exchange, server: hex("serverPk"), salt: hex("salt"))
            return [.enterCode]
        case .confirm(let proof):
            let key = try proof.verified(clientID: fields["clientId"] as? String ?? "", confirmation: hex("serverConfirmation"))
            cipher = try AirSenseCipher(key, nonce: hex("nonce"))
            actions.append(.save(key))
        case .request(let key):
            let next = try AirSenseCipher(key, nonce: hex("nonce"))
            let answer = try key.response(to: hex("challenge"))
            return [try request(.check(next), "CheckSessionIntegrity", ["response": answer])]
        case .check(let next):
            guard fields["confirmation"] as? Bool == true else { throw AirSenseError.rejected }
            cipher = next
        case .subscribe:
            return [try request(.get, "Get", ["FGState"])]
        case .get:
            ready = true
            return [.status(Self.state(fields["FGState"])), .ready]
        case .startSpool:
            guard let id = fields["spoolId"] as? Int, id >= 0 else { throw AirSenseError.malformed }
            spool = Spool(id: id)
            return [try request(.pull, "PullSpoolFragments", ["maxFragmentSize": 2808, "maxNotifications": 0, "spoolId": id])]
        case .pull:
            spool?.acknowledged = true
            return finishOrWait()
        }
        actions.append(try request(.subscribe, "SubscribeEvent", ["dataIds": ["FGState"]]))
        return actions
    }

    private mutating func finishOrWait() -> [Action] {
        guard let spool else { return [] }
        guard spool.acknowledged, spool.complete else { return [.progress(spool.data.count)] }
        self.spool = nil
        ready = true
        return [.summary(spool.data, incomplete: spool.more)]
    }

    private struct Spool {
        let id: Int
        var acknowledged = false
        var complete = false
        var more = false
        var data = Data()
        var sequence = 0
        mutating func append(_ fragment: Object) throws {
            let status = fragment["status"] as? String ?? ""
            guard !complete, sequence < 1024, (fragment["seq"] ?? 0) as? Int == sequence,
                  let text = (fragment["data"] ?? "") as? String, let chunk = Data(base64Encoded: text),
                  chunk.count <= 2824, data.count + chunk.count <= 65535 else { throw AirSenseError.lostFragment }
            if status == "ERROR_DATA_UNAVAILABLE" { throw AirSenseError.noHistory }
            guard !status.hasPrefix("ERROR") else { throw AirSenseError.lostFragment }
            sequence += 1
            data.append(chunk)
            complete = status.hasPrefix("SPOOL_COMPLETE")
            more = status == "SPOOL_COMPLETE_MORE_DATA_PENDING"
        }
    }
}
#endif
