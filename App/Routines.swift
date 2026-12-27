import SwiftUI
import UserNotifications

extension HomeSettings {
    @MainActor func machinesLabel(_ library: Library) -> String {
        guard let machines else { return String(localized: "All machines") }
        if machines.isEmpty { return String(localized: "No machines") }
        return machines.map { route in
            if route.key == "hms-live" { return "HMS-CPAP live" }
            if let profile = library.book.machines.first(where: { $0.routeKey == route.key }) { return profile.name }
            if route.key == library.airSense.historyID?.uuidString { return String(localized: "Paired AirSense 11") }
            return String(localized: "Unavailable machine")
        }.joined(separator: ", ")
    }
}

struct MachineRouting: View {
    let library: Library
    let home: HomeSharing
    @Environment(\.dismiss) private var dismiss
    @Environment(\.walkthrough) private var guide
    @State private var limited = false
    @State private var choices = [MachineRoute]()
    @State private var failed = false

    private struct Source: Identifiable {
        let id: String
        let name: String
        let type: String
    }

    private var sources: [Source] {
        var list = [Source]()
        for profile in library.book.machines where !list.contains(where: { $0.id == profile.routeKey }) {
            list.append(Source(id: profile.routeKey, name: profile.name, type: profile.modelType))
        }
        if let id = library.airSense.historyID?.uuidString, !list.contains(where: { $0.id == id }) {
            list.append(Source(id: id, name: String(localized: "Paired AirSense 11"), type: "airsense_11"))
        }
        list.append(Source(id: "hms-live", name: String(localized: "HMS-CPAP live session"), type: "hms_cpap"))
        return list
    }

    private func route(for source: Source) -> MachineRoute {
        // Keep the receiver’s ID and the user's event choices when reselecting a machine.
        choices.first { $0.key == source.id }
            ?? home.settings?.machines?.first { $0.key == source.id }
            ?? MachineRoute(key: source.id, type: source.type)
    }

    private func preference(_ id: String, _ key: WritableKeyPath<MachineRoute, Bool>) -> Binding<Bool> {
        Binding(get: { choices.first { $0.key == id }?[keyPath: key] ?? false }, set: { value in
            if let i = choices.firstIndex(where: { $0.key == id }) { choices[i][keyPath: key] = value }
        })
    }

    var body: some View {
        Form {
            Section {
                Toggle("Only selected machines", isOn: $limited)
                    .guideStep(guide == .homeOnly && !limited, String(localized: "Turn this on to choose your home machine."))
            } footer: {
                Text(limited ? String(localized: "Leave your travel machine off to keep it from running routines at home. New machines stay off until you choose them. If none are selected, nothing is shared automatically.") : String(localized: "All machines can share without a machine ID. Your destination’s sharing switches still apply."))
            }
            if limited {
                Section("Use just one machine") {
                    if guide == .homeOnly {
                        Label("Choose the one that stays home. Check the events below, then tap Save.", systemImage: "hand.tap.fill")
                            .font(.callout.bold()).foregroundStyle(Color.lagoon)
                    }
                    ForEach(sources) { source in
                        Button {
                            choices = [route(for: source)]
                        } label: {
                            Label(String(localized: "Only ") + source.name, systemImage: choices.count == 1 && choices.first?.key == source.id ? "checkmark.circle.fill" : "circle")
                        }
                    }
                }
                ForEach(sources) { source in
                    Section {
                        Toggle(source.name, isOn: Binding(get: {
                            choices.contains { $0.key == source.id }
                        }, set: { on in
                            if on { choices.append(route(for: source)) }
                            else { choices.removeAll { $0.key == source.id } }
                        })).font(.headline)
                        if choices.contains(where: { $0.key == source.id }) {
                            if source.id != "hms-live" { Toggle("Night summaries", isOn: preference(source.id, \.nights)) }
                            if source.type == "airsense_11" || source.id == "hms-live" {
                                Toggle("Session started", isOn: preference(source.id, \.allowStart))
                                Toggle("Session ended", isOn: preference(source.id, \.allowEnd))
                            }
                            if source.type == "airsense_11" {
                                Toggle("Connection changes", isOn: preference(source.id, \.allowConnections))
                                Toggle("Live readings", isOn: preference(source.id, \.allowLive))
                            }
                        }
                    }
                }
                Text("The main switches at this destination must also be on. HMS-CPAP live sessions share one source. A combined report won’t be sent. Each selected machine shares its model and a random ID, never its nickname or serial number.")
            }
            Text("Changing sharing clears waiting deliveries here. The receiver must support machine IDs to show separate sensors.").font(.footnote)
            if failed { Text("Couldn’t save. Unlock this device and try again.").foregroundStyle(Color.chartRose) }
        }
        .navigationTitle("Machines")
        .onAppear {
            limited = home.settings?.machines != nil
            choices = home.settings?.machines ?? []
        }
        .toolbar {
            Button("Save") {
                guard var settings = home.settings else { return }
                settings.machines = limited ? choices.filter { c in sources.contains { $0.id == c.key } } : nil
                if home.save(settings) { dismiss() } else { failed = true }
            }
        }
    }
}

