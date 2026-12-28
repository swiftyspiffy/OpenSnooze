import SwiftUI
import UserNotifications

@Observable @MainActor final class NotebookStore {
    private let file: URL
    private(set) var book = Notebook()
    private(set) var unavailable = false
    var saveFailed = false

    init(directory: URL) {
        file = directory.appending(path: "notebook.json")
        load()
    }

    func load() {
        let operation = DeveloperLog.shared.begin(.notebook)
        do {
            book = try JSONDecoder().decode(Notebook.self, from: Data(contentsOf: file))
            unavailable = false
            DeveloperLog.shared.finish(operation, .restored)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            book = Notebook()
            unavailable = false
            DeveloperLog.shared.finish(operation, .unchanged)
        } catch {
            DeveloperLog.shared.finish(operation, .failure(error))
            unavailable = true
        }
    }

    @discardableResult func update(_ edit: (inout Notebook) -> Void) -> Bool {
        if unavailable { load() }
        var next = book
        edit(&next)
        let step: DeveloperStep = next.bookmarks != book.bookmarks ? .bookmark :
            next.entries != book.entries ? .journal : next.supplies != book.supplies ? .equipment : .notebook
        let operation = DeveloperLog.shared.begin(step)
        do {
            guard !unavailable else { throw AirSenseError.storage }
            try LocalFile.prepare(file.deletingLastPathComponent())
            try JSONEncoder().encode(next).write(to: file, options: LocalFile.options())
            book = next
            DeveloperLog.shared.finish(operation, .saved)
            return true
        } catch {
            DeveloperLog.shared.finish(operation, .failure(error), issue: .save)
            saveFailed = true
            return false
        }
    }

    func clear() throws {
        do { try FileManager.default.removeItem(at: file) }
        catch let error as CocoaError where error.code == .fileNoSuchFile {}
        book = Notebook()
        unavailable = false
    }
}

struct NotebookAccess: ViewModifier {
    @Bindable var store: NotebookStore
    func body(content: Content) -> some View {
        Group {
            if store.unavailable {
                ContentUnavailableView {
                    Label("Journal and equipment unavailable", systemImage: "lock")
                } description: { Text("Unlock this device and try again.") } actions: {
                    Button("Try again") { store.load() }
                }
            } else { content }
        }
        .onAppear { if store.unavailable { store.load() } }
        .alert("Couldn’t save your changes. Unlock this device and try again.", isPresented: $store.saveFailed) {}
    }
}

// Per-window and in memory only. The protected root survives locking and report refreshes.
@MainActor @Observable final class JournalSession {
    // The editor keeps its own reference while SwiftUI dismisses the sheet.
    @MainActor @Observable final class Draft {
        let original: JournalEntry
        let night: Night?
        var entry: JournalEntry
        var edited: Bool { entry != original }

        init(_ entry: JournalEntry, night: Night?) {
            self.night = night
            original = entry
            self.entry = entry
        }
    }

    private(set) var draft: Draft?

    func begin(_ day: Day, in store: NotebookStore, night: Night?) {
        draft = Draft(store.book.entries.first { $0.day == day } ?? JournalEntry(day: day), night: night)
    }

    func close() { draft = nil }
}

struct JournalPresenter: ViewModifier {
    let store: NotebookStore
    var enabled = true
    @Environment(JournalSession.self) private var journal

    func body(content: Content) -> some View {
        content.reportSheet(isPresented: Binding(get: { enabled && journal.draft != nil }, set: { visible in
            if !visible && journal.draft?.edited == false { journal.close() }
        })) {
            if let draft = journal.draft {
                NavigationStack { JournalEditor(store: store, draft: draft) }
            }
        }
    }
}

private struct JournalEditor: View {
    let store: NotebookStore
    @Bindable var draft: JournalSession.Draft
    @Environment(JournalSession.self) private var journal
    @State private var leaving = false

    private func save() {
        if store.update({ book in
            var entry = draft.entry
            if entry.rested == draft.original.rested {
                entry.rested = book.entries.first { $0.day == entry.day }?.rested
            }
            book.save(entry)
        }) { journal.close() }
    }

