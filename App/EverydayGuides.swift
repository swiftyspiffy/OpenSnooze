import SwiftUI

private struct Guide: Identifiable {
    enum Target { case connection(Connection), machines, nearby, bedside, shortcuts, night, history, backup, trace }
    let title: String
    let target: Target
    let example: GuideExample
    let steps: [String]
    var id: String { title }

    init(_ title: String, _ target: Target, _ example: GuideExample, _ steps: String...) {
        self.title = title
        self.target = target
        self.example = example
        self.steps = steps
    }

    static let start = [
        Guide(String(localized: "Save my AirSense nights automatically"), .connection(.airSense), .airSense,
              String(localized: "Keep your phone near the idle machine. Follow the pairing steps in AirSense 11."),
              String(localized: "Turn on Keep connected and Save nights automatically."),
              String(localized: "Check Last sync under Connection & activity after therapy.")),
        Guide(String(localized: "Find my prisma"), .connection(.prisma), .prisma,
              String(localized: "Choose the card folder, ZIP or statistic.psstat. All summaries and the selected week of recordings are imported."),
              String(localized: "Pairing may disconnect prisma APP."),
              String(localized: "In standby, enable pairing on the machine. Choose the matching serial ending and enter the four digits shown.")),
        Guide(String(localized: "Find my TravelPAP"), .connection(.travelPAP), .travelPAP,
              String(localized: "After therapy, leave your TravelPAP plugged in and idle. Close LightTrip."),
              String(localized: "Press the Bluetooth button once. Tap Find my TravelPAP while the blue light flashes for about 30 seconds."),
              String(localized: "Match the name to the serial number on your LT2000 label.")),
        Guide(String(localized: "Find my DreamStation 2"), .connection(.dreamStation), .dreamStation,
              String(localized: "After therapy, close DreamMapper and keep your DreamStation 2 plugged in. In Settings on the machine, make sure Airplane Mode is off."),
              String(localized: "Pairing may replace the connection to DreamMapper or another device. You can search without pairing."),
              String(localized: "If prompted, confirm the matching six-digit code on both screens within 30 seconds. Use the code on your machine.")),
        Guide(String(localized: "Combine my home and travel nights"), .machines, .machines,
              String(localized: "Save each machine’s report separately. Give the machines names you recognize."),
              String(localized: "Choose All machines under Show nights from. Overlapping reports count once."),
              String(localized: "Choose a single machine to see the original readings.")),
        Guide(String(localized: "Nearby sync"), .nearby, .sync,
              String(localized: "On both devices, use the same Apple Account with iCloud Keychain enabled."),
              String(localized: "On each device, turn on Sync nearby reports. Tap Allow if asked about your local network."),
              String(localized: "Keep both apps open near each other. Tap Sync now and compare the latest date.")),
        Guide(String(localized: "Keep a dim bedside clock on"), .bedside, .bedside,
              String(localized: "Choose a layout with a clock. Try a dark background and fading controls."),
              String(localized: "Bedside opens when therapy starts. You can also open it from Night → •••."),
              String(localized: "Swipe up or down for brightness. Tap to change color.")),
        Guide(String(localized: "Remind me to check supplies"), .connection(.alerts), .supplies,
              String(localized: "Open Notifications and tap Equipment care. Pick a day and time, like Sunday at 9 AM."),
              String(localized: "Write a reminder, send a test and turn it on."),
              String(localized: "Record new parts in Equipment → Equipment log."))
    ]
    static let mornings = [
        Guide(String(localized: "Get a custom wake-up message"), .connection(.alerts), .morning,
              String(localized: "Turn on Keep connected for AirSense 11. Saving nights is optional."),
              String(localized: "In Notifications, tap Sleep summary, then After a session ends."),
              String(localized: "Set Wait to 10 minutes to allow for short breaks. If you restart therapy during the wait, the message is canceled."),
              String(localized: "Choose days and readings. Tap Send this preview as a test, then Turn on.")),
        Guide(String(localized: "Plan weekday and weekend summaries"), .connection(.alerts), .schedule,
              String(localized: "In Notifications, choose Sleep summary, then At a set time. Pick a time."),
              String(localized: "Tap the days you want. Check the highlighted days, then tap Turn on."),
              String(localized: "To use a later time on weekends, tap Add summary and choose Weekends."),
              String(localized: "For weekly averages choose 7-day recap and select one day.")),
        Guide(String(localized: "Ask Siri for my results"), .shortcuts, .siri,
              String(localized: "Save a real report and turn on Shortcuts under At a glance."),
              String(localized: "Say “Siri, read my latest night in OpenSnooze” somewhere private."),
              String(localized: "Check the date. Siri reads your saved report.")),
        Guide(String(localized: "See sleep stages alongside therapy"), .night, .stages,
              String(localized: "Choose a date with sleep data in Apple Health."),
              String(localized: "Tap Sleep Stages and allow read access. Restore the card in Customize Night if hidden."),
              String(localized: "Move across the chart to compare times when signals are available.")),
        Guide(String(localized: "Find a missing night"), .connection(.status), .missing,
              String(localized: "Check All machines and the date you went to bed."),
              String(localized: "Look at Last sync. Last contact means the machine was in touch, even if it didn’t save a night."),
              String(localized: "For AirSense 11, tap Connect or recover nights."),
              String(localized: "With the machine idle nearby, tap Read last 14 days. Review and save.")),
        Guide(String(localized: "Make a 30-day PDF"), .history, .appointment,
              String(localized: "Choose 30d in History. Pick the last date with Ends."),
              String(localized: "Tap Report and verify the dates and number of recorded nights."),
              String(localized: "Use Share PDF and choose a private location or trusted recipient.")),
        Guide(String(localized: "Back up my reports"), .backup, .backup,
              String(localized: "In Reports & files, select one machine at a time. Tap Selected report · JSON."),
              String(localized: "Choose Save to Files and a private folder. Anyone with the file can read it."),
              String(localized: "On the new device, import each file and review it before saving."),
              String(localized: "Compare dates before deleting anything. Journal, equipment log and preferences stay on this device."))
    ]
    static let home = [
        Guide(String(localized: "Raise my shades in the morning"), .connection(.home), .shades,
              String(localized: "In Smart home, connect Home Assistant with its pairing code. Open the saved connection and turn on Session ended."),
              String(localized: "In Home Assistant, set up a phone notification first. Use the phone’s Update event and choose test."),
              String(localized: "Send a Connection check. When the alert works, change the event to session_ended only."),
              String(localized: "Add a morning time limit. Check the timing with the alert before replacing it with Open cover for your bedroom shades.")),
        Guide(String(localized: "Check my doors at bedtime"), .connection(.home), .doors,
              String(localized: "In Smart home, open your Home Assistant connection and turn on Session started."),
              String(localized: "In Home Assistant, use the phone’s Update event. Start with test, then switch to session_started after testing."),
              String(localized: "Check every lock and garage door. Send a reminder if one is unlocked, open or can’t be checked."),
              String(localized: "Use a notification only. A missed alert can’t tell you whether the doors are secure.")),
        Guide(String(localized: "Keep home routines off when I travel"), .connection(.home), .homeOnly,
              String(localized: "Open the connection that runs your routines at home. Tap Machines."),
              String(localized: "Turn on Only selected machines. Tap Only next to the machine that stays home."),
              String(localized: "Check the events you want, then tap Save. Repeat for any other home connections."),
              String(localized: "Open Automation simulator and choose a night from your travel machine. Look for Machine excluded. Nothing is sent."),
              String(localized: "This follows the machine. If you take your home machine with you, switch it off in this list before you leave.")),
        Guide(String(localized: "Trace a missed routine"), .trace, .trace,
              String(localized: "In Automation history, look for Session started or Session ended at the time you expected."),
              String(localized: "Look for Smart home update sent. If you see Waiting to resend or Delivery failed, check the connection."),
              String(localized: "If the update was sent, open your home app. Check when the routine ran and whether a time limit blocked it.")),
        Guide(String(localized: "Dim a lamp with Node-RED"), .connection(.home), .lamp,
              String(localized: "In Node-RED, connect HTTP In to HTTP Response. Choose POST and keep the address private."),
              String(localized: "Save the address in Smart home → Other webhook. Send a test and look for session_started in Debug."),
              String(localized: "Filter out test events before connecting the lamp. Choose a brightness, then turn on Session started.")),
        Guide(String(localized: "Log nightly usage in n8n"), .connection(.home), .nightlyLog,
              String(localized: "In n8n, create a private Webhook, choose POST and publish the workflow."),
              String(localized: "Copy the Production URL into Smart home → Other webhook. Choose Usage time. Review and send one night."),
              String(localized: "Check that the date and hours match in your table before turning on Send after each save.")),
        Guide(String(localized: "Show results on an MQTT dashboard"), .connection(.home), .mqtt,
              String(localized: "Open Smart home → MQTT. Enter the address and sign-in details for your MQTT server."),
              String(localized: "Choose what to share. If Home Assistant uses the same server, tap Add sensors."),
              String(localized: "Tap Review & send latest night. Check your dashboard before turning on Send after each save."))
    ]
}

