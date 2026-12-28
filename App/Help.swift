import SwiftUI
import StoreKit

extension AppDetails {
    @MainActor static var current: Self {
        let app = Bundle.main.infoDictionary
        let device = UIDevice.current
        return Self(version: app?["CFBundleShortVersionString"] as? String ?? "Unknown",
                    build: app?["CFBundleVersion"] as? String ?? "Unknown",
                    system: "\(device.model) · \(device.systemName) \(device.systemVersion)")
    }

    var release: String { "OpenSnooze \(version) (\(build))" }
}

struct PrivacyPolicyLink: View {
    var body: some View {
        Link(destination: URL(string: "https://opensnooze.app/privacy")!) {
            Label("Privacy Policy", systemImage: "hand.raised")
                .frame(minHeight: 44)
        }
    }
}

enum HelpPage: Identifiable {
    case feedback(FeedbackKind, ReportContext, request: SupportRequest? = nil), about, privacy
    var id: String {
        switch self {
        case .feedback: "feedback"
        case .about: "about"
        case .privacy: "privacy"
        }
    }
}

extension EnvironmentValues {
    @Entry var openHelp: Binding<HelpPage?> = .constant(nil)
}

struct HelpActions: View {
    let context: ReportContext
    @Environment(\.openHelp) private var open

    var body: some View {
        Button { open.wrappedValue = .feedback(.problem, context) } label: {
            Label("Report a problem", systemImage: "exclamationmark.bubble")
        }
        Button { open.wrappedValue = .feedback(.idea, context) } label: {
            Label("Send feedback", systemImage: "bubble.left.and.bubble.right")
        }
        Button { open.wrappedValue = .privacy } label: {
            Label("Privacy & sharing", systemImage: "hand.raised")
        }
        Button { open.wrappedValue = .about } label: {
            Label("About OpenSnooze", systemImage: "info.circle")
        }
    }
}

struct ReportButton: View {
    let screen: AppScreen
    let issue: AppIssue?
    @Environment(\.openHelp) private var open

    var body: some View {
        Button {
            open.wrappedValue = .feedback(.problem, ReportContext(screen: screen, issue: issue))
        } label: {
            Label("Report this problem", systemImage: "exclamationmark.bubble")
                .frame(minHeight: 44)
        }.buttonStyle(.borderless)
    }
}

private struct HelpTools: ViewModifier {
    let context: ReportContext
    let placement: ToolbarItemPlacement?
    let feature: AppCount?
    @Environment(AppSupport.self) private var support
    @State private var page: HelpPage?

    func body(content: Content) -> some View {
        content
            .toolbar {
                if let placement {
                    ToolbarItem(placement: placement) {
                        Menu {
                            HelpActions(context: context).environment(\.openHelp, $page)
                        } label: {
                            Label("Help & feedback", systemImage: "questionmark.circle")
                        }
                    }
                }
            }
            .environment(\.openHelp, $page)
            .onAppear { support.viewed(context.screen, counting: feature) }
            .onChange(of: context.issue) {
                if let issue = context.issue { support.encountered(issue) }
            }
            .sheet(item: $page) { route in
                switch route {
                case .feedback(let kind, let origin, let request):
                    FeedbackView(kind: kind, context: origin, support: support, request: request).recordingNotice()
                case .privacy: PrivacyView().recordingNotice()
                case .about: AboutView().recordingNotice()
                }
            }
    }
}

extension View {
    func helpTools(_ screen: AppScreen, issue: AppIssue? = nil,
                   placement: ToolbarItemPlacement? = .topBarTrailing, counting feature: AppCount? = nil) -> some View {
        modifier(HelpTools(context: .init(screen: screen, issue: issue), placement: placement, feature: feature))
    }
}

private struct MetricsExplanation: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Anonymous counts help Cole, the developer, spot problems.", systemImage: "chart.bar")
            Label("Count app launches, screens viewed, sample previews, saved imports and types of errors. Only totals and the app version and build go to opensnooze.app.", systemImage: "checkmark.circle")
            Label("No names, device IDs, sleep data, messages or logs. We can’t follow your activity across visits.", systemImage: "lock")
        }
        .labelStyle(.titleAndIcon)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct MetricsWelcome: View {
    var preview = false
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSupport.self) private var support

    var body: some View {
        GeometryReader { space in
            let short = space.size.height < 500
            ReportPages(centered: true, singlePage: !short, maximumWidth: 526, compactColumns: short) { mode in
                let compact = short && mode != .rows
                let artHeight = mode == .rows ? min(240, space.size.height * 0.27) : min(168, max(98, space.size.height - 490))
                VStack(spacing: 12) {
                    WelcomeLandscape()
                        .frame(height: compact ? 96 : artHeight)
                        .background(Color("WelcomeNight")).clipShape(.rect(cornerRadius: 24))
                    Text("Help improve OpenSnooze?")
                        .font(.system(compact ? .title2 : .title, design: .rounded, weight: .bold))
                        .multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                    if mode == .columns { choices }
                }
                .padding(.horizontal, 6)
            } detail: { mode in
                VStack(alignment: .leading, spacing: 16) {
                    MetricsExplanation()
                    PrivacyPolicyLink()
                    Text("Optional. Change anytime in Help → Privacy & sharing.")
                        .font(.subheadline).foregroundStyle(Color.detailText)
                    if mode != .columns { choices }
                }
                .padding(.horizontal, 6)
            }
        }
        .interactiveDismissDisabled()
    }

    private var choices: some View {
        VStack(spacing: 10) {
            Button { choose(true) } label: {
                Label("Share anonymous counts", systemImage: "chart.bar.fill").frame(maxWidth: .infinity)
            }
            Button { choose(false) } label: {
                Label("No thanks", systemImage: "hand.raised.fill").frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.bordered).controlSize(.large).font(.headline)
    }

    private func choose(_ allowed: Bool) {
        if !preview { support.chooseMetrics(allowed) }
        dismiss()
    }
}

