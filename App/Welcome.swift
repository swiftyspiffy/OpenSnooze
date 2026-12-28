import SwiftUI

struct Welcome: View {
    let library: Library
    @Binding var removing: Bool
    var preview = false
    var showingPrompt = false
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        Group {
            // Developer Settings supplies its own stack and Close button.
            if preview { landing }
            else { NavigationStack { landing } }
        }
        .helpTools(.welcome, placement: nil)
    }

    private var landing: some View {
        GeometryReader { space in
            let layout = WelcomeLayout(size: space.size, largeText: type.isAccessibilitySize)
            ReportPages(centered: true, singlePage: layout.stacked, maximumWidth: layout.stacked ? 922 : nil,
                        compactColumns: space.size.height < 500) { mode in
                WelcomeHeading(mode: mode, layout: layout)
                if layout.splitActions(mode) { actions(roomy: mode == .columns && space.size.height >= 760) }
            } detail: { mode in
                let wide = layout.pairedGroups(mode)
                let roomy = wide || (mode == .columns && space.size.width >= 960)
                VStack(spacing: roomy ? 26 : 16) {
                    let tiles = wide ? AnyLayout(HStackLayout(spacing: 18)) : AnyLayout(VStackLayout(spacing: 14))
                    tiles {
                        NavigationLink {
                            SourcePicker(library: library, machines: true, preview: preview)
                        } label: {
                            WelcomeTile(title: "Connect my CPAP", detail: "Bluetooth, QR+ or SD card",
                                        symbol: "antenna.radiowaves.left.and.right", tint: .seafoam, prominent: true)
                        }
                        .accessibilityIdentifier("welcome.machines")
                        NavigationLink {
                            SourcePicker(library: library, machines: false, preview: preview)
                        } label: {
                            WelcomeTile(title: "Use another source", detail: "Files, SD card, CpapDash, HMS-CPAP",
                                        symbol: "folder.fill", tint: .periwinkle, prominent: true)
                        }
                        .accessibilityIdentifier("welcome.sources")
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: wide ? 860 : 470)
                    if !layout.splitActions(mode) { actions(roomy: roomy) }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, wide ? 12 : 4)
            }
            .foregroundStyle(.white)
            .opacity(showingPrompt ? 0 : 1)
            .animation(.easeOut(duration: 0.25), value: showingPrompt)
        }
        .backgroundPreferenceValue(WelcomeHorizon.self) { anchor in
            GeometryReader { proxy in
                if let anchor {
                    let slot = proxy[anchor]
                    let height = slot.height * 1.85
                    let split = slot.midX < proxy.size.width * 0.4
                    WelcomeLandscape(center: slot.midX, backdropOnly: showingPrompt)
                        .frame(height: height)
                        .mask {
                            if split {
                                LinearGradient(stops: [.init(color: .white, location: 0.32),
                                                       .init(color: .clear, location: 0.57)],
                                               startPoint: .leading, endPoint: .trailing)
                            } else { Color.white }
                        }
                        .position(x: proxy.size.width / 2, y: slot.maxY - height * 0.24)
                }
            }
            .ignoresSafeArea()
        }
        .background {
            LinearGradient(colors: [Color("WelcomeNight"), Color("WelcomeNight"), Color(bedside: 0x103046)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func actions(roomy: Bool) -> some View {
        VStack(spacing: roomy ? 8 : 2) {
            if library.saved && !preview {
                Button("Remove saved report", role: .destructive) { removing = true }
            } else {
                Button { library.support.count(.samplesOpened); library.archive = .example() } label: {
                    Label("Explore sample nights", systemImage: "sparkles")
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .font(roomy ? .title3.bold() : .headline)
            }
            Menu {
                Button { library.connection = .status } label: { Label("Connection & activity", systemImage: "waveform.path.ecg") }
                Button { library.connection = .alerts } label: { Label("Notifications", systemImage: "bell") }
                Button { library.connection = .home } label: { Label("Smart home", systemImage: "house") }
                HelpActions(context: .init(screen: .welcome))
            } label: {
                Label("Help & feedback", systemImage: "questionmark.circle")
                    .font(.headline).frame(minHeight: 44)
            }.tint(.white)
            Label("Reports stay here unless you sync or share them.", systemImage: "lock")
                .font(roomy ? .subheadline : .footnote)
                .multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.78))
                .padding(.top, 10).padding(.horizontal, 6)
        }
        .frame(maxWidth: .infinity)
        .disabled(preview)
    }
}

extension Color {
    static let periwinkle = Color(bedside: 0xB5BAFF)
}

private struct WelcomeTile: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    var symbol: String?
    var model: String?
    var tint = Color.seafoam
    var prominent = false
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.strongContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: prominent ? 26 : 22, style: .continuous)
        let vertical = type.isAccessibilitySize
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                              : AnyLayout(HStackLayout(spacing: 14))
        HStack(spacing: 8) {
            layout {
                if let model {
                    MachineArt(model: model)
                        .frame(width: 80, height: 58)
                        .shadow(color: .black.opacity(0.32), radius: 4, y: 3)
                } else if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: prominent ? 27 : 22, weight: .medium))
                        .foregroundStyle(tint)
                        .frame(width: prominent ? 56 : 46, height: prominent ? 56 : 46)
                        .background(tint.opacity(0.14), in: .circle)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(title).font(.system(prominent ? .title3 : .headline, design: .rounded, weight: .bold))
                    Text(detail).font(.subheadline).foregroundStyle(.white.opacity(contrast ? 1 : 0.83))
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Image(systemName: "chevron.right").font(.subheadline.bold()).foregroundStyle(.white.opacity(0.78))
                .accessibilityHidden(true)
        }
        .foregroundStyle(.white).multilineTextAlignment(.leading)
        .padding(.horizontal, 17).padding(.vertical, prominent ? 20 : 14)
        .frame(maxWidth: .infinity, minHeight: prominent ? 108 : 82)
        .background {
            shape.fill(Color(bedside: 0x14243E))
            shape.fill(.linearGradient(colors: [tint.opacity(prominent ? 0.20 : 0.09), .clear],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            shape.strokeBorder(tint.opacity(contrast ? 0.70 : prominent ? 0.38 : 0.21))
        }
        .contentShape(shape)
        .accessibilityElement(children: .combine)
    }
}

