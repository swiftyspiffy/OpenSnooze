import SwiftUI

struct CreditsView: View {
    var body: some View {
        List {
            Section {
                credit("AirSense 11", String(localized: "Bluetooth reader"), "antenna.radiowaves.left.and.right", .lagoon) {
                    Text("OpenSnooze uses its own Swift reader. We adapted the Bluetooth protocol and report decoder from Marcelo Oliveira de Araujo’s community project, hass-resmed-airsense.")
                    project(String(localized: "Protocol project"), "https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354")
                    notice(String(localized: "MIT License"), "AirSenseNotices", part: .airSense)
                }
                credit("Löwenstein prisma", String(localized: "Bluetooth reader"), "sdcard", .seafoam) {
                    project("HMS Homelab · HMS-CPAP", "https://github.com/hms-homelab/hms-cpap/tree/93c8dfadcfec2dcaded4ce93c622116420eb625a")
                    project("prisma JOURNAL", "https://www.prismajournal.com/")
                }
                credit("DreamStation 2", String(localized: "Bluetooth reader"), "antenna.radiowaves.left.and.right", .lagoon) {
                    project("HMS Homelab · cpapdash-ds2-ble", "https://github.com/hms-homelab/cpapdash-ds2-ble/tree/v0.1.2")
                    project("HMS Homelab · hms-cpapdash-parser", "https://github.com/hms-homelab/hms-cpapdash-parser/tree/e3341bd0cd5fe961051c2f7980374182d1d13656")
                    notice(String(localized: "MIT License"), "DreamStationNotices")
                }
                credit("Transcend Micro", String(localized: "Bluetooth reader"), "airplane", .chartIndigo) {
                    Text("We wrote OpenSnooze’s Swift reader for the Transcend Micro. It uses Apple’s Core Bluetooth framework to connect to the machine and read its session log.")
                    Text("We used sjbowden’s public protocol notes to interpret the records. OpenSnooze doesn’t include a Transcend SDK or code library from that project.")
                    project(String(localized: "Protocol notes by sjbowden"), "https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md")
                }
                #if !targetEnvironment(macCatalyst)
                credit("AirMini", String(localized: "Bluetooth reader"), "antenna.radiowaves.left.and.right", .chartIndigo) {
                    project("AirMiniKit", "https://github.com/psychoticbeef/AirMiniKit")
                    project("libairmini", "https://github.com/psychoticbeef/libairmini")
                    notice("AirMiniKit · libairmini · BSD-2-Clause", "AirMiniNotices")
                }
                #endif
            } header: {
                Text("Machine connections")
            } footer: {
                Text("OpenSnooze is an independent community project. We build the interface. We don’t own, develop or manufacture the machines it works with.")
            }

            Section("Software libraries") {
                credit("BigInt", "6.0.1 · MIT", "number", .chartIndigo) {
                    Text("BigInt handles the large numbers used to verify an AirSense 11 connection.")
                    project(String(localized: "BigInt on GitHub"), "https://github.com/attaswift/BigInt")
                    notice(String(localized: "MIT License"), "AirSenseNotices", part: .bigInt)
                }
                credit("swift-mqtt", "1.5.2 · Apache 2.0", "house", .lagoon) {
                    Text("This library sends the updates you choose to your smart home using MQTT.")
                    project(String(localized: "swift-mqtt on GitHub"), "https://github.com/emqx/swift-mqtt")
                    notice(String(localized: "Apache License 2.0"), "MQTTNotices")
                }
                credit("swift-promise", "2.3.0 · Apache 2.0", "arrow.triangle.2.circlepath", .chartAmber) {
                    Text("The MQTT library uses swift-promise to keep track of work that finishes later.")
                    project(String(localized: "swift-promise on GitHub"), "https://github.com/sutext/swift-promise")
                    notice(String(localized: "Apache License 2.0"), "MQTTNotices")
                }
            }
            Section("Design") {
                credit("Manrope", String(localized: "App Store typography · SIL OFL 1.1"), "textformat", .chartRose) {
                    Text("The captions in our App Store images and previews use Manrope by the Manrope Project Authors. OpenSnooze uses system fonts in the app.")
                    project(String(localized: "Manrope on Google Fonts"), "https://fonts.google.com/specimen/Manrope")
                    notice(String(localized: "SIL Open Font License 1.1"), "ManropeLicense")
                }
                credit(String(localized: "Apple design resources"), String(localized: "Symbols and device frames"), "paintpalette", .chartIndigo) {
                    Text("OpenSnooze uses SF Symbols in its interface and Apple device frames in its App Store images. These resources belong to Apple and have separate terms of use.")
                    project(String(localized: "SF Symbols"), "https://developer.apple.com/sf-symbols/")
                    project(String(localized: "Apple Design Resources"), "https://developer.apple.com/design/resources/")
                    project(String(localized: "Marketing guidelines"), "https://developer.apple.com/app-store/marketing/guidelines/")
                }
            }
        }
        .fitVerticalScroll()
        .navigationTitle("Licenses & credits")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func credit(_ name: String, _ subtitle: String, _ icon: String, _ color: Color,
                        @ViewBuilder detail: @escaping () -> some View) -> some View {
        NavigationLink {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Label(name, systemImage: icon).font(.title2.bold()).foregroundStyle(color)
                        .accessibilityAddTraits(.isHeader)
                    detail()
                }
                .frame(maxWidth: 620, alignment: .leading).padding()
                .frame(maxWidth: .infinity)
            }
            .fitVerticalScroll()
            .navigationTitle("Credits")
            .navigationBarTitleDisplayMode(.inline)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.title3.weight(.semibold)).foregroundStyle(color)
                    .frame(width: 40, height: 40).background(color.opacity(0.12), in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(name).font(.headline)
                    Text(subtitle).font(.subheadline).foregroundStyle(Color.detailText)
                }
            }.padding(.vertical, 4)
        }
    }

    private func project(_ title: String, _ url: String) -> some View {
        Link(destination: URL(string: url)!) {
            Label(title, systemImage: "arrow.up.right.square").frame(minHeight: 44)
        }
    }

    private enum Part { case all, airSense, bigInt }

    @ViewBuilder private func notice(_ title: String, _ resource: String, part: Part = .all) -> some View {
        Divider()
        Text(title).font(.headline).accessibilityAddTraits(.isHeader)
        if let file = Bundle.main.url(forResource: resource, withExtension: "txt"),
           let contents = try? String(contentsOf: file, encoding: .utf8) {
            Text(verbatim: licenseText(contents, part)).font(.callout).textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            Text("This notice couldn’t be opened. You can also find the license on the project page.")
        }
    }

    // The shared release notice contains two separate MIT licenses. Preserve
    // both if the format ever changes so a contributor's copyright stays visible.
    private func licenseText(_ contents: String, _ part: Part) -> String {
        guard let boundary = contents.range(of: "\nBigInt ") else { return contents }
        switch part {
        case .all: return contents
        case .airSense: return String(contents[..<boundary.lowerBound])
        case .bigInt: return String(contents[contents.index(after: boundary.lowerBound)...])
        }
    }
}