private struct PrivacyView: View {
    @Environment(AppSupport.self) private var support
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                PrivacyPolicyLink()
                AppLockSection()
                if support.canSubmit {
                    Section {
                        Toggle("Share anonymous counts", isOn: Binding(
                            get: { support.consent == .allowed }, set: { support.chooseMetrics($0) }
                        ))
                        MetricsExplanation().padding(.vertical, 8)
                    } footer: {
                        Text("Switching this off stops future sends and clears unsent counts.")
                    }
                }
                Section("Notifications") {
                    Text("Your schedules and messages stay on this device. If you include numbers, they can appear on your Lock Screen. You can hide them in Settings → Notifications.")
                }
                Section("Smart home") {
                    Text("Sharing is off by default. Each destination gets only the events and readings you choose. Pending automatic updates are stored on this device, available while locked after the first unlock. They expire after 90 seconds for sessions or 24 hours for nights. Anyone with access there may see or store them. Forgetting the connection won’t erase messages already sent.")
                }
                Section("Your devices") {
                    #if targetEnvironment(macCatalyst)
                    Text("Widgets can show 14 days of readings. Shortcuts can read your latest summary. Others may see these details.")
                    #else
                    Text("Choose what to show in Settings → At a glance. Apple Watch and detailed widgets can use up to 14 days of results. The score widget gets the date, usage, score, its source and whether results are partial. Turning sharing off requests removal on the next refresh. You can also opt into Shortcuts and session timing on the Lock Screen.")
                    #endif
                    Text("OpenSnooze keeps the last 2,000 activity events on this device. You can clear them under Connection & activity. Choose Include app logs to share events such as session changes, connection types and errors. Shared logs show elapsed time and leave out feedback deliveries.")
                }
                Section("Messages to the developer") {
                    Text("About → Troubleshooting can save up to 2,000 steps during a timed recording. Select Include detailed logs to review recent steps or a saved recording.")
                    Text("Feedback is separate from counts. You can include an email address, technical details, screenshots and videos. Review everything before sending. Reports and Apple Health records are never attached automatically.")
                    ReportButton(screen: .privacy, issue: nil)
                }
            }
            .fitVerticalScroll()
            .navigationTitle("Privacy & sharing").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) } }
            .helpTools(.privacy, placement: nil)
        }
    }
}