struct WakeControls: View {
    @Binding var window: WakeWindow?
    private func clock(_ key: WritableKeyPath<WakeWindow, Int>) -> Binding<Date> {
        let base = Date(timeIntervalSince1970: 1_704_153_600)
        let cal = Calendar.current
        return Binding(get: {
            let minutes = (window ?? WakeWindow())[keyPath: key]
            return cal.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: base) ?? base
        }, set: { window?[keyPath: key] = cal.component(.hour, from: $0) * 60 + cal.component(.minute, from: $0) })
    }

    var body: some View {
        Toggle("Only when waking up", isOn: Binding(get: { window != nil }, set: { window = $0 ? WakeWindow() : nil }))
        if let rule = window {
            DatePicker("From", selection: clock(\.from), displayedComponents: .hourAndMinute)
            DatePicker("Until", selection: clock(\.until), displayedComponents: .hourAndMinute)
            Picker("Session length", selection: Binding(get: { rule.minimumMinutes }, set: { window?.minimumMinutes = $0 })) {
                Text("Any length").tag(0)
                ForEach(1...10, id: \.self) { Text("At least \($0) h").tag($0 * 60) }
            }
            Text(rule.from == rule.until ? String(localized: "Equal times allow any hour.") : String(localized: "Checks the local time therapy stopped, before the break delay. Only time observed by this device counts.")).font(.footnote).foregroundStyle(Color.detailText)
        }
    }
}

struct WakeOptions: View {
    let home: HomeSharing
    @Environment(\.dismiss) private var dismiss
    @State private var window: WakeWindow?
    @State private var grace = SessionTiming.grace
    @State private var failed = false

    var body: some View {
        Form {
            Section { WakeControls(window: $window) } header: { Text("Session ended") } footer: {
                Text("Turn on Session ended at this destination. Use a dedicated destination for morning actions. Filtering stops can leave a session sensor showing active after a nap.")
            }
            Section {
                Picker("Allow a break of", selection: $grace) {
                    Text("No delay").tag(0)
                    ForEach([1, 5, 10, 15, 30], id: \.self) { Text("\($0) min").tag($0 * 60) }
                }
            } header: { Text("For all routines and alerts") } footer: {
                Text("Resume within this time to skip a stop. A delay needs a fresh machine check and can miss an event if the phone is locked. Changing the wake-up filter clears pending deliveries here.")
            }
            if failed { Text("Couldn’t save. Please try again.").foregroundStyle(Color.chartRose) }
        }
        .navigationTitle("Wake-up filter")
        .onAppear { window = home.settings?.wakeWindow }
        .toolbar {
            Button("Save") {
                guard var settings = home.settings else { return }
                settings.wakeWindow = window
                if home.save(settings) {
                    UserDefaults.standard.set(grace, forKey: SessionTiming.graceKey)
                    dismiss()
                } else { failed = true }
            }
        }
    }
}

