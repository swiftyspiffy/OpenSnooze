#if canImport(CoreBluetooth)
import CoreBluetooth
import Foundation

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
        for prefix in ["resmedairmini", "airmini", "resmed"] where compact.hasPrefix(prefix) {
            let suffix = compact.dropFirst(prefix.count)
            let mini = prefix != "resmed"
            if mini && suffix.isEmpty { return "AirMini" }
            guard suffix.count == 6, suffix.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
            return (mini ? "AirMini " : "ResMed ") + suffix
        }
        return nil
    }
}
#endif