private struct SetupPage<Content: View>: View {
    let title: LocalizedStringKey
    let symbol: String
    let tint: Color
    @ViewBuilder let content: () -> Content

    var body: some View {
        ReportPages(centered: true, maximumWidth: 520, compactColumns: true) { mode in
            VStack(spacing: 12) {
                if mode != .continuous {
                    Image(systemName: symbol)
                        .font(.system(size: 50, weight: .medium)).foregroundStyle(tint)
                        .frame(width: 116, height: 116).background(tint.opacity(0.14), in: .circle)
                        .accessibilityHidden(true)
                }
                Text(title).font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity)
        } detail: { _ in
            VStack(spacing: 12) { content() }
                .frame(maxWidth: .infinity)
        }
        .foregroundStyle(.white)
        .background {
            LinearGradient(colors: [Color("WelcomeNight"), .dusk, Color("WelcomeNight")],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            RadialGradient(colors: [tint.opacity(0.13), .clear], center: .topLeading,
                           startRadius: 0, endRadius: 420).ignoresSafeArea()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
    }
}

private struct SourcePicker: View {
    let library: Library
    let machines: Bool
    let preview: Bool
    @Environment(\.openHelp) private var openHelp

    var body: some View {
        SetupPage(title: machines ? "Choose a machine" : "Choose a source",
                  symbol: machines ? "antenna.radiowaves.left.and.right" : "folder.fill",
                  tint: machines ? .seafoam : .periwinkle) {
            if machines {
                Button { library.connection = .airSense } label: {
                    WelcomeTile(title: "AirSense 11", detail: "Connect with Bluetooth", model: AirSenseCard.Model.eleven.modelType)
                }.disabled(preview)
                #if !targetEnvironment(macCatalyst)
                Button { library.connection = .airMiniBluetooth } label: {
                    WelcomeTile(title: "AirMini", detail: "Experimental Bluetooth", model: "airmini")
                }.disabled(preview)
                #else
                Button { library.connection = .airMini } label: {
                    WelcomeTile(title: "AirMini", detail: "Add a night from your dashboard", model: "airmini", tint: .periwinkle)
                }.disabled(preview)
                #endif
                Button { library.connection = .dreamStation } label: {
                    WelcomeTile(title: "DreamStation 2", detail: "Experimental Bluetooth", model: DreamStationLog.model)
                }.disabled(preview)
                Button { library.connection = .micro } label: {
                    WelcomeTile(title: "Transcend Micro", detail: "Connect with Bluetooth", model: TranscendLog.device)
                }.disabled(preview)
                Button { library.connection = .prisma } label: {
                    WelcomeTile(title: "Löwenstein prisma", detail: "SD card · Bluetooth (plus/max)", model: Prisma.modelType, tint: .seafoam)
                }.disabled(preview)
                Button { library.connection = .travelPAP } label: {
                    WelcomeTile(title: "Luna TravelPAP", detail: "Experimental Bluetooth", model: TravelPAP.modelType)
                }.disabled(preview)
                ForEach(LunaModel.allCases, id: \.self) { model in
                    Button { library.connection = model.connection } label: {
                        WelcomeTile(title: LocalizedStringKey(model.rawValue), detail: "Scan iCode QR+",
                                    model: model.modelType, tint: .periwinkle)
                    }.disabled(preview)
                }
                NavigationLink {
                    SourceGuide(library: library, source: .card, preview: preview, cardModel: .ten)
                } label: {
                    WelcomeTile(title: "AirSense 10", detail: "SD card", model: AirSenseCard.Model.ten.modelType, tint: .periwinkle)
                }
            } else {
                ForEach(ReportSource.allCases, id: \.self) { source in
                    NavigationLink {
                        SourceGuide(library: library, source: source, preview: preview)
                    } label: {
                        WelcomeTile(title: source.title, detail: source.detail, symbol: source.icon, tint: source.tint)
                    }
                }
            }
            Button {
                let request: SupportRequest = machines ? .machine : .software
                openHelp.wrappedValue = .feedback(.idea, .init(screen: .welcome), request: request)
            } label: {
                Label {
                    if machines { Text("Request a machine") } else { Text("Request software or a file type") }
                } icon: { Image(systemName: "plus.circle") }
                .font(.headline).multilineTextAlignment(.center)
                .padding(12).frame(maxWidth: .infinity, minHeight: 62)
                .background(.white.opacity(0.07), in: .rect(cornerRadius: 20))
                .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.23), style: .init(dash: [5, 5])) }
                .contentShape(.rect(cornerRadius: 20))
            }
            .accessibilityIdentifier(machines ? "welcome.requestMachine" : "welcome.requestSoftware")
        }
        .buttonStyle(.plain)
    }
}