struct RoutineHistory: View {
    @State private var channel: String?
    private var destinations: [HomeSettings] { HomeHub.shared.destinations.compactMap(\.settings) }
    var body: some View {
        List {
            Section {
                Picker("Destination", selection: $channel) {
                    Text("All").tag(String?.none)
                    ForEach(destinations, id: \.channel) { Text($0.label).tag(Optional($0.channel)) }
                }
            } footer: { Text("Sent means the receiver accepted an update. Check your automation there to see what happened next.") }
            let records = ActivityHistory.shared.records.filter {
                ($0.route != nil || [.started, .ended, .resumed].contains($0.kind)) && (channel == nil || $0.destination == channel)
            }
            if records.isEmpty {
                EmptyHint(title: String(localized: "No activity yet"), detail: String(localized: "When a session starts or ends, come back here to check what was sent."), icon: "house.and.flag.fill")
            }
            ForEach(records) { record in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: record.kind == .sent ? "checkmark.circle.fill" : record.kind == .failed ? "exclamationmark.triangle.fill" : "clock")
                        .foregroundStyle(record.kind == .failed || record.kind == .retry ? Color.chartAmber : .lagoon)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(record.title).font(.headline)
                        if let destination = destinations.first(where: { $0.channel == record.destination }) {
                            Text(destination.label)
                        }
                        if let reason = record.skipReason { Text(reason.localizedTitle).font(.subheadline) }
                        if !record.diagnostic.summary.isEmpty { Text(record.diagnostic.summary).font(.subheadline) }
                        Text(record.date.formatted(date: .abbreviated, time: .standard)).font(.footnote).foregroundStyle(Color.detailText)
                    }
                }.padding(.vertical, 4)
            }
        }.navigationTitle("Automation history")
    }
}

struct Tonight: View {
    let library: Library
    @State private var permitted = false
    @Environment(\.scenePhase) private var scene
    private var hub: HomeHub { .shared }

    var body: some View {
        let reader = library.airSense
        let connected = !reader.waitingForBluetooth && [.connected, .reading].contains(reader.phase)
        let configured = AlertEvent.allCases.contains { NotificationSettings.shared.isOn($0) } || !NotificationSettings.shared.extra.isEmpty
        List {
            Section {
                row("AirSense 11", connected && reader.listening, reader.waitingForBluetooth ? String(localized: "Turn on Bluetooth") : !connected ? String(localized: "Connect your machine") : reader.listening ? String(localized: "Connected and listening") : String(localized: "Turn on Keep connected"), .airSense)
                row(String(localized: "Automatic saves"), reader.automatic && reader.listening, reader.automatic && reader.listening ? String(localized: "Set to save after therapy") : String(localized: "Turn on Keep connected and Save nights automatically"), .airSense)
                row(String(localized: "Notifications"), permitted && configured, !configured ? String(localized: "Choose alerts if you’d like them") : permitted ? String(localized: "Allowed on this device") : String(localized: "Allow notifications in device Settings"), .alerts)
                if hub.destinations.isEmpty {
                    row(String(localized: "Smart home"), false, String(localized: "Optional · Add a destination"), .home)
                }
                ForEach(hub.destinations) { home in
                    if let settings = home.settings {
                        let route = settings.machines?.first { $0.key == reader.historyID?.uuidString }
                        let live = (settings.sendStart && (settings.machines == nil || route?.allowStart == true)) ||
                            (settings.sendEnd && (settings.machines == nil || route?.allowEnd == true))
                        let detail = home.problem != nil ? String(localized: "Check delivery") : home.queued > 0 ? String(localized: "\(home.queued) waiting to send") : !live ? String(localized: "No AirSense session events selected") : String(localized: "Session events configured")
                        row(settings.label, live && home.problem == nil && home.queued == 0, detail, .home)
                    }
                }
            } footer: { Text("Tap a row to review it. These checks show your current settings. Use Test events to verify a receiver. Keep Bluetooth on and leave OpenSnooze running in the background.") }
            NavigationLink("Automation history") { RoutineHistory() }
        }
        .navigationTitle("Ready for tonight")
        .task(id: scene) {
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            permitted = status == .authorized || status == .provisional
        }
    }
    private func row(_ title: String, _ ok: Bool, _ detail: String, _ target: Connection) -> some View {
        Button { library.connection = target } label: {
            HStack(spacing: 14) {
                Image(systemName: ok ? "checkmark.circle.fill" : "circle.dashed").font(.title2).foregroundStyle(ok ? Color.lagoon : .detailText)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(detail).font(.subheadline).foregroundStyle(Color.detailText)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Color.detailText)
            }.foregroundStyle(.primary).padding(.vertical, 6)
        }
    }
}
