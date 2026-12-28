import SwiftUI
import UserNotifications

struct EquipmentView: View {
    let original: Archive
    let library: Library
    @State private var selection: UUID?

    init(archive: Archive, library: Library) {
        original = archive
        self.library = library
        _selection = State(initialValue: library.book.selected)
    }

    var body: some View {
        // Inspecting equipment must not change the report shared by Night, History and widgets.
        let book = library.book.viewing(selection) ?? library.book
        let archive = original.isSample || book.selected == library.book.selected ? original : book.current ?? original
        SettingsColumns {
            Section("Equipment in report") {
                if library.saved {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(library.book.machines) { machine in
                                Button {
                                    selection = machine.id
                                } label: {
                                    VStack {
                                        MachineArt(model: machine.modelType).frame(height: 64)
                                        MachineBadge(machine: machine).font(.footnote.bold()).multilineTextAlignment(.center)
                                    }.padding(10).frame(width: 150)
                                        .background(machine.tint.opacity(book.selected == machine.id ? 0.18 : 0.06), in: .rect(cornerRadius: 14))
                                }.buttonStyle(.plain)
                            }
                        }
                    }.scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                }
                MachinePicker(machines: book.machines, selection: $selection, title: "Filter")
                LabeledContent("Machine", value: archive.device ?? (library.book.machines.count > 1 ? String(localized: "All machines") : String(localized: "Unavailable")))
                LabeledContent("Mask", value: archive.mask ?? String(localized: "Unavailable"))
            }
            Section {
                AirSenseButton(library: library)
                #if !targetEnvironment(macCatalyst)
                AirMiniButton(library: library)
                #endif
                DreamStationButton(library: library)
                TravelPAPButton(library: library)
                PrismaButton(library: library)
                MicroButton(library: library)
            } header: { Text("Bluetooth") }
        } trailing: {
            #if targetEnvironment(macCatalyst)
            Section("Import nights") { AirMiniButton(library: library) }
            #endif
            if !archive.isSample {
                Section {
                    NavigationLink("Compare masks") { MaskComparison(store: library.notebook, archive: archive) }
                    NavigationLink { EquipmentLog(library: library) } label: {
                        let low = library.notebook.book.supplies.filter(\.isLow).count
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Equipment log & spares", systemImage: "shippingbox.fill")
                            if low > 0 { Label("\(low) low on spares", systemImage: "exclamationmark.circle").font(.callout).foregroundStyle(Color.detailText) }
                        }
                    }
                }
            }
            ReplacementSection(archive: archive, scope: book.reminderScope)
        }
        .onChange(of: book.selected) { selection = book.selected }
        .navigationTitle("Equipment").navigationBarTitleDisplayMode(.inline)
        .onAppear { DeveloperLog.shared.log(.equipment, .ready) }
        .helpTools(.equipment)
    }
}

struct ReplacementReminders: View {
    let archive: Archive
    let scope: String

    var body: some View {
        List { ReplacementSection(archive: archive, scope: scope) }
            .fitVerticalScroll()
            .navigationTitle("Replacement dates").navigationBarTitleDisplayMode(.inline)
            .helpTools(.equipment)
    }
}

private struct ReplacementSection: View {
    let archive: Archive
    let scope: String
    @State private var scheduled = Set<String>()
    @State private var error: String?
    @State private var scheduling = false
    @State private var reporting = false
    @Environment(AppSupport.self) private var support

    var body: some View {
        Section {
            if archive.supplies.isEmpty { Text("No parts were listed in this report.").foregroundStyle(Color.detailText) }
            ForEach(archive.supplies.indices, id: \.self) { i in
                let part = archive.supplies[i]
                let id = "part-\(scope)\(i)"
                VStack(alignment: .leading, spacing: 6) {
                    Text(part.category).font(.caption).foregroundStyle(Color.detailText)
                    Text(part.name.localizedLabel).font(.headline)
                    if let day = part.due {
                        Text((day < Day(local: .now) ? String(localized: "Was due ") : String(localized: "Due ")) + day.label).font(.subheadline)
                        if !archive.isSample, day > Day(local: .now) {
                            Button {
                                Task { await toggle(id, day) }
                            } label: {
                                if scheduled.contains(id) { Label("Cancel reminder", systemImage: "bell.slash") }
                                else { Label("Remind on due date", systemImage: "bell") }
                            }.buttonStyle(.borderless).disabled(scheduling)
                        }
                    } else { Text("No due date").font(.subheadline).foregroundStyle(Color.detailText) }
                }.padding(.vertical, 3)
            }
        } header: { Text("Replacement dates") } footer: {
            Text(archive.isSample ? String(localized: "Example dates only. Reminders are available for imported reports.") : String(localized: "Dates come from the export. Future reminders arrive at 9 AM local time and are cleared when you replace the report."))
        }
        .diagnosticSheet(isPresented: $reporting) {
            FeedbackView(kind: .problem, context: .init(screen: .equipment, issue: .reminder), support: support)
        }
        .task { scheduled = Set(await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier)) }
        .alert("Reminder unavailable", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("Report this problem") { reporting = true }
            Button("OK", role: .cancel) { error = nil }
        } message: { Text(error ?? "") }
    }

    private func toggle(_ id: String, _ day: Day) async {
        let center = UNUserNotificationCenter.current()
        guard !scheduling else { return }
        scheduling = true
        defer { scheduling = false }
        if scheduled.remove(id) != nil {
            center.removePendingNotificationRequests(withIdentifiers: [id])
            return
        }
        do {
            guard try await center.requestAuthorization(options: [.alert,.sound]) else {
                error = String(localized: "Enable notifications for this app in Settings to schedule a reminder.")
                return
            }
            var parts = Day.calendar.dateComponents([.year,.month,.day], from: day.value)
            parts.calendar = Calendar(identifier: .gregorian)
            parts.hour = 9
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Equipment reminder")
            content.body = String(localized: "Review your replacement dates in the app.")
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            scheduled.insert(id)
        } catch { self.error = String(localized: "Could not schedule this reminder. Try again.") }
    }
}