private struct AboutView: View {
    @Environment(AppSupport.self) private var support
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.openURL) private var openURL
    @State private var copied = false
    @State private var coffeeURL: URL?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 9) {
                        Image("developerProfile").resizable().scaledToFill().frame(width: 112, height: 112)
                            .clipShape(.circle).overlay(Circle().stroke(.white, lineWidth: 3))
                            .accessibilityHidden(true)
                        Text("Cole Jelinek").font(.system(.title, design: .rounded, weight: .bold))
                        Text("Developer of OpenSnooze").font(.headline).foregroundStyle(Color.seafoam)
                    }
                    .foregroundStyle(.white).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).padding(.vertical, 26)
                    .listRowBackground(NightSky())
                }
                Section {
                    social(String(localized: "OpenSnooze on GitHub"), String(localized: "View the app’s source code"),
                           "https://github.com/swiftyspiffy/OpenSnooze", logo: "logo_github")
                        .accessibilityHint("Opens the OpenSnooze project on GitHub.")
                    Link(destination: URL(string: "https://opensnooze.app")!) {
                        Label("opensnooze.app", systemImage: "globe")
                    }
                    AboutFeedback()
                    if let release = WhatsNew(version: support.details.version) {
                        WhatsNewButton(release: release)
                    }
                    LabeledContent("Version", value: "\(support.details.version) (\(support.details.build))")
                }
                Section("An independent project") {
                    Text("OpenSnooze is an independent community project. We build the interface. We don’t own, develop or manufacture the machines it works with.")
                    Link("ResMed AirSense 10", destination: URL(string: "https://www.resmed.com/en-us/products/cpap/machines/airsense-10/")!)
                    Link("ResMed AirSense 11", destination: URL(string: "https://www.resmed.com/en-us/products/cpap/machines/airsense-11/")!)
                    Link("ResMed AirMini", destination: URL(string: "https://www.resmed.com/en-us/health-professionals/products/cpap/machines/airmini/")!)
                    Link("Luna TravelPAP", destination: URL(string: "https://www.reacthealth.com/uploads/userfiles/files/documents/products/Travel%20PAP%20User%20Manual%20V2.2.pdf#page=17")!)
                    Link("Luna G3X", destination: URL(string: "https://www.reacthealth.com/uploads/userfiles/files/documents/G3%20X%20APAP%20manual%20V1_0.pdf#page=29")!)
                    Link("Luna G3 BPAP", destination: URL(string: "https://www.reacthealth.com/uploads/userfiles/files/documents/MI_MK_0234-%203B%20Luna%20QR%20App%20Instructions%20REV_E.pdf")!)
                    Link("DreamStation 2", destination: URL(string: "https://www.documents.philips.com/assets/20210407/2b047b7271df4cc39229ad0301343b57.pdf#page=2")!)
                    Link("Transcend Micro manuals", destination: URL(string: "https://www.mytranscend.com/pages/transcend-user-manuals")!)
                }
                Section("Connect with Cole") {
                    social(String(localized: "Email"), "swiftyspiffy@gmail.com", "mailto:swiftyspiffy@gmail.com", icon: "envelope.fill", color: .pink)
                    social("GitHub", "swiftyspiffy", "https://github.com/swiftyspiffy", logo: "logo_github")
                    social("Instagram", "@swiftyspiffy", "https://instagram.com/swiftyspiffy", icon: "camera.fill", color: .purple)
                    social("X", "@swiftyspiffy", "https://x.com/swiftyspiffy", logo: "logo_x")
                    social("Twitch", "swiftyspiffy", "https://twitch.tv/swiftyspiffy", logo: "logo_twitch", color: .purple)
                    Button {
                        UIPasteboard.general.string = "swiftyspiffy"
                        copied = true
                    } label: {
                        row("Discord", "swiftyspiffy", logo: "logo_discord", color: .indigo,
                            action: copied ? "checkmark" : "doc.on.doc")
                    }
                    .accessibilityHint(copied ? String(localized: "Copied") : String(localized: "Copy Discord username"))
                    .buttonStyle(.plain)
                    .task(id: copied) {
                        if copied {
                            try? await Task.sleep(for: .seconds(2))
                            copied = false
                        }
                    }
                }
                if coffeeURL != nil {
                    Section {
                        Button {
                            Task {
                                // Check again if the user changed accounts while About was open.
                                let current = await Storefront.current
                                guard phase == .active else { return }
                                coffeeURL = AppSupport.coffeeURL(storefront: current?.countryCode)
                                if let coffeeURL { openURL(coffeeURL) }
                            }
                        } label: {
                            row(String(localized: "Buy Me a Coffee"), String(localized: "Optional tip for Cole. All features are free."),
                                logo: nil, icon: "cup.and.saucer.fill", color: .brown, action: "arrow.up.right")
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens Buy Me a Coffee in your browser.")
                    }
                }
                Section {
                    NavigationLink {
                        CreditsView()
                    } label: {
                        Label("Licenses & credits", systemImage: "books.vertical")
                    }
                    NavigationLink {
                        DeveloperSettings()
                    } label: {
                        Label("Troubleshooting", systemImage: "wrench.and.screwdriver")
                    }
                }
            }
            .fitVerticalScroll()
            .navigationTitle("About OpenSnooze").navigationBarTitleDisplayMode(.inline)
            .task(id: phase) {
                coffeeURL = nil
                guard phase == .active else { return }
                let current = await Storefront.current
                guard !Task.isCancelled else { return }
                coffeeURL = AppSupport.coffeeURL(storefront: current?.countryCode)
                for await storefront in Storefront.updates {
                    guard !Task.isCancelled else { return }
                    coffeeURL = AppSupport.coffeeURL(storefront: storefront.countryCode)
                }
            }
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) } }
            .helpTools(.about, placement: nil)
        }
    }

    private func social(_ name: String, _ handle: String, _ url: String, logo: String? = nil,
                        icon: String = "", color: Color = .black) -> some View {
        Link(destination: URL(string: url)!) {
            row(name, handle, logo: logo, icon: icon, color: color, action: "arrow.up.right")
        }.buttonStyle(.plain)
    }

    private func row(_ name: String, _ handle: String, logo: String?, icon: String = "",
                     color: Color, action: String) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(color)
                if let logo {
                    Image(logo).resizable().scaledToFit().frame(width: 19, height: 19)
                } else { Image(systemName: icon) }
            }.frame(width: 38, height: 38).foregroundStyle(.white).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: name).font(.headline)
                Text(verbatim: handle).font(.subheadline).foregroundStyle(Color.detailText)
            }
            Spacer()
            Image(systemName: action).foregroundStyle(Color.lagoon)
        }.frame(minHeight: 48).contentShape(Rectangle())
    }
}

private struct AboutFeedback: View {
    @Environment(\.openHelp) private var open
    var body: some View {
        Button { open.wrappedValue = .feedback(.other, .init(screen: .about)) } label: {
            Label("Send feedback", systemImage: "bubble.left.and.bubble.right")
        }
        ReportButton(screen: .about, issue: nil)
    }
}