    private func summary(_ night: Night) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(night.day.label).font(.headline)
                ScoreCard(night: night, sample: false)
                VStack(spacing: 14) {
                    ForEach([Trend.summary(.usage), .summary(.events), .summary(.leak), .totalLeak, .summary(.mask)]) { trend in
                        if let value = trend.value(night) {
                            LabeledContent(trend.title, value: trend.format(value)).monospacedDigit()
                        }
                    }
                    if night.readingScope == .pdfChart { Text("Estimates from PDF").font(.caption) }
                }.panel()
            }.padding()
        }.fitVerticalScroll()
    }

    private var fields: some View {
        Form {
            Section {
                Picker("Morning check-in", selection: $draft.entry.rested) {
                    Text("Not rated").tag(Int?.none)
                    ForEach(1...5, id: \.self) { Text("\($0) / 5").tag(Optional($0)) }
                }
                Text("1 = exhausted · 5 = well rested").font(.caption)
                TextField("What was different?", text: $draft.entry.note, axis: .vertical).lineLimit(3...10)
            } header: { Text(draft.entry.day.label) } footer: {
                Text("One entry per date across machines. Stays on this device and is excluded from sharing and sync.")
            }
            Section("Mask") {
                TextField("Mask name", text: Binding(get: { draft.entry.mask ?? "" },
                    set: { draft.entry.mask = $0.isEmpty ? nil : String($0.prefix(60)) }))
                if !store.book.maskNames.isEmpty {
                    Menu("Choose a mask") {
                        ForEach(store.book.maskNames, id: \.self) { name in
                            Button(name) { draft.entry.mask = name }
                        }
                        Button("Clear") { draft.entry.mask = nil }
                    }
                }
            }
            Section("Tags") {
                ForEach(JournalEntry.suggestions, id: \.self) { tag in
                    Button {
                        if !draft.entry.tags.insert(tag).inserted { draft.entry.tags.remove(tag) }
                    } label: {
                        Label(tag.localizedLabel, systemImage: draft.entry.tags.contains(tag) ? "checkmark.circle.fill" : "circle")
                            .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                    }.accessibilityValue(draft.entry.tags.contains(tag) ? String(localized: "Selected") : String(localized: "Unselected"))
                }
            }
            if store.book.entries.contains(where: { $0.day == draft.entry.day }) {
                Button("Clear this entry", role: .destructive) { draft.entry = JournalEntry(day: draft.entry.day) }
            }
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let layout = proxy.foldLayout
            if let night = draft.night, layout.second != nil {
                summary(night).inPane(layout.first)
            }
            fields.inPane(layout.second ?? layout.first)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Sleep journal")
        .onAppear { DeveloperLog.shared.log(.journal, .ready) }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    if draft.edited { leaving = true } else { journal.close() }
                }.keyboardShortcut(.cancelAction)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: save).disabled(store.unavailable)
            }
        }
        .interactiveDismissDisabled(draft.edited)
        .confirmationDialog("Save changes?", isPresented: $leaving, titleVisibility: .visible) {
            Button("Save", action: save)
            Button("Discard", role: .destructive) { journal.close() }
            Button("Keep editing", role: .cancel) {}
        }
        .onChange(of: store.unavailable) { _, locked in
            if !locked && !draft.edited { journal.begin(draft.entry.day, in: store, night: draft.night) }
        }
        .modifier(NotebookAccess(store: store))
    }
}

