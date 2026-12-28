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
    #expect(AirMiniGATT.label(for: "RMD123456") == "ResMed 123456")
    #expect(AirMiniGATT.label(for: "RMD speaker") == nil)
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

@Test func airMiniAccessoryRequiresRPCRegardlessOfPublishedOrder() {
    let rpc = "com.resmed.rpc", setup = "au.com.resmed.simplicity"
    #expect(AirMiniAccessory.identify(protocols: [], resMed: false) == .unavailable)
    #expect(AirMiniAccessory.identify(protocols: [], resMed: true) == .empty)
    #expect(AirMiniAccessory.identify(protocols: ["unrelated"], resMed: true) == .unsupported)
    #expect(AirMiniAccessory.identify(protocols: [setup], resMed: false) == .simplicityOnly)
    for names in [[rpc], [rpc, setup], [setup, rpc]] {
        #expect(AirMiniAccessory.identify(protocols: names, resMed: false) == .rpc)
    }
}

@Test func airMiniBothStreamsMustOpenBeforeOneAuthorizationAttempt() {
    for (first, second) in [("in","out"), ("out","in")] {
        var streams = AirMiniAccessory.Streams()
        let notices = ["session open on com.resmed.rpc", "stream open (\(first))", "stream open (\(first))",
                       "stream error: ignored", "stream open (\(second))", "stream open (\(second))"]
        let changes = notices.map { streams.opened($0) }
        #expect(changes == [false, false, false, false, true, false])
        #expect(streams.ready)
    }
}

@Test func airMiniOptionalDetailsOnlyExposeKnownStatesAndSoftwareVersions() {
    typealias Info = AirMiniAccessory.Details
    let version = #"{"FlowGenerator":{"IdentificationProfiles":{"Software":{"ApplicationIdentifier":"1.23.45"},"Product":{"UniversalIdentifier":"private"}}}}"#
    #expect(Info.software(version) == "1.23.45")
    #expect(Info.software(version.replacingOccurrences(of: "1.23.45", with: "private")) == nil)
    #expect(Info.status(#"{"FGState":"Standby","SerialNumber":123}"#) == .standby)
    #expect(Info.status(#"{"FGState":"Therapy"}"#) == .therapy)
    #expect(Info.status(#"{"FGState":"MaskFit"}"#) == .maskFit)
    #expect(Info.status(#"{"FGState":7}"#) == nil)
    #expect(Info.status(#"{"FGState":"unexpected"}"#) == nil)
}
#endif