struct EverydayGuides: View {
    let library: Library
    @Binding var selection: Int
    @State private var query = ""
    var body: some View {
        List {
            group(String(localized: "Getting started"), Guide.start)
            group(String(localized: "Your nights"), Guide.mornings.filter { $0.example != .stages || SleepLink.available })
            group(String(localized: "Smart home and other tools"), Guide.home)
        }
        .navigationTitle("Guides")
        .searchable(text: $query, prompt: String(localized: "Find a guide"))
    }

    @ViewBuilder private func group(_ title: String, _ guides: [Guide]) -> some View {
        let matches = guides.filter { query.isEmpty || ([$0.title] + $0.steps).joined(separator: " ").localizedCaseInsensitiveContains(query) }
        if !matches.isEmpty {
            Section(title) {
                ForEach(matches) { guide in
                    NavigationLink {
                        GuideReader(library: library, selection: $selection, guide: guide)
                    } label: {
                        Label(guide.title, systemImage: guide.example.icon)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(minHeight: 44)
                    }
                }
            }
        }
    }
}

private struct GuideReader: View {
    let library: Library
    @Binding var selection: Int
    let guide: Guide
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var checked = Set<Int>()
    @State private var editor = false
    @State private var enlarged = false

    private var exampleSize: DynamicTypeSize {
        let next = DynamicTypeSize.allCases.first { $0 > textSize } ?? .accessibility5
        return max(next, .xxxLarge)
    }

