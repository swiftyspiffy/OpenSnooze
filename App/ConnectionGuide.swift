import SwiftUI

/// Draw the controls locally so setup help also works with no internet connection.
struct ConnectionGuide: View {
    enum Machine {
        case airSense, micro, dreamStation, travelPAP
        #if AIRMINI_ACCESSORY
        case airMini
        #endif
    }
    let machine: Machine
    let start: () -> Void
    @State private var second = false
    @State private var lightHelp = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var readingStep: Int?

    private var air: Bool { machine == .airSense }
    private var dream: Bool { machine == .dreamStation }
    private var model: String {
        switch machine {
        case .airSense: "airsense_11"
        case .micro: TranscendLog.device
        case .travelPAP: TravelPAP.modelType
        case .dreamStation: DreamStationLog.model
        #if AIRMINI_ACCESSORY
        case .airMini: "airmini"
        #endif
        }
    }
    private var picture: SetupPicture.Kind {
        guard second else { return .phone }
        return switch machine {
        case .airSense: .airSense
        case .micro: .micro
        case .dreamStation: .dreamStation
        case .travelPAP: .blueLight
        #if AIRMINI_ACCESSORY
        case .airMini: .blueLight
        #endif
        }
    }
    private var findTitle: String {
        if machine == .travelPAP { return String(localized: "Find my TravelPAP") }
        if dream { return String(localized: "Find my DreamStation 2") }
        #if AIRMINI_ACCESSORY
        if machine == .airMini { return String(localized: "Find my AirMini", table: "AirMini") }
        #endif
        return air ? String(localized: "Find my AirSense") : String(localized: "Find my Micro")
    }
    private var title: String {
        if dream { return second ? String(localized: "Check the pairing code") : String(localized: "Check your DreamStation 2") }
        if !second { return String(localized: "Get ready to connect") }
        return air ? String(localized: "Check your AirSense") : String(localized: "Look for the blue light")
    }

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(second ? String(localized: "Step 2 of 2") : String(localized: "Step 1 of 2"))
                        .font(.headline).foregroundStyle(Color.lagoon)
                    Spacer()
                    ForEach(0..<2) { index in
                        Capsule().fill(Color.lagoon.opacity(index == 0 || second ? 1 : 0.2))
                            .frame(width: 34, height: 7)
                    }.accessibilityHidden(true)
                }
                SetupPicture(kind: picture, model: model)
                Text(title).font(.system(.title2, design: .rounded, weight: .bold))
                    .accessibilityAddTraits(.isHeader).accessibilityFocused($readingStep, equals: second ? 2 : 1)
                #if AIRMINI_ACCESSORY
                if machine == .airMini {
                    if second {
                        Text("Press the Bluetooth button on your AirMini. When the light flashes blue, tap Find my AirMini.", tableName: "AirMini")
                        Text("Pair only if you recognize your machine.")
                    } else {
                        Text("After your session, close the AirMini app. Keep the machine plugged in and nearby.", tableName: "AirMini")
                        Text("Experimental. Read up to 30 days if iOS allows access to your AirMini.", tableName: "AirMini")
                    }
                }
                #endif
                if !second {
                    #if targetEnvironment(macCatalyst)
                    Text("Keep your Mac near the machine and turn on Bluetooth in System Settings.")
                    #else
                    if air || machine == .micro {
                        Text("Plug in your machine and keep your iPhone or iPad next to it.")
                    }
                    Text("On your iPhone or iPad, check **Settings → Bluetooth**. Turn it on, then come back here. Tap **Allow** if asked.")
                    #endif
                    if machine == .travelPAP {
                        Text("After therapy, leave your TravelPAP plugged in and idle. Close LightTrip.")
                    } else if dream {
                        Text("After therapy, close DreamMapper and keep your DreamStation 2 plugged in. In Settings on the machine, make sure Airplane Mode is off.")
                        Label("Pairing may replace the connection to DreamMapper or another device. You can search without pairing.", systemImage: "exclamationmark.triangle")
                    } else if air {
                        Label("Pairing can disconnect myAir or Home Assistant. You can search without pairing.", systemImage: "exclamationmark.triangle")
                    } else if machine == .micro {
                        Text("Wait until your session is over. Close MySleepDash so your Micro is free to connect.")
                    }
                } else if machine == .travelPAP {
                    Text("Press the Bluetooth button once. Tap Find my TravelPAP while the blue light flashes for about 30 seconds.")
                    Text("Match the name to the serial number on your LT2000 label.")
                } else if dream {
                    Text("Choose your DreamStation 2. Look for a name starting with PR BT.")
                    Text("If prompted, confirm the matching six-digit code on both screens within 30 seconds. Use the code on your machine.")
                    Text("Review nights before saving.")
                } else if air {
                    Text("Tap the screen to wake it. If you see a message about myAir, tap **OK**.")
                    Text("A **blue Bluetooth symbol** at the top right means a device is connected. To switch, close the other app or pause its connection.")
                    Text("Tap **Find my AirSense** and choose your machine. Look for the code after you confirm pairing.")
                } else if machine == .micro {
                    Text("Check the light above the Bluetooth symbol on your Micro. If it’s **blue**, you’re ready.")
                    Text("If it’s **white**, briefly press the Bluetooth button once. Wait for blue.")
                    Button {
                        lightHelp.toggle()
                    } label: {
                        Label("Green light or no light?", systemImage: lightHelp ? "chevron.up" : "chevron.down")
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.borderless)
                    if lightHelp {
                        Text("**Green** means another device is connected. Close its CPAP app and wait for blue.")
                        Text("**No light?** Check the power cord. The light stays off during therapy. Try after your session ends.")
                    }
                }
                SetupAction(title: second ? findTitle : String(localized: "Next"),
                            icon: second ? "magnifyingglass" : "arrow.right") {
                    if second { start() } else { turnPage() }
                }
                Button(second ? String(localized: "Back") : String(localized: "Already set up? Search now")) {
                    if second { turnPage() } else { start() }
                }.frame(maxWidth: .infinity, minHeight: 44).buttonStyle(.borderless)
            }
            .padding(.vertical, 10)
            .fixedSize(horizontal: false, vertical: true)
        } footer: {
            Text("OpenSnooze reads your machine. It can’t change your therapy settings.")
        }
    }

    private func turnPage() {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { second.toggle() }
        readingStep = second ? 2 : 1
    }
}

