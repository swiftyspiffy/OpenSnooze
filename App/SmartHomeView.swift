import SwiftUI

struct HomeAssistantDeliveryHelp: View {
    var body: some View {
        DisclosureGroup("Using Tailscale?") {
            Text("In Home Assistant, open Settings → Devices & services → OpenSnooze. Tap the gear next to your device, then Allow Tailscale devices → Pair with a connection check. Leave that page open and send a Connection check here. Enter the six digits in Home Assistant. Requires integration version 0.3.0 or later.")
                .font(.callout).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private extension HomeRoute {
    var icon: String {
        switch self {
        case .assistant: "house.fill"
        case .mqtt: "antenna.radiowaves.left.and.right"
        case .webhook: "arrow.up.forward.app.fill"
        }
    }

    var purpose: String {
        switch self {
        case .assistant: String(localized: "Use the OpenSnooze integration or an automation")
        case .mqtt: String(localized: "Add Home Assistant sensors or publish to a broker")
        case .webhook: String(localized: "Send JSON to Node-RED, n8n or another service")
        }
    }

    var steps: [String] {
        switch self {
        case .assistant:
            #if targetEnvironment(macCatalyst)
            [String(localized: "In Home Assistant, open Settings → Devices & services → OpenSnooze."),
             String(localized: "Paste the Home Assistant URL")]
            #else
            [
            String(localized: "In Home Assistant, open Settings → Devices & services → OpenSnooze."),
            String(localized: "Tap the gear next to your iPhone or iPad, then Show pairing code. If you use Home Assistant Link, you can enable Home Assistant Cloud and choose Show cloud pairing code instead."),
            String(localized: "Check that the address starts with https://. Scan the code from another screen, or paste the secure address.")
            ]
            #endif
        case .mqtt: [
            String(localized: "Use an existing MQTT broker. For Home Assistant sensors, connect Home Assistant to the same broker and enable MQTT discovery."),
            String(localized: "Enter the broker address, such as mqtts://broker.example.com:8883. Use a dedicated account with permission to publish."),
            String(localized: "After saving, choose Add sensors, then send your first night.")
        ]
        case .webhook: [
            String(localized: "Create a POST webhook in your automation tool. In Node-RED, use HTTP In with an HTTP Response node."),
            String(localized: "Use a private HTTPS address that accepts JSON. Check any actions before you send a test.")
        ]
        }
    }
}

struct HomeBanner: View {
    let title: String
    let detail: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon).font(.title).foregroundStyle(Color.seafoam).accessibilityHidden(true)
            Text(title).font(.system(.title2, design: .rounded, weight: .bold))
            Text(detail).font(.body).foregroundStyle(.white.opacity(0.92))
        }
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10).listRowBackground(NightSky())
    }
}

struct SmartHomeView: View {
    @Environment(\.walkthrough) private var guide

    let library: Library
    private let hub = HomeHub.shared