struct JournalView: View {
    let store: NotebookStore
    let archive: Archive
    @State private var tag = JournalEntry.suggestions[0]
    @Environment(JournalSession.self) private var journal
    @State private var choosing = false
    @State private var pending: Day?
    var body: some View {
        List {
            Section {
                NavigationLink("Compare masks") { MaskComparison(store: store, archive: archive) }
                NavigationLink("Rest and therapy") { RestReview(store: store, archive: archive) }
                NavigationLink("Compare before and after a change") {
                    ChangeView(book: store.book, nights: archive.nights, date: (archive.nights.last?.day ?? Day(local: .now)).advanced(-13).value)
                }
                Picker("Compare nights by", selection: $tag) {
                    ForEach(JournalEntry.suggestions, id: \.self) { Text($0.localizedLabel) }
                }
                GroupAverages(book: store.book, groups: store.book.tagged(tag, in: archive.nights), first: String(localized: "Tagged"), second: String(localized: "Other"))
            } footer: { Text("Uses completed nights in this history with journal entries. Other means you logged the night without that tag. Differences don’t tell us what caused them.") }
            Section("On this device") {
                if store.book.entries.isEmpty {
                    EmptyHint(title: String(localized: "Start your journal"), detail: String(localized: "Jot down how you felt or what changed. These notes stay on this device."), icon: "book.closed.fill")
                    if let latest = archive.latestForAlert {
                        Button { journal.begin(latest.day, in: store, night: latest) } label: {
                            Label(String(localized: "Write about ") + latest.day.short, systemImage: "square.and.pencil")
                        }
                    }
                }
                ForEach(store.book.entries) { entry in
                    Button { journal.begin(entry.day, in: store, night: archive.nights.first { $0.day == entry.day }) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(entry.day.label).font(.headline)
                            if let mask = entry.mask { Label(mask, systemImage: "facemask") }
                            if let rating = entry.rested { Text("\(rating) / 5").foregroundStyle(Color.lagoon) }
                            if !entry.tags.isEmpty { Text(entry.tags.sorted().map(\.localizedLabel).joined(separator: " · ")).foregroundStyle(Color.lagoon) }
                            if !entry.note.isEmpty { Text(entry.note).lineLimit(2) }
                        }
                    }
                }
            }
        }.navigationTitle("Sleep journal").modifier(NotebookAccess(store: store))
        .toolbar {
            Button("Add entry", systemImage: "plus") { choosing = true }.disabled(store.unavailable)
        }
        .diagnosticSheet(isPresented: $choosing, onDismiss: {
            if let pending { journal.begin(pending, in: store, night: archive.nights.first { $0.day == pending }); self.pending = nil }
        }) {
            if let latest = archive.latestUsable {
                NightPicker(title: String(localized: "Choose a night"), nights: archive.nights, selected: latest.day) {
                    pending = $0.day
                }
            }
        }
    }
}

private struct GroupAverages: View {
    let book: Notebook
    let groups: NightGroups
    let first: String
    let second: String
    var body: some View {
        ForEach(Measure.allCases) { metric in
            if let label = groups.label(metric) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(label).font(.headline)
                    value(first, groups.first, metric)
                    value(second, groups.second, metric)
                }.padding(.vertical, 4)
            }
        }
        let left = book.restRatings(for: groups.first)
        let right = book.restRatings(for: groups.second)
        if !left.isEmpty || !right.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("Morning check-in").font(.headline)
                rating(first, left)
                rating(second, right)
            }.padding(.vertical, 4)
        }
        if groups.first.isEmpty || groups.second.isEmpty { Text("Add nights on both sides to compare averages.").foregroundStyle(Color.detailText) }
    }
    private func rating(_ title: String, _ ratings: [Int]) -> some View {
        let length = String(localized: "\(ratings.count) nights")
        return LabeledContent("\(title) · \(length)", value: meanRestRating(ratings)).monospacedDigit()
    }
    private func value(_ title: String, _ nights: [Night], _ metric: Measure) -> some View {
        let count = nights.compactMap(metric.value).count
        let length = String(localized: "\(count) nights")
        return LabeledContent("\(title) · \(length)", value: metric.format(metric.average(nights)))
            .monospacedDigit()
    }
}

private struct ChangeView: View {
    let book: Notebook
    let nights: [Night]
    @State var date: Date
    var body: some View {
        List {
            DatePicker("First night after change", selection: $date, displayedComponents: .date).environment(\.timeZone, .gmt)
            let groups = NightGroups.change(Day(local: date, zone: .gmt), nights: nights)
            Section {
                GroupAverages(book: book, groups: groups, first: String(localized: "Before"), second: String(localized: "After"))
            } header: { Text("Up to 14 nights each side") } footer: {
                Text("Averages include recorded values from completed nights with therapy. The change date counts as after. Different leak types are kept separate. A change in results doesn’t establish a cause.")
            }
        }.navigationTitle("Before and after")
    }
}