struct SetupAction: View {
    let title: String
    let icon: String
    let perform: () -> Void

    var body: some View {
        Button(action: perform) {
            Label(title, systemImage: icon).font(.headline).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 30)
        }
        .primaryAction().controlSize(.large)
    }
}

struct ConnectionProblem: View {
    let screen: AppScreen
    let issue: AppIssue
    let message: String
    let retry: () -> Void
    let guide: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section {
            Label("Let’s try again", systemImage: "exclamationmark.circle")
                .font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text(message)
            if issue == .permission {
                Button("Open Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
            }
            SetupAction(title: String(localized: "Try again"), icon: "arrow.clockwise", perform: retry)
            Button("Show setup steps", action: guide)
            ReportButton(screen: screen, issue: issue)
        }
    }
}

struct SetupPicture: View {
    enum Kind { case phone, airSense, blueLight, micro, dreamStation, more }
    let kind: Kind
    var model = "airsense_11"

    var body: some View {
        ZStack {
            NightSky()
            Group {
                switch kind {
                case .phone:
                    HStack(spacing: 20) {
                        Image(systemName: "powerplug.fill").font(.system(size: 34))
                            .foregroundStyle(Color.seafoam)
                        VStack(spacing: 8) {
                            Capsule().fill(.white.opacity(0.55)).frame(width: 22, height: 4)
                            Image(systemName: "gearshape.fill").font(.system(size: 23))
                            HStack {
                                bluetoothMark.frame(width: 10, height: 18)
                                ZStack(alignment: .trailing) {
                                    Capsule().fill(.green).frame(width: 35, height: 21)
                                    Circle().fill(.white).frame(width: 17, height: 17).padding(2)
                                }
                            }
                        }
                        .frame(width: 88, height: 108)
                        .background(Color.dusk, in: .rect(cornerRadius: 17))
                        .overlay(RoundedRectangle(cornerRadius: 17).stroke(.white, lineWidth: 3))
                        MachineArt(model: model).frame(width: 66)
                    }
                case .blueLight:
                    HStack(spacing: 18) {
                        MachineArt(model: model).frame(width: 144)
                        VStack(spacing: 8) {
                            Circle().fill(.blue).frame(width: 13, height: 13)
                                .shadow(color: .cyan, radius: 7)
                            bluetoothMark.frame(width: 18, height: 32)
                        }
                        .frame(width: 52, height: 78)
                        .background(.black.opacity(0.32), in: .capsule)
                    }
                case .airSense, .more:
                    ZStack {
                        RoundedRectangle(cornerRadius: 23)
                            .fill(.linearGradient(colors: [.white, Color(white: 0.72)], startPoint: .top, endPoint: .bottom))
                        RoundedRectangle(cornerRadius: 17).fill(.black).padding(6)
                        airSenseScreen.padding(.horizontal, 18)
                    }.frame(width: 214, height: 120)
                case .dreamStation:
                    HStack(spacing: 10) {
                        VStack(spacing: 5) {
                            MachineArt(model: model).frame(width: 94)
                            pairingCode
                        }
                        Image(systemName: "equal").font(.title2.bold()).foregroundStyle(Color.seafoam)
                        VStack(spacing: 10) {
                            bluetoothMark.frame(width: 12, height: 20)
                            pairingCode
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.seafoam)
                        }
                        .frame(width: 86, height: 112)
                        .background(Color.dusk, in: .rect(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white, lineWidth: 3))
                    }
                case .micro:
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.right").font(.system(size: 28, weight: .bold))
                            .foregroundStyle(Color.seafoam).offset(y: -34)
                        ZStack {
                            Circle().fill(.linearGradient(colors: [.white, Color(white: 0.74)],
                                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                            VStack(spacing: 8) {
                                Capsule().fill(Color.blue).frame(width: 26, height: 9)
                                    .shadow(color: .blue, radius: 6)
                                bluetoothMark.frame(width: 25, height: 38).foregroundStyle(Color.dusk)
                                    .frame(width: 60, height: 60)
                                    .background(.white, in: .circle).shadow(color: .black.opacity(0.28), radius: 2, y: 2)
                            }
                        }.frame(width: 109, height: 109)
                        Color.clear.frame(width: 40)
                    }
                }
            }
            .foregroundStyle(.white)
            .frame(width: 230, height: 120)
        }
        .frame(height: 144)
        .clipShape(.rect(cornerRadius: 18))
        .accessibilityHidden(true)
    }