    var body: some View {
        List {
            NavigationLink { RoutineReplayView(library: library) } label: {
                Label("Automation simulator", systemImage: "play.rectangle")
            }
            if guide == .homeOnly {
                Text(hub.destinations.isEmpty ? String(localized: "Add your home connection first. Then open it and choose Machines.") : String(localized: "Open the connection that runs your home routines. After saving, try a travel night in Automation simulator."))
                    .font(.callout.weight(.medium))
            }
            if hub.paused && !hub.destinations.isEmpty && hub.destinations.allSatisfy({ home in
                guard let s = home.settings else { return true }
                return !s.sendNights && !s.sendStart && !s.sendEnd && s.sendLive != true && s.sendConnection != true
            }) {
                Text("Sharing is paused. Choose a destination below to turn individual updates back on.")
            }
            if !hub.destinations.isEmpty {
                NavigationLink { RoutineHistory() } label: { Label("Automation history", systemImage: "clock.arrow.circlepath") }
                Section("Your destinations") {
                    ForEach(hub.destinations) { home in
                        if let settings = home.settings {
                            NavigationLink {
                                DestinationView(library: library, home: home)
                                    .navigationTitle(settings.label)
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: settings.route.icon).foregroundStyle(Color.lagoon)
                                    VStack(alignment: .leading) {
                                        Text(settings.label).font(.headline)
                                        Label(settings.machinesLabel(library), systemImage: "facemask").font(.callout)
                                        Text((try? settings.destination().host) ?? (settings.unencrypted ? String(localized: "Paused · Edit to use a secure address") : String(localized: "Check address"))).foregroundStyle(Color.detailText)
                                        if home.queued > 0 { Text("\(home.queued) waiting").foregroundStyle(Color.chartAmber) }
                                        else if home.problem == .unconfirmed { Text("Delivery unconfirmed").foregroundStyle(Color.chartAmber) }
                                        else if home.problem != nil { Text("Check delivery").foregroundStyle(Color.chartAmber) }
                                        else if let status = home.status { Text(status).font(.caption) }
                                    }
                                }.padding(.vertical, 5)
                            }
                            .guideStep(guide?.destination == settings.route, String(localized: "Open the connection to choose your events."))
                        }
                    }
                }
            } else {
                HomeBanner(title: String(localized: "Connect your home"), detail: String(localized: "Start a routine at bedtime or see your latest results on a dashboard. Choose what each destination receives."), icon: "house.and.flag.fill")
            }
            if hub.loadFailed {
                Button("Unlock this device and try again") { hub.reload() }
            } else {
                Section {
                    ForEach(HomeRoute.allCases) { route in
                        NavigationLink { HomeSetup(route: route) } label: {
                            HStack(spacing: 14) {
                                Image(systemName: route.icon).font(.title3).foregroundStyle(Color.lagoon)
                                    .frame(width: 42, height: 42).background(Color.lagoon.opacity(0.12), in: .circle)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(route.localizedTitle).font(.headline)
                                    Text(route.purpose).font(.subheadline).foregroundStyle(Color.detailText)
                                }
                            }.padding(.vertical, 7)
                        }
                        .guideStep(guide?.destination == route && !hub.destinations.contains { $0.settings?.route == route }, String(localized: "Connect here, then open the saved connection."))
                    }
                } header: { Text("Add a destination") } footer: {
                    Text("After saving, tap the destination to try Test events or choose what to share. Automatic sharing starts off.")
                }
            }
        }.fitVerticalScroll().helpTools(.home, issue: hub.problem ? .home : nil, placement: .topBarLeading)
    }
}

private struct HomeAssistantIntegrationLinks: View {
    private static let project = "https://github.com/swiftyspiffy/hass-opensnooze"

    var body: some View {
        Section {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    guide
                    Spacer(minLength: 0)
                    github
                }
                VStack(alignment: .leading, spacing: 8) {
                    guide
                    github
                }
            }
            .buttonStyle(.plain)
            .fixedSize(horizontal: false, vertical: true)
        } header: {
            Text("OpenSnooze integration")
        } footer: {
            Text("Open the setup guide to install OpenSnooze in Home Assistant and find your pairing code.")
        }
    }

    private var guide: some View {
        Link(destination: URL(string: Self.project + "#install")!) {
            HStack(spacing: 8) {
                Image(systemName: "book")
                Text("Setup guide")
            }
            .foregroundStyle(Color.lagoon).frame(minHeight: 44)
        }
        .accessibilityHint("Opens the Home Assistant installation steps on GitHub.")
    }

    private var github: some View {
        Link(destination: URL(string: Self.project)!) {
            HStack(spacing: 8) {
                Image("logo_github").resizable().scaledToFit().frame(width: 22, height: 22)
                Text("GitHub").font(.headline)
                Image(systemName: "arrow.up.right").font(.caption.bold())
            }
            .foregroundStyle(.white).padding(.horizontal, 14).frame(minHeight: 44)
            .background(.black, in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.35)))
        }
        .accessibilityLabel("Open the Home Assistant integration on GitHub")
    }
}

private struct DestinationView: View {
    @Environment(\.walkthrough) private var guide

