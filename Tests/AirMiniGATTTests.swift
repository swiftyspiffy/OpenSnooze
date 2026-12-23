#if canImport(CoreBluetooth)
import CoreBluetooth
import Testing
@testable import TherapyCore

private func attribute(_ uuid: String, _ properties: CBCharacteristicProperties) -> AirMiniGATT.Attribute {
    .init(uuid: CBUUID(string: uuid), properties: properties)
}

private func service(_ uuid: String, _ attributes: [AirMiniGATT.Attribute]?) -> AirMiniGATT.Service {
    .init(uuid: CBUUID(string: uuid), attributes: attributes)
}

@Test func airMiniDiscoveryOnlyDisplaysRecognizableNames() {
    #expect(AirMiniGATT.label(for: "ResMed000012") == "ResMed 000012")
    #expect(AirMiniGATT.label(for: "resmed 123456") == "ResMed 123456")
    #expect(AirMiniGATT.label(for: "AirMini-123456") == "AirMini 123456")
    #expect(AirMiniGATT.label(for: "ResMed AirMini") == "AirMini")
    for name in ["", "AirSense 11", "ResMed AirSense 123456", "Other-123456", "ResMed", "AirMini speaker", "ResMed00001234"] {
        #expect(AirMiniGATT.label(for: name) == nil)
    }
    #expect(AirMiniGATT.label(for: nil) == nil)
}

@Test func airMiniGATTDoesNotTreatTheServiceIDAsProof() {
    let read = attribute("AB10", .read)
    let input = attribute("AB11", .notify)
    let output = attribute("AB12", .write)
    for channels in [[], [service("FD56", [read])],
                     [service("1801", [output, input])],
                     [service("1A700001-0000-1000-8000-00805F9B34FB", [read, input])],
                     [service("FD56", [input]), service("FD56", [output])]] {
        let report = AirMiniGATT(sources: [.connected], services: channels)
        #expect(!report.possibleChannel)
        #expect(!report.incomplete)
    }
}

@Test func airMiniGATTRecognizesACombinationOnlyWithinOneService() {
    let input = attribute("AB11", [.indicate, .indicateEncryptionRequired])
    let output = attribute("AB12", .writeWithoutResponse)
    let candidate = service("AABB1122-3344-5566-7788-99AABBCCDDEE", [output, input])
    let both = service("FD56", [attribute("AB10", [.write, .notify])])
    #expect(candidate.possibleChannel)
    #expect(both.possibleChannel)
    let report = AirMiniGATT(sources: [.advertisement, .connected], services: [candidate, service("180A", nil)])
    #expect(report.incomplete)
    #expect(report.possibleChannel)
    #expect(report.details.contains("encrypted indicate"))
    #expect(report.details.contains("Discovery incomplete"))
    #expect(report.details.contains("write without response"))
}

@Test func airMiniGATTReportIsLimitedToServiceMetadata() {
    let channel = service("FD56", [attribute("AB11", .notify), attribute("AB10", .write)])
    let standard = service("180A", [])
    let report = AirMiniGATT(sources: [.advertisement], services: [channel, standard])
    #expect(report.details == """
    OpenSnooze AirMini compatibility check
    Nearby advertisement
    GATT listing visible to iOS
    Service 180A
      No visible characteristics
    Service FD56
      AB10 [write]
      AB11 [notify]
    """)
    #expect(report.details == AirMiniGATT(sources: [.advertisement], services: [standard, channel]).details)
    #expect(AirMiniGATT(sources: [.connected], services: []).details.contains("No services exposed"))
}
#endif