struct EquipmentLog: View {
    let library: Library
    private var store: NotebookStore { library.notebook }
    var focusedPart: UUID?
    @State private var undo: SupplyLog.Replacement?
    @State private var editing: SupplyLog?
    @State private var deleting: SupplyLog?
    @State private var restocking: SupplyLog?
    var body: some View {
        List {
            if let undo, store.book.supplies.contains(undo.after) {
                Button("Undo replacement", systemImage: "arrow.uturn.backward") {
                    if store.update({ undo.undo(in: &$0) }) {
                        if !undo.before.isLow || undo.before.alertOnLow != true {
                            let ids = ["stock-" + undo.before.id.uuidString]
                            let center = UNUserNotificationCenter.current()
                            center.removePendingNotificationRequests(withIdentifiers: ids)
                            center.removeDeliveredNotifications(withIdentifiers: ids)
                        }
                        self.undo = nil
                    }
                }
            }
            ForEach(library.book.machines.filter { machine in
                focusedPart == nil || store.book.supplies.contains { $0.machine == machine.id && $0.id == focusedPart }
            }) { machine in
                Section(machine.name) {
                    ForEach(store.book.supplies.filter { $0.machine == machine.id && (focusedPart == nil || $0.id == focusedPart) }) { item in
                        DisclosureGroup {
                            Button("Log a replacement") { editing = item }
                            Button("Spares & usage goal") { restocking = item }
                            ForEach(item.dates.sorted(by: >)) { day in
                                NavigationLink {
                                    ChangeView(book: store.book, nights: machine.archive.nights, date: day.value)
                                } label: { Label(day.label, systemImage: "chart.bar") }
                                .swipeActions {
                                    if item.dates.count > 1 {
                                        Button("Remove date", role: .destructive) {
                                            store.update { book in
                                                if let i = book.supplies.firstIndex(where: { $0.id == item.id }) { book.supplies[i].dates.remove(day) }
                                            }
                                        }
                                    }
                                }
                            }
                            Button("Delete part", role: .destructive) { deleting = item }
                        } label: {
                            PartCard(item: item, machine: machine)
                        }
                    }
                    if !store.book.supplies.contains(where: { $0.machine == machine.id }) {
                        Label("Add your mask, filter or tubing to track how much you’ve used it and how many spares you have.", systemImage: "shippingbox").foregroundStyle(Color.detailText)
                    }
                    Button("Add a part", systemImage: "plus.circle.fill") {
                        editing = SupplyLog(machine: machine.id, part: SupplyLog.parts[0], dates: [])
                    }
                }
            }
            Text("Tap a date to compare nights before and after replacement. Swipe a date to remove it. Time includes all therapy recorded on that machine since the latest date, including partial nights. This log stays on this device.")
        }
        .navigationTitle("Equipment log")
        .modifier(NotebookAccess(store: store))
        .diagnosticSheet(item: $editing) { item in
            SupplyEditor(store: store, draft: item, replaced: { undo = $0 })
        }
        .diagnosticSheet(item: $restocking) { item in SupplyEditor(store: store, draft: item, stockOnly: true) }
        .confirmationDialog("Delete this part and its history?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), presenting: deleting) { item in
            Button("Delete part", role: .destructive) { store.update { $0.supplies.removeAll { $0.id == item.id } } }
        }
    }
}