    let library: Library
    let home: HomeSharing
    @Environment(\.dismiss) private var dismiss
    @State private var action: Action?
    private enum Action: Identifiable {
        case preview(HomeEvent), forget, remove
        var id: String {
            switch self {
            case .preview: "preview"
            case .forget: "forget"
            case .remove: "remove"
            }
        }
    }

    var body: some View {
        List {
            if let settings = home.settings {
                connection(settings)
                Section {
                    NavigationLink { MachineRouting(library: library, home: home) } label: {
                        LabeledContent("Machines", value: settings.machinesLabel(library))
                    }
                    .guideStep(guide == .homeOnly, String(localized: "Choose which machines can run your routines."))
                    NavigationLink { WakeOptions(home: home) } label: {
                        LabeledContent("Wake-up filter", value: settings.wakeWindow == nil ? String(localized: "Off") : String(localized: "On"))
                    }
                }
                if settings.route == .mqtt { sensors(settings) }
                results(settings)
                Section {
                    Toggle("Session started", isOn: preference(\.sendStart))
                        .guideStep(guide == .doors || guide == .lamp, String(localized: "Use this event for your bedtime routine."))
                    Toggle("Session ended", isOn: preference(\.sendEnd))
                        .guideStep(guide == .shades, String(localized: "Use this event for your morning routine."))
                    Toggle("AirSense connection changes", isOn: optional(\.sendConnection))
                    Toggle("Live AirSense readings", isOn: optional(\.sendLive))
                } header: { Text("Live events") } footer: {
                    Text("Connection sharing sends the current AirSense link when available and refreshes it while connected. Live readings include mask pressure, leak, breathing rate, tidal volume and minute ventilation up to twice a minute. Enable Live readings in AirSense too. Turn on Keep connected for AirSense 11 or leave Watch this session open in HMS-CPAP. Connecting alone never triggers a session change.")
                }
                if settings.route == .assistant { HomeAssistantIntegrationLinks() }
                Section {
                    Button("Forget connection", role: .destructive) { action = .forget }
                } footer: {
                    Text("Sharing stays on for future reports until you switch it off or forget this connection. This device can’t erase results already sent.")
                }
            }
        }
        .fitVerticalScroll()
        .helpTools(.home, issue: home.problem == nil ? nil : .home, placement: .topBarLeading)
        .alert(item: $action) { prompt in
            let host = (try? home.settings?.destination().host) ?? String(localized: "your destination")
            switch prompt {
            case .preview(let event):
                let date = (event.date ?? "") + (event.partial == true ? String(localized: " · Partial") : "")
                let details = ([date] + event.summary).joined(separator: "\n")
                return Alert(title: Text("Send this night to \(host)?"),
                             message: Text("\(details)\n\nIncludes the event name and time. Anyone with access there may see or store these results."),
                             primaryButton: .default(Text("Send")) { home.send(.event(event)) },
                             secondaryButton: .cancel())
            case .forget:
                let note = home.settings?.route == .mqtt ? String(localized: " To remove the Home Assistant sensors, use Remove sensors before forgetting.") : ""
                return Alert(title: Text("Forget this connection?"),
                             message: Text(String(localized: "This stops future sharing and removes the address and credentials from this device.") + note),
                             primaryButton: .destructive(Text("Forget")) { HomeHub.shared.remove(home); if home.settings == nil { dismiss() } },
                             secondaryButton: .cancel())
            case .remove:
                return Alert(title: Text("Remove OpenSnooze sensors?"),
                             message: Text("Home Assistant automations using these sensors may stop working. Sending MQTT messages is a separate setting."),
                             primaryButton: .destructive(Text("Remove")) { home.send(.removeSensors) },
                             secondaryButton: .cancel())
            }
        }
    }