private enum ReportSource: CaseIterable {
    case files, card, cpapDash, hms, nearby

    var title: LocalizedStringKey {
        switch self {
        case .files: "Files"
        case .card: "SD card"
        case .cpapDash: "CpapDash"
        case .hms: "HMS-CPAP"
        case .nearby: "Nearby sync"
        }
    }

    var detail: LocalizedStringKey {
        switch self {
        case .files: "PDF, ZIP, JSON, CSV"
        case .card: "AirSense 10 & 11 · prisma"
        case .cpapDash: "Connect to your dashboard"
        case .hms: "Read from your server"
        case .nearby: "Share reports between nearby devices"
        }
    }

    var icon: String {
        switch self {
        case .files: "folder.fill"
        case .card: "sdcard.fill"
        case .cpapDash: "chart.xyaxis.line"
        case .hms: "server.rack"
        case .nearby: "arrow.triangle.2.circlepath"
        }
    }

    var tint: Color {
        switch self {
        case .files, .nearby: .periwinkle
        case .card, .hms: .seafoam
        case .cpapDash: Color(bedside: 0xFFCC83)
        }
    }
}

private struct SourceGuide: View {
    let library: Library
    let source: ReportSource
    let preview: Bool
    var cardModel: AirSenseCard.Model?

    var body: some View {
        SetupPage(title: source.title, symbol: source.icon, tint: source.tint) {
            illustration
            VStack(alignment: .leading, spacing: 18) {
                switch source {
                case .files:
                    step(1, "Save a copy of your report or backup. Keep myAir ZIPs compressed.")
                    step(2, "Choose a myAir PDF, ZIP or JSON, AirMini JSON, a Micro capture or an OpenSnooze JSON or CSV.")
                    step(3, "Review nights before saving.")
                case .card:
                    Text("AirSense 10 & 11").font(.headline)
                    step(1, "After therapy, wait for the SD light to stop flashing. Use a card reader or a ZIP copy of DATALOG.")
                    step(2, "Choose the model, machine time zone and end date for a seven-day import.")
                    step(3, "Select the AirSense DATALOG folder or a ZIP containing it.")
                    Text("Löwenstein prisma").font(.headline)
                    Text("Choose the card folder, ZIP or statistic.psstat. All summaries and the selected week of recordings are imported.")
                case .cpapDash, .hms:
                    if source == .cpapDash {
                        step(1, "Open your CpapDash web dashboard and copy its HTTPS address.")
                    } else {
                        step(1, "Check that your HMS-CPAP server has nights to import. Copy its direct HTTPS address.")
                    }
                    step(2, "Paste just the address, without a login, path or Home Assistant ingress token.")
                    step(3, "Choose the server time zone and date range, then tap Fetch & review.")
                case .nearby:
                    step(1, "On both devices, use the same Apple Account with iCloud Keychain enabled.")
                    step(2, "On each device, turn on Sync nearby reports. Tap Allow if asked about your local network.")
                    step(3, "Keep both apps open near each other. Tap Sync now and compare the latest date.")
                }
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.07), in: .rect(cornerRadius: 22))
            SetupAction(title: source == .files ? String(localized: "Import from Files") : String(localized: "Continue"),
                        icon: source == .files ? "folder" : "arrow.right") {
                switch source {
                case .files: library.picking = true
                case .card:
                    library.cardModel = cardModel
                    library.connection = .card
                case .cpapDash: library.connection = .cpapDash
                case .hms: library.connection = .hms
                case .nearby: library.showingNearby = true
                }
            }.disabled(preview)
            if source == .files {
                Button { library.connection = .airMini } label: {
                    Label("AirMini · Dashboard", systemImage: "text.viewfinder").frame(minHeight: 44)
                }.buttonStyle(.plain).disabled(preview)
            }
        }
    }

    private var illustration: some View {
        ZStack {
            NightSky()
            HStack(spacing: 16) {
                if source == .card {
                    MachineArt(model: AirSenseCard.Model.ten.modelType).frame(width: 76)
                } else {
                    Image(systemName: source.icon).foregroundStyle(source.tint)
                }
                Image(systemName: "arrow.right").font(.title2.bold()).foregroundStyle(.white.opacity(0.75))
                switch source {
                case .files: Image(systemName: "doc.text.magnifyingglass")
                case .card: Image(systemName: "sdcard.fill")
                case .cpapDash, .hms: Image(systemName: "lock.shield.fill")
                case .nearby: Image(systemName: "ipad.and.iphone")
                }
            }
            .font(.system(size: 43, weight: .medium))
        }
        .frame(height: 130).clipShape(.rect(cornerRadius: 22))
        .accessibilityHidden(true)
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(verbatim: String(number)).font(.headline.monospacedDigit())
                .foregroundStyle(source.tint).frame(minWidth: 30, minHeight: 30)
                .background(source.tint.opacity(0.14), in: .circle)
            Text(text).fixedSize(horizontal: false, vertical: true).padding(.top, 3)
        }
        .accessibilityElement(children: .combine)
    }
}