    private var pairingCode: some View {
        Text(verbatim: "••• •••").fixedSize()
            .font(.system(size: 15, weight: .bold, design: .monospaced))
            .foregroundStyle(Color.seafoam)
            .padding(5).background(.black, in: .rect(cornerRadius: 5))
    }

    private var airSenseScreen: some View {
        VStack(spacing: 4) {
            if kind == .airSense {
                HStack(spacing: 6) {
                    Text(verbatim: "Home")
                    Spacer()
                    Image(systemName: "arrow.right").foregroundStyle(Color.seafoam)
                    bluetoothMark.frame(width: 11, height: 19)
                        .foregroundStyle(Color(red: 0.2, green: 0.67, blue: 1))
                        .frame(width: 28, height: 28)
                        .overlay(Circle().stroke(Color.seafoam, lineWidth: 2))
                    Image(systemName: "cellularbars")
                }
                HStack(spacing: 4) {
                    Image(systemName: "slider.horizontal.3")
                        .frame(maxWidth: .infinity, minHeight: 37)
                        .background(Color.blue.gradient, in: .rect(cornerRadius: 5))
                    Image(systemName: "sunrise")
                        .frame(maxWidth: .infinity, minHeight: 37)
                        .background(Color.indigo.gradient, in: .rect(cornerRadius: 5))
                }.font(.system(size: 23))
                Text(verbatim: "+ MORE").frame(maxWidth: .infinity, minHeight: 22)
                    .background(Color.blue.opacity(0.48), in: .rect(cornerRadius: 4))
            } else {
                Text(verbatim: "More")
                HStack { Text(verbatim: "Mask Fit"); Spacer(); Image(systemName: "chevron.right") }
                Text(verbatim: "CONNECTIVITY").font(.system(size: 12, weight: .bold))
                    .frame(maxWidth: .infinity, alignment: .leading).background(Color.blue.opacity(0.48))
                HStack {
                    Text(verbatim: "myAir App")
                    Spacer()
                    Image(systemName: "chevron.right")
                }.padding(5).overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.seafoam, lineWidth: 2))
            }
        }.font(.system(size: 15, weight: .semibold, design: .rounded))
    }

    private var bluetoothMark: some View {
        GeometryReader { box in
            let w = box.size.width, h = box.size.height
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0.22*h))
                path.addLine(to: CGPoint(x: w, y: 0.76*h))
                path.addLine(to: CGPoint(x: w*0.45, y: h))
                path.addLine(to: CGPoint(x: w*0.45, y: 0))
                path.addLine(to: CGPoint(x: w, y: 0.24*h))
                path.addLine(to: CGPoint(x: 0, y: 0.78*h))
            }.stroke(style: StrokeStyle(lineWidth: w*0.15, lineCap: .round, lineJoin: .round))
        }
    }
}