    private func connection(_ settings: HomeSettings) -> some View {
        Section {
            HomeBanner(title: settings.route.localizedTitle,
                       detail: (try? settings.destination().host) ?? String(localized: "Check your address"), icon: settings.route.icon)
            if home.busy {
                HStack { ProgressView(); Text("Sending…"); Spacer(); Button("Cancel") { home.cancel() } }
            } else {
                if home.problem != nil { failure }
                else if let status = home.status { Label(status, systemImage: "paperplane").font(.subheadline) }
            }
            NavigationLink {
                HomeSetup(route: settings.route, editing: home)
            } label: {
                Label("Edit name or address", systemImage: "pencil")
            }
            NavigationLink {
                HomeTestView(home: home)
            } label: {
                Label("Test events", systemImage: "paperplane")
            }
            if settings.route == .assistant {
                NavigationLink {
                    SessionHistoryView(library: library, home: home)
                } label: {
                    Label("Replay previous night", systemImage: "clock.arrow.circlepath")
                }
            }
            if home.queued > 0 {
                LabeledContent("Waiting to send", value: String(home.queued))
                Button("Try again now") { home.resume(force: true) }.disabled(home.busy)
                Button("Discard waiting updates", role: .destructive) { home.cancel() }
            }
            Text("While offline, automatic results wait up to a day and session changes up to 90 seconds. Changing sharing choices clears waiting updates. Live readings and tests are never retried.").font(.footnote).foregroundStyle(Color.detailText)
            if settings.route != .mqtt {
                DisclosureGroup("Choose which routine runs") {
                    Text(settings.route == .assistant
                         ? String(localized: "Use a Choose action in Home Assistant. Check trigger.json.event_type in a template condition.")
                         : String(localized: "Route messages by event_type. In Node-RED, use a Switch node with msg.payload.event_type."))
                    Text(verbatim: "night_saved\nsession_started\nsession_ended\nconnection\nlive\ntest")
                        .font(.callout.monospaced()).textSelection(.enabled)
                    Text("Test events include simulated = true. Check that field to keep examples out of everyday routines.")
                }.font(.subheadline)
            }
        } footer: {
            if settings.unencrypted {
                Text("Sharing is paused. Tap Edit name or address and enter a secure address from your service. Your routines won’t run until you update it.")
            }
            if settings.route == .assistant {
                Text("After testing, check the automation’s traces in Home Assistant. A server response alone can’t confirm the automation ran.")
            }
        }
    }

    @ViewBuilder private var failure: some View {
        if let problem = home.problem {
            Label(problem.localizedDescription, systemImage: "exclamationmark.triangle")
            if problem == .unconfirmed { HomeAssistantDeliveryHelp() }
            ReportButton(screen: .home, issue: .home)
        }
    }

    private func sensors(_ settings: HomeSettings) -> some View {
        Section {
            Button { home.send(.addSensors) } label: { Label("Add or refresh sensors", systemImage: "plus.circle") }
            DisclosureGroup("MQTT details") {
                Text(settings.baseTopic + "/#").font(.callout.monospaced()).textSelection(.enabled)
                Text("Subscribe here for nights, session changes and tests. Allow publishing to this discovery topic to create the sensors.")
                    .font(.subheadline)
                Text(settings.discoveryTopic).font(.callout.monospaced()).textSelection(.enabled)
                Button("Remove sensors", role: .destructive) { action = .remove }
            }
        } header: { Text("Home Assistant") } footer: {
            Text("Add sensors before sending a night. Refresh sensors after changing live or connection sharing. Only the sensor setup is retained on the broker. Home Assistant may keep a history of your results.")
        }.disabled(home.busy)
    }