    var body: some View {
        List {
            Section {
                HomeBanner(title: guide.title, detail: String(localized: "\(checked.count) of \(guide.steps.count) steps checked"), icon: guide.example.icon)
            }
            Button { enlarged = true } label: {
                GuideIllustration(example: guide.example, canEnlarge: true)
                    .contentShape(.rect)
                    .accessibilityHidden(true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Enlarge example")
            .accessibilityHint("Opens an illustration with sample values.")
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            switch guide.target {
            case .connection(let kind):
                Button(String(localized: "Guide me in \(kind.localizedTitle)"), systemImage: "hand.tap.fill") {
                    library.walkthrough = guide.example
                    library.connection = kind
                }.font(.headline)
            case .nearby:
                Button("Guide me through sync", systemImage: "hand.tap.fill") {
                    library.walkthrough = .sync
                    library.showingNearby = true
                }.font(.headline)
            default: EmptyView()
            }
            Section {
                ForEach(guide.steps.indices, id: \.self) { i in
                    Button {
                        if !checked.insert(i).inserted { checked.remove(i) }
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: checked.contains(i) ? "checkmark.circle.fill" : "\(i+1).circle").font(.title2)
                            Text(guide.steps[i]).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
                        }.padding(.vertical, 8)
                    }
                    .accessibilityLabel("Step \(i + 1). \(guide.steps[i])")
                    .accessibilityValue(checked.contains(i) ? String(localized: "Done") : String(localized: "To do"))
                }
            } header: {
                Text("Tap each step as you finish").textCase(nil)
            }
            Section {
                switch guide.target {
                case .connection, .nearby: EmptyView()
                case .bedside: Button("Customize Bedside") { editor = true }
                case .night: Button("Open Night") { selection = 0 }
                case .history: Button("Open History") { selection = 1 }
                case .trace: NavigationLink("Automation history") { RoutineHistory() }
                case .machines:
                    NavigationLink("Machines") { List {
                        if library.saved { MachineSection(library: library) }
                        ConnectionButtons(library: library)
                    }.navigationTitle("Machines") }
                case .shortcuts:
                    if library.saved { NavigationLink("At a glance") { List { PersonalSection(library: library) } } }
                    else { Text("Save a report to use Shortcuts.") }
                case .backup:
                    if let archive = library.archive {
                        NavigationLink("Reports & files") { List {
                            MachinePicker(library: library)
                            ExportSection(archive: archive)
                            Button("Import from Files") { library.picking = true }
                        } }
                    }
                }
            }
        }.navigationTitle("Guide").navigationBarTitleDisplayMode(.inline)
        .contentMargins(.top, 8, for: .scrollContent)
        .listSectionSpacing(12)
        .frame(maxWidth: 816)
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .diagnosticCover(isPresented: $editor) { BedsideEditor() }
        .diagnosticSheet(isPresented: $enlarged) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text(guide.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        GuideIllustration(example: guide.example)
                    }
                    .dynamicTypeSize(exampleSize...)
                    .frame(maxWidth: 620)
                    .padding()
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { enlarged = false }
                    }
                }
            }
        }
    }
}

extension EnvironmentValues {
    @Entry var walkthrough: GuideExample? = nil
}

extension GuideExample {
    var alert: AlertEvent? {
        switch self {
        case .morning, .schedule: .summary
        case .supplies: .care
        default: nil
        }
    }

    var destination: HomeRoute? {
        switch self {
        case .shades, .doors: .assistant
        case .lamp, .nightlyLog: .webhook
        case .mqtt: .mqtt
        default: nil
        }
    }
}

extension View {
    @ViewBuilder func guideStep(_ active: Bool, _ message: String) -> some View {
        if active {
            VStack(alignment: .leading, spacing: 8) {
                Label(message, systemImage: "hand.tap.fill").labelStyle(.titleAndIcon)
                    .font(.callout.bold()).foregroundStyle(Color.lagoon)
                    .fixedSize(horizontal: false, vertical: true)
                self
            }
            .padding(10).background(Color.lagoon.opacity(0.08), in: .rect(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).stroke(Color.lagoon, lineWidth: 2).allowsHitTesting(false) }
        } else { self }
    }
}