private struct SupplyEditor: View {
    let store: NotebookStore
    @State var draft: SupplyLog
    var stockOnly = false
    var replaced: (SupplyLog.Replacement) -> Void = { _ in }
    @State private var useSpare = true
    @State private var denied = false
    @State private var saving = false
    @State private var date = Day(local: .now).value
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Picker("Part", selection: $draft.part) {
                    ForEach(SupplyLog.parts, id: \.self) { Text($0.localizedLabel) }
                }.disabled(!draft.dates.isEmpty)
                TextField("Name (optional)", text: $draft.name)
                if !stockOnly {
                    DatePicker("First night of use", selection: $date, in: ...Day(local: .now).value, displayedComponents: .date)
                        .environment(\.timeZone, .gmt)
                    if !draft.dates.isEmpty, !draft.dates.contains(selectedDate), (draft.spares ?? 0) > 0 {
                        Toggle("Take one from my spares", isOn: $useSpare)
                    }
                    Text("An existing date won’t use another spare.").font(.footnote)
                }
                Section("Spare supplies") {
                    Toggle("Count my spares", isOn: Binding(get: { draft.spares != nil }, set: { draft.spares = $0 ? 0 : nil }))
                    if let count = draft.spares {
                        Stepper("\(count) in reserve", value: Binding(get: { draft.spares ?? 0 }, set: { draft.spares = $0 }), in: 0...999)
                        Stepper("Low at \(draft.lowAt ?? 1) or fewer", value: Binding(get: { draft.lowAt ?? 1 }, set: { draft.lowAt = $0 }), in: 0...50)
                        Toggle("Notify when low", isOn: Binding(get: { draft.alertOnLow == true }, set: { draft.alertOnLow = $0 }))
                        if draft.isLow { Label("Time to restock", systemImage: "cart").foregroundStyle(Color.detailText) }
                    }
                }
                Section {
                    Toggle("Set my own usage goal", isOn: Binding(get: { draft.goalHours != nil }, set: { draft.goalHours = $0 ? 100 : nil }))
                    if let hours = draft.goalHours {
                        Stepper("\(hours) hours", value: Binding(get: { draft.goalHours ?? 100 }, set: { draft.goalHours = $0 }), in: 10...10000, step: 10)
                    }
                } footer: { Text("The goal is a personal counter. Follow your supplier’s instructions for replacement.") }
            }.navigationTitle(stockOnly ? String(localized: "Spares & usage") : draft.dates.isEmpty ? String(localized: "New part") : String(localized: "Replacement"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saving = true
                        Task { await save() }
                    }.disabled(saving)
                }
            }.modifier(NotebookAccess(store: store))
            .alert("Spares saved", isPresented: $denied) {
                Button("OK") { dismiss() }
            } message: { Text("We couldn’t send reminders. Check notification access in Settings. You can still see low supplies in Equipment.") }
            .interactiveDismissDisabled(saving)
        }
    }

    private var selectedDate: Day { Day(local: date, zone: .gmt) }

    private func save() async {
        defer { saving = false }
        let old = store.book.supplies.first { $0.id == draft.id }
        var part = draft
        if !stockOnly { part.replace(on: selectedDate, useSpare: old != nil && useSpare) }
        if part.spares == nil { part.alertOnLow = false }
        guard store.update({ book in
            book.supplies.removeAll { $0.id == part.id }
            book.supplies.append(part)
        }) else { return }
        // Permission denial can change the saved part again before the sheet closes.
        defer {
            if let old, let change = SupplyLog.Replacement(before: old, after: part) { replaced(change) }
        }
        let center = UNUserNotificationCenter.current()
        let id = "stock-" + part.id.uuidString
        if !part.isLow || part.alertOnLow != true { center.removeDeliveredNotifications(withIdentifiers: [id]) }
        if part.alertOnLow == true {
            do {
                guard try await center.requestAuthorization(options: [.alert, .sound]) else { throw AirSenseError.storage }
                if part.isLow && (old?.isLow != true || old?.alertOnLow != true) {
                    let content = UNMutableNotificationContent()
                    content.title = String(localized: "Time to restock")
                    content.body = String(localized: "\(part.part.localizedLabel) · \(part.spares ?? 0) left in reserve.")
                    content.sound = .default
                    try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil))
                }
            } catch {
                if store.update({ book in
                    if let i = book.supplies.firstIndex(of: part) { book.supplies[i].alertOnLow = false }
                }) { part.alertOnLow = false }
                denied = true
                return
            }
        }
        dismiss()
    }
}