    private func results(_ settings: HomeSettings) -> some View {
        let event = HomeEvent(archive: library.saved ? library.archive : nil, fields: settings.fields)?.routed(settings, key: library.selectedKey)
        return Section {
            ForEach(HomeMetric.allCases) { metric in
                let selected = settings.fields.contains(metric)
                Button {
                    var draft = settings
                    if selected { draft.fields.remove(metric) } else { draft.fields.insert(metric) }
                    if draft.fields.isEmpty { draft.sendNights = false }
                    home.save(draft)
                } label: {
                    HStack {
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .font(.title3).foregroundStyle(selected ? Color.lagoon : .detailText)
                        Text(metric.localizedTitle).foregroundStyle(.primary)
                        Spacer()
                    }.frame(minHeight: 38).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
                    .guideStep((guide == .nightlyLog || guide == .mqtt) && metric == .usage, String(localized: "Select usage time to share your hours."))
            }
            if let event, !event.summary.isEmpty {
                Button { action = .preview(event) } label: {
                    Label("Review & send latest night", systemImage: "paperplane")
                }.disabled(home.busy)
            } else if settings.machines != nil && event == nil {
                Text("Choose a shared machine in Settings → Machines to send its latest report.").foregroundStyle(Color.detailText)
            } else if !settings.fields.isEmpty {
                Text("Save a real report with these readings to send a night. Samples stay here.").foregroundStyle(Color.detailText)
            }
            Toggle("Send after each save", isOn: preference(\.sendNights)).disabled(settings.fields.isEmpty)
        } header: { Text("Nightly results") } footer: {
            Text("Includes automatic AirSense saves, even while locked. Each save shares the latest night’s date, partial status, send time and selected readings. Missing readings are skipped.")
        }
    }

    private func optional(_ key: WritableKeyPath<HomeSettings, Bool?>) -> Binding<Bool> {
        Binding(get: { home.settings?[keyPath: key] == true }, set: { value in
            guard var draft = home.settings else { return }
            draft[keyPath: key] = value
            home.save(draft)
        })
    }

    private func preference(_ key: WritableKeyPath<HomeSettings, Bool>) -> Binding<Bool> {
        Binding(get: { home.settings?[keyPath: key] == true }, set: { value in
            guard var draft = home.settings else { return }
            draft[keyPath: key] = value
            home.save(draft)
        })
    }
}

private struct SessionHistoryView: View {
    let library: Library
    let home: HomeSharing
    @State private var machineID: UUID?
    @State private var day: Day?
    @State private var choosing = false
    @State private var live = false
    @State private var sending = false
    @State private var confirmation: Confirmation?
    @State private var receipt: SessionHistory.Receipt?

    private struct Confirmation: Identifiable {
        let id = UUID()
        let settings: HomeSettings
        let machine: UUID
        let night: Night
        let live: Bool
    }

