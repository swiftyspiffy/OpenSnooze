import Foundation

/// Only the RPC service is supported by the pinned AirMiniKit transport.
/// Discovery and the optional Core Bluetooth survey are independent.
enum AirMiniAccessory: Equatable {
    case unavailable, empty, simplicityOnly, unsupported, rpc

    static func identify(protocols: [String], resMed: Bool) -> Self {
        if protocols.contains("com.resmed.rpc") { return .rpc }
        if protocols.contains("au.com.resmed.simplicity") { return .simplicityOnly }
        guard resMed else { return .unavailable }
        return protocols.isEmpty ? .empty : .unsupported
    }

    var message: String {
        switch self {
        case .empty: String(localized: "iOS found the accessory but hasn’t listed its protocols. Wait a few seconds and search again.", table: "AirMini")
        case .simplicityOnly: String(localized: "iOS lists Simplicity without the AirMini data protocol. Try a Dashboard screenshot.", table: "AirMini")
        case .unsupported: String(localized: "This accessory doesn’t offer the AirMini data protocol.", table: "AirMini")
        case .unavailable, .rpc: String(localized: "No AirMini is available to OpenSnooze. Close the AirMini app and try again, or use a Dashboard screenshot.", table: "AirMini")
        }
    }

    /// EATransport 0.1.0 reports the two openCompleted callbacks through
    /// onLog. Discard every other string, including underlying error text.
    struct Streams {
        private var input = false
        private var output = false
        var ready: Bool { input && output }

        mutating func opened(_ notice: String) -> Bool {
            guard !ready else { return false }
            switch notice {
            case "stream open (in)": input = true
            case "stream open (out)": output = true
            default: return false
            }
            return ready
        }
    }

    /// A separate, owner-initiated check. Extract only the display fields.
    struct Details {
        enum State: String, Decodable {
            case standby = "Standby", therapy = "Therapy", maskFit = "MaskFit"

            var title: String {
                switch self {
                case .standby: String(localized: "Standby")
                case .therapy: String(localized: "Therapy")
                case .maskFit: String(localized: "Mask fit test")
                }
            }
        }
        let version: String?
        let state: State?

        static func software(_ result: String) -> String? {
            guard result.utf8.count <= 256 * 1024,
                  let object = try? JSONSerialization.jsonObject(with: Data(result.utf8)) as? [String: Any],
                  let flow = object["FlowGenerator"] as? [String: Any],
                  let profiles = flow["IdentificationProfiles"] as? [String: Any],
                  let software = profiles["Software"] as? [String: Any],
                  let value = software["ApplicationIdentifier"] as? String,
                  value.wholeMatch(of: /[0-9]{1,5}(?:\.[0-9]{1,5}){1,4}/) != nil else { return nil }
            return value
        }

        static func status(_ result: String) -> State? {
            struct Snapshot: Decodable { let FGState: State }
            guard result.utf8.count <= 512 * 1024 else { return nil }
            return try? JSONDecoder().decode(Snapshot.self, from: Data(result.utf8)).FGState
        }
    }
}

#if canImport(CoreBluetooth)
import CoreBluetooth

/// The only data that can leave the compatibility check. Never pass a peripheral,
/// its name/identifier, advertisement payload, or characteristic values here.
struct AirMiniGATT {
    enum Source: String, Hashable {
        case advertisement = "Nearby advertisement"
        case connected = "System connection"
    }

    struct Attribute {
        let uuid: CBUUID
        let properties: CBCharacteristicProperties

        var details: String {
            let flags: [(CBCharacteristicProperties, String)] = [
                (.read, "read"), (.write, "write"), (.writeWithoutResponse, "write without response"),
                (.notify, "notify"), (.indicate, "indicate"), (.broadcast, "broadcast"),
                (.authenticatedSignedWrites, "signed writes"), (.extendedProperties, "extended"),
                (.notifyEncryptionRequired, "encrypted notify"), (.indicateEncryptionRequired, "encrypted indicate")
            ]
            let names = flags.compactMap { properties.contains($0.0) ? $0.1 : nil }
            return "\(uuid.uuidString) [\(names.joined(separator: ", "))]"
        }
    }

    struct Service {
        let uuid: CBUUID
        // nil means discovery failed for this service. Empty means no visible characteristics.
        let attributes: [Attribute]?

        /// A possible request/reply shape only. Never use it to select a protocol
        /// or send a command. A standard service like Service Changed is not a match.
        var possibleChannel: Bool {
            guard let attributes else { return false }
            if uuid.data.count == 2, uuid.uuidString.hasPrefix("18") { return false }
            return attributes.contains { !$0.properties.intersection([.write, .writeWithoutResponse]).isEmpty }
                && attributes.contains { !$0.properties.intersection([.notify, .indicate]).isEmpty }
        }
    }

    let sources: Set<Source>
    let services: [Service]
    var incomplete: Bool { services.contains { $0.attributes == nil } }
    var possibleChannel: Bool { services.contains { $0.possibleChannel } }

    var details: String {
        var lines = ["OpenSnooze AirMini compatibility check", sources.map(\.rawValue).sorted().joined(separator: ", "),
                     incomplete ? "Partial GATT listing" : "GATT listing visible to iOS"]
        if services.isEmpty { lines.append("No services exposed") }
        for service in services.sorted(by: { $0.uuid.uuidString < $1.uuid.uuidString }) {
            lines.append("Service \(service.uuid.uuidString)")
            guard let attributes = service.attributes else {
                lines.append("  Discovery incomplete")
                continue
            }
            if attributes.isEmpty { lines.append("  No visible characteristics") }
            lines += attributes.map(\.details).sorted().map { "  " + $0 }
        }
        return lines.joined(separator: "\n")
    }

    // ResMed also uses its brand followed by six serial digits. This local
    // display hint is not model identification. Always ask the owner to choose.
    static func label(for name: String?) -> String? {
        guard let name else { return nil }
        let compact = name.lowercased().filter { !" -_".contains($0) }
        for prefix in ["resmedairmini", "airmini", "resmed", "rmd"] where compact.hasPrefix(prefix) {
            let suffix = compact.dropFirst(prefix.count)
            let mini = prefix.contains("airmini")
            if mini && suffix.isEmpty { return "AirMini" }
            guard suffix.count == 6, suffix.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
            return (mini ? "AirMini " : "ResMed ") + suffix
        }
        return nil
    }
}
#endif