private struct PartCard: View {
    let item: SupplyLog
    let machine: MachineProfile
    private var symbol: String {
        switch item.part {
        case "Mask": "facemask.fill"
        case "Cushion": "oval.inset.filled"
        case "Filter": "aqi.medium"
        case "Hose": "wind"
        case "Water chamber": "drop.fill"
        default: "headphones"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Image(systemName: symbol).font(.title2).foregroundStyle(machine.tint)
                    .frame(width: 48, height: 48).background(machine.tint.opacity(0.12), in: .circle)
                VStack(alignment: .leading) {
                    Text(item.name.isEmpty ? item.part.localizedLabel : item.part.localizedLabel + " · " + item.name).font(.headline)
                    if let start = item.dates.max() { Text(String(localized: "In use since ") + start.short).font(.callout).foregroundStyle(Color.detailText) }
                }
            }
            if let minutes = item.usage(in: machine.archive.nights) {
                Text(Measure.usage.format(Double(minutes)) + String(localized: " recorded")).font(.title3.bold())
                if let goal = item.goalHours, goal > 0 {
                    ProgressView(value: min(1, Double(minutes) / (Double(goal) * 60))).tint(machine.tint)
                    Text("Personal goal · \(goal) hours").font(.callout)
                } else if let start = item.dates.max() {
                    let recent = machine.archive.nights.filter { $0.day >= start }.suffix(14)
                    let peak = max(1, recent.map(\.minutes).max() ?? 0)
                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(recent) { night in
                            RoundedRectangle(cornerRadius: 4).fill(machine.tint)
                                .frame(maxWidth: 28).frame(height: max(2, 30 * Double(night.minutes) / Double(peak)))
                        }
                    }.accessibilityHidden(true)
                    Text("Usage over the last \(recent.count) recorded dates").font(.footnote).foregroundStyle(Color.detailText)
                }
            } else { Text("Waiting for the first night with this part.").font(.callout) }
            if let count = item.spares {
                Label(String(localized: "\(count) in reserve") + (item.isLow ? String(localized: " · Restock") : ""), systemImage: item.isLow ? "cart.fill" : "shippingbox")
                    .font(.callout.bold()).foregroundStyle(.primary)
            }
        }.padding(.vertical, 8)
    }
}

struct MaskComparison: View {
    let store: NotebookStore
    let archive: Archive
    @Environment(JournalSession.self) private var journal
    @State private var choosing = false
    @State private var pending: Night?

    var body: some View {
        List {
            Section {
                Button("Log a mask", systemImage: "plus.circle") { choosing = true }
            } footer: {
                Text("Choose the mask you used in each journal entry. Only complete, unambiguous nights in this history count. A difference between masks doesn’t establish a cause.")
            }
            let recorded = store.book.maskNames.map { name in
                (name: name, nights: store.book.maskNights(name, in: archive.nights))
            }.filter { !$0.nights.isEmpty }
            ForEach(recorded, id: \.name) { group in
                Section {
                    LabeledContent("Recorded nights", value: "\(group.nights.count)")
                    RestAverages(nights: group.nights, ratings: store.book.restRatings(for: group.nights))
                } header: { Text(group.name) }
            }
            if recorded.count < 2 {
                Text("Log two different masks to compare them.").foregroundStyle(Color.detailText)
            }
        }
        .navigationTitle("Compare masks").navigationBarTitleDisplayMode(.inline)
        .modifier(NotebookAccess(store: store))
        .diagnosticSheet(isPresented: $choosing, onDismiss: {
            if let pending { journal.begin(pending.day, in: store, night: pending); self.pending = nil }
        }) {
            if let latest = archive.latestUsable {
                NightPicker(title: String(localized: "Choose a night"), nights: archive.nights, selected: latest.day) {
                    pending = $0
                }
            }
        }
    }
}

private func meanRestRating(_ ratings: [Int]) -> String {
    guard !ratings.isEmpty else { return "—" }
    let mean = Double(ratings.reduce(0, +)) / Double(ratings.count)
    return mean.formatted(.number.precision(.fractionLength(1))) + " / 5"
}

struct RestAverages: View {
    let nights: [Night]
    var ratings: [Int] = []
    var sleep: [Double] = []

    var body: some View {
        if !ratings.isEmpty {
            average(String(localized: "Morning check-in"), meanRestRating(ratings), ratings.count)
        }
        if !sleep.isEmpty {
            average(String(localized: "Asleep"), Measure.usage.format(sleep.reduce(0,+) / Double(sleep.count)), sleep.count)
        }
        ForEach([Trend.summary(.usage), .summary(.events), .summary(.leak), .totalLeak]) { trend in
            let count = nights.compactMap(trend.value).count
            if count > 0 { average(trend.title, trend.format(trend.average(nights)), count) }
        }
    }

    private func average(_ label: String, _ value: String, _ count: Int) -> some View {
        LabeledContent {
            Text(value).monospacedDigit().fontWeight(.medium)
        } label: {
            VStack(alignment: .leading) {
                Text(label)
                Text("\(count) nights").font(.caption).foregroundStyle(Color.detailText)
            }
        }
    }
}