    var body: some View {
        List {
            if let settings = home.settings {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "calendar.badge.clock").font(.title).foregroundStyle(Color.seafoam)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(settings.label).font(.system(.title2, design: .rounded, weight: .bold))
                            Text((try? settings.destination().host) ?? String(localized: "Check your address")).font(.subheadline)
                        }
                    }
                    .padding(.vertical, 8).foregroundStyle(.white).listRowBackground(NightSky())
                } footer: {
                    Text("Requires the OpenSnooze integration 0.4.0 or later. A direct webhook can run actions on any message.")
                        .foregroundStyle(Color.detailText)
                }
                let profiles = library.book.machines.filter { SessionHistory.route($0, settings) != nil }
                if library.saved, let profile = profiles.first(where: { $0.id == (machineID ?? library.book.selected) }) ?? profiles.first {
                    let nights = AirSenseSummary.nightly(profile.archive).nights.filter { !SessionHistory.intervals($0).isEmpty }
                    let night = nights.first { $0.day == day } ?? nights.last
                    Section("Choose a night") {
                        if profiles.count > 1 {
                            Picker("Machine", selection: Binding(get: { profile.id }, set: {
                                machineID = $0
                                day = nil
                                reset()
                            })) {
                                ForEach(profiles) { Text($0.name).tag($0.id) }
                            }
                        } else {
                            LabeledContent("Machine", value: profile.name)
                        }
                        if let night {
                            Button { choosing = true } label: {
                                LabeledContent("Recorded night", value: night.day.label)
                            }
                            .diagnosticSheet(isPresented: $choosing) {
                                NightPicker(title: String(localized: "Choose a night"), nights: nights, selected: night.day) {
                                    day = $0.day
                                    reset()
                                }
                            }
                        }
                    }
                    if let night {
                        preview(profile, night, settings)
                            .onChange(of: profile.id) { reset() }
                            .onChange(of: night.day) { reset() }
                    } else {
                        Text("This machine has no saved sessions with both a start and end time. Try another machine or save a completed report.")
                    }
                } else {
                    Text("Save a real machine report first. If you limit sharing by machine, allow both session events for the machine you want.")
                }
            }
        }
        .navigationTitle("Replay previous night")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: home.settings) { reset() }
        .contentMargins(.top, 10, for: .scrollContent)
        .listSectionSpacing(16)
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .disabled(sending)
        .navigationBarBackButtonHidden(sending)
        .alert(item: $confirmation) { choice in
            let destination = choice.settings.label
            let data = String(localized: "Send session times for \(choice.night.day.label) to \(destination)?")
            return Alert(title: Text(choice.live ? String(localized: "Run real routines now?") : String(localized: "Save to Therapy history?")),
                         message: Text(data + (choice.live
                            ? String(localized: " Bedtime and wake-up actions can both happen now, including lights and shades.")
                            : String(localized: " The OpenSnooze integration saves them to Calendar. No readings are included."))),
                         primaryButton: choice.live
                            ? .destructive(Text("Run now")) { send(choice) }
                            : .default(Text("Save to calendar")) { send(choice) },
                         secondaryButton: .cancel())
        }
    }

    @ViewBuilder
    private func preview(_ profile: MachineProfile, _ night: Night, _ settings: HomeSettings) -> some View {
        let zone = night.originZone ?? profile.archive.zone
        let spans = SessionHistory.intervals(night)
        Section {
            ForEach(spans.indices, id: \.self) { index in
                let span = spans[index]
                ViewThatFits(in: .horizontal) {
                    HStack {
                        timestamp(span.start, zone).fixedSize()
                        Spacer(minLength: 8)
                        Image(systemName: "arrow.right").foregroundStyle(Color.lagoon)
                        Spacer(minLength: 8)
                        timestamp(span.end, zone).fixedSize()
                    }.fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 10) {
                        Label { timestamp(span.start, zone) } icon: { Image(systemName: "moon.stars") }
                        Label { timestamp(span.end, zone) } icon: { Image(systemName: "sunrise") }
                    }
                }.accessibilityElement(children: .combine).padding(.vertical, 4)
            }
        } header: {
            Text("Session times")
        } footer: {
            Text("Times in \(zone). Shares only times and any enabled machine ID and type. No readings.")
                .foregroundStyle(Color.detailText)
        }
        let block = library.airSense.state.active == true ? String(localized: "Wait until therapy ends to run routines.") :
            SessionHistory.liveBlock(profile, night, settings, minimum: SessionTiming.minimum, grace: SessionTiming.grace)
        let run = live && block == nil
        Section {
            Toggle("Run live routines now", isOn: $live)
                .disabled(block != nil)
                .onChange(of: block) { reset() }
                .onChange(of: live) { receipt = nil }
            if sending {
                HStack { ProgressView(); Text("Sending to Home Assistant…") }
            } else if let receipt {
                Label(receipt.message, systemImage: receipt == .saved || receipt == .replayed ? "checkmark.circle.fill" : "info.circle")
            }
            if receipt != .saved && receipt != .replayed && receipt != .alreadyRequested {
                Button {
                    confirmation = Confirmation(settings: settings, machine: profile.id, night: night, live: run)
                } label: {
                    Label(run ? String(localized: "Save and run routines") : String(localized: "Save to calendar"), systemImage: run ? "play.circle" : "calendar.badge.plus")
                }
                .disabled(settings.unencrypted || home.busy || home.testing || spans.isEmpty)
            }
        } footer: {
            Group {
                if receipt == .replayed || receipt == .alreadyRequested {
                    Text("Check the original times in Home Assistant → Calendar → Therapy history.")
                } else if let block {
                    Text(block)
                } else if run {
                    Text("Enable Allow live replay under the gear in Home Assistant → OpenSnooze. One start and one end will run a second apart. Today’s conditions apply.")
                } else {
                    Text("Only saves to the Therapy history calendar. Turn this on to let real devices respond now.")
                }
            }.foregroundStyle(Color.detailText)
        }
    }

    private func timestamp(_ date: Date, _ zone: String) -> some View {
        var format = Date.FormatStyle().month(.abbreviated).day()
        format.timeZone = TimeZone(identifier: zone) ?? .gmt
        return VStack(alignment: .leading, spacing: 2) {
            Text(clock(date, zone)).font(.headline).monospacedDigit()
            Text(date.formatted(format)).font(.subheadline).foregroundStyle(Color.detailText)
        }
    }

    private func reset() {
        live = false
        receipt = nil
    }

    private func send(_ choice: Confirmation) {
        guard !sending, library.saved, home.settings == choice.settings,
              !choice.live || library.airSense.state.active != true,
              let profile = library.book.machines.first(where: { $0.id == choice.machine }),
              AirSenseSummary.nightly(profile.archive).nights.contains(choice.night),
              let history = SessionHistory(profile: profile, night: choice.night, settings: choice.settings,
                                           live: choice.live, minimum: SessionTiming.minimum, grace: SessionTiming.grace)
        else { receipt = .changed; return }
        sending = true
        Task {
            receipt = await history.send(to: choice.settings)
            sending = false
        }
    }
}

private struct HomeSetup: View {
    @State private var draft: HomeSettings
    @State private var issue: HomeProblem?
    @State private var name: String
    @State private var confirming = false
    private let editing: HomeSharing?
    #if !targetEnvironment(macCatalyst)
    @State private var showingScanner = false
    #endif
    @Environment(\.dismiss) private var dismiss

    init(route: HomeRoute, editing: HomeSharing? = nil) {
        self.editing = editing
        let original = editing?.settings ?? HomeSettings(route: route)
        _draft = State(initialValue: original)
        _name = State(initialValue: original.nickname ?? "")
    }

    private var changedAddress: Bool {
        guard let original = editing?.settings else { return false }
        return draft.address.trimmingCharacters(in: .whitespacesAndNewlines) != original.address.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func save() {
        do {
            _ = try draft.destination()
            draft.address = draft.address.trimmingCharacters(in: .whitespacesAndNewlines)
            draft.nickname = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
            if let editing {
                guard var current = editing.settings, current.channel == draft.channel else { throw HomeProblem.storage }
                current.nickname = draft.nickname
                current.address = draft.address
                current.username = draft.username
                current.password = draft.password
                guard editing.save(current) else { throw editing.problem ?? .storage }
            } else {
                try HomeHub.shared.add(draft)
            }
            dismiss()
        } catch {
            ActivityHistory.shared.log(.home, route: draft.route, error: error)
            issue = error as? HomeProblem ?? .address
        }
    }

    var body: some View {
        Form {
            if editing == nil {
                if draft.route == .assistant { HomeAssistantIntegrationLinks() }
                Section(draft.route == .assistant ? String(localized: "Pair with Home Assistant") : String(localized: "Set up the receiver")) {
                    ForEach(draft.route.steps.indices, id: \.self) { i in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)").font(.headline).foregroundStyle(Color.lagoon)
                                .frame(width: 30, height: 30).background(Color.lagoon.opacity(0.12), in: .circle)
                            Text(draft.route.steps[i]).fixedSize(horizontal: false, vertical: true)
                        }.padding(.vertical, 4)
                    }
                }
            }
            Section {
                #if !targetEnvironment(macCatalyst)
                if draft.route == .assistant {
                    Button { showingScanner = true } label: {
                        Label("Scan QR code", systemImage: "qrcode.viewfinder")
                            .font(.headline).frame(minHeight: 44)
                    }
                    .accessibilityHint("Uses the camera to fill in the Home Assistant address.")
                }
                #endif
                TextField("Name, like Bedroom (optional)", text: $name).accessibilityLabel("Destination name")
                switch draft.route {
                case .assistant:
                    TextField("Paste the Home Assistant URL", text: $draft.address, axis: .vertical)
                        .keyboardType(.URL).textContentType(.URL)
                        .lineLimit(1...6)
                        .accessibilityLabel("Home Assistant URL")
                case .mqtt:
                    if editing != nil { Text("Changing the broker clears the username and password. Enter them again for the new broker.").font(.footnote) }
                    TextField("mqtts://broker.example.com:8883", text: $draft.address)
                        .keyboardType(.URL).accessibilityLabel("Broker address")
                    TextField("Username, if needed", text: $draft.username)
                    SecureField("Password, if needed", text: $draft.password)
                case .webhook:
                    if editing != nil {
                        Button("Replace private address") { draft.address = "" }.disabled(draft.address.isEmpty)
                    }
                    SecureField(editing != nil ? String(localized: "Paste the new webhook address") : String(localized: "Paste webhook URL"), text: $draft.address)
                        .keyboardType(.URL)
                }
                if let url = try? draft.destination(), let host = url.host {
                    LabeledContent("Send to", value: host + (url.port.map { ":\($0)" } ?? ""))
                }
                if draft.unencrypted {
                    Label(draft.route == .mqtt
                          ? String(localized: "Use a secure broker address beginning with mqtts://. Ask your broker administrator for its TLS port.")
                          : String(localized: "Ask for an HTTPS webhook from your service. If Home Assistant shows an HTTP code, use a trusted HTTPS address for the same server with the original webhook path."),
                          systemImage: "lock.fill").font(.subheadline)
                }
            } header: { Text("Connection") } footer: {
                if draft.route == .assistant {
                    Text("Keep this URL private. Anyone with it can trigger your automations.")
                }
                Text(editing == nil ? String(localized: "Your connection is saved in Keychain on this device. Saving won’t send anything. You’ll choose what to share next.") : String(localized: "Your sharing choices stay the same. Changing the address or sign-in details clears waiting updates. Renaming keeps them."))
            }
            .textInputAutocapitalization(.never).autocorrectionDisabled()
            .onChange(of: draft.address) {
                issue = nil
                if editing != nil && draft.route == .mqtt {
                    draft.username = ""
                    draft.password = ""
                }
            }
            if draft.route == .assistant {
                DisclosureGroup("Other ways to connect") {
                    #if !targetEnvironment(macCatalyst)
                    Text("First time? Add the OpenSnooze integration in Home Assistant. You can scan the code during setup. Finish setup there before sending a test.")
                    #endif
                    Text("Using an automation? Add a Webhook trigger, allow POST and keep local access on. Paste its full address above.")
                }
            }
            Section {
                if let issue {
                    Label(issue.localizedDescription, systemImage: "exclamationmark.triangle")
                    ReportButton(screen: .home, issue: .home)
                }
                SetupAction(title: editing == nil ? String(localized: "Save connection") : String(localized: "Save changes"), icon: "checkmark") {
                    if changedAddress, (try? draft.destination()) != nil { confirming = true }
                    else { save() }
                }.disabled(draft.address.isEmpty || draft.unencrypted)
            }
        }
        .fitVerticalScroll()
        .scrollDismissesKeyboard(.interactively)
        .alert("Change where updates go?", isPresented: $confirming) {
            Button("Change address", action: save)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Future updates will go to \((try? draft.destination().host) ?? String(localized: "the new address")) with your existing sharing choices. Waiting updates will be discarded.")
        }
        .navigationTitle(editing == nil ? draft.route.localizedTitle : String(localized: "Edit destination")).navigationBarTitleDisplayMode(.inline)
        #if !targetEnvironment(macCatalyst)
        .diagnosticSheet(isPresented: $showingScanner) {
            HomeAssistantScanner { address in
                guard showingScanner else { return }
                issue = nil
                draft.address = address
                showingScanner = false
            }
        }
        #endif
        .helpTools(.home, issue: issue == nil ? nil : .home)
    }
}
