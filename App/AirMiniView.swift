import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct AirMiniButton: View {
    #if targetEnvironment(macCatalyst)
    static let icon = "text.viewfinder"
    static var detail: String { String(localized: "Add a night from your dashboard") }
    #else
    static let icon = "antenna.radiowaves.left.and.right"
    static var detail: String { String(localized: "Bluetooth or screenshots") }
    #endif

    let library: Library
    var body: some View {
        Button { library.connection = .airMini } label: { Label("AirMini", systemImage: Self.icon) }
    }
}

struct AirMiniView: View {
    let current: Archive?
    var initialDrop: [NSItemProvider] = []
    let received: (Archive) -> Void
    @State private var selectedZone = TimeZone.current.identifier
    private var zone: TimeZone { TimeZone(identifier: selectedZone) ?? .current }
    private var today: Day { Day(local: .now, zone: zone) }
    @State private var dropped: [NSItemProvider] = []
    private var batch: Int { photos.count + dropped.count }
    @State private var photos: [PhotosPickerItem] = []
    @State private var entries = [AirMiniDashboard]()
    @State private var index = 0
    @State private var processed = 0
    @State private var draft: AirMiniDashboard = .init()
    @Environment(Library.self) private var library
    @State private var pickingLog = false
    @State private var logURL: URL?
    @State private var fromLog = false
    private var savedMiniDays: Set<Day> {
        Set(library.book.machines.filter { $0.archive.source.hasPrefix("AirMini") }
            .flatMap { $0.archive.nights.map(\.day) })
    }
    @State private var checking = false
    @State private var problem: String?
    @State private var pointsExpanded = false
    @State private var choosingDay = false
    @State private var selectedDate = Day(local: .now).advanced(-1).value
    @FocusState private var typing: Bool

    var body: some View {
        Form {
            Section {
                Picker("Time zone", selection: $selectedZone) {
                    ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text($0) }
                }.disabled(!photos.isEmpty)
            }
            if checking {
                review
            } else {
                #if !targetEnvironment(macCatalyst)
                Section {
                    NavigationLink {
                        AirMiniBluetoothView(zone: zone, received: received)
                    } label: {
                        Label("Read over Bluetooth", systemImage: "antenna.radiowaves.left.and.right")
                    }
                    .disabled(batch > 0)
                } footer: {
                    Text("Experimental. Read up to 30 days if iOS allows access to your AirMini. You can still use screenshots below.")
                }
                #endif
                Section {
                    Label("Bring in a night", systemImage: "text.viewfinder")
                        .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Text("Sync the **AirMini app**. On **Dashboard**, tap the date to choose a night.")
                    Text("Capture the date, score and all four rows.")
                    if batch > 0 {
                        ProgressView(value: Double(processed), total: Double(batch)) {
                            Text("Reading screenshots…")
                        }
                    } else {
                        PhotosPicker(selection: $photos, maxSelectionCount: 30, selectionBehavior: .ordered, matching: .images) {
                            Label("Choose screenshots", systemImage: "photo").font(.headline).frame(minHeight: 44)
                        }
                        Button("Enter the numbers myself") { checking = true; problem = nil }
                    }
                } footer: {
                    Text("English screenshots are read on this device. OpenSnooze doesn’t keep the picture or change your pairing. For an airmini-sync JSON export, use Import from Files.")
                }
                if batch == 0 {
                    Section {
                        Button("Import usage log", systemImage: "doc.text") { pickingLog = true }
                            .disabled(logURL != nil)
                    } footer: {
                        Text("Experimental. Choose a saved AirMini feedback text file. Review dates and hours before saving. Existing AirMini dates are skipped.")
                    }
                }
                #if DEBUG
                Section {
                    NavigationLink {
                        AirMiniBluetoothCheck()
                    } label: {
                        Label("Check Bluetooth compatibility", systemImage: "antenna.radiowaves.left.and.right")
                    }
                }
                #endif
            }
            if let problem {
                Section {
                    Text(problem)
                    ReportButton(screen: .airMini, issue: .format)
                }
            }
        }
        .onAppear {
            if !checking && batch == 0 { dropped = initialDrop }
            if let current, AirMiniDashboard.canExtend(current), !checking, photos.isEmpty { selectedZone = current.zone }
        }
        .fitVerticalScroll()
        .scrollDismissesKeyboard(.interactively)
        .disabled(logURL != nil)
        .fileImporter(isPresented: $pickingLog, allowedContentTypes: [.plainText, .log]) { result in
            if case .success(let url) = result { logURL = url }
        }
        .task(id: logURL) {
            guard let url = logURL else { return }
            let date = today, existing = savedMiniDays
            defer { logURL = nil }
            let rows = try? await Task.detached(priority: .userInitiated) {
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                guard url.isFileURL, try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true
                else { throw Transfer.Problem.invalid }
                let file = try FileHandle(forReadingFrom: url)
                defer { try? file.close() }
                let data = try file.read(upToCount: 8 * 1024 * 1024 + 1) ?? Data()
                return try AirMiniDashboard.usageRows(data, today: date, excluding: existing)
            }.value
            guard !Task.isCancelled else { return }
            guard let rows, let first = rows.first else {
                problem = String(localized: "No new, unambiguous usage dates found. Try screenshots instead.")
                return
            }
            problem = nil
            entries = rows
            draft = first
            index = 0
            fromLog = true
            checking = true
        }
        .helpTools(.airMini, issue: problem == nil ? nil : .format, placement: .topBarLeading)
        .diagnosticSheet(isPresented: $choosingDay) {
            NavigationStack {
                DatePicker("Sleep night", selection: $selectedDate,
                           in: Day("2008-01-01")!.value...today.value, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .environment(\.timeZone, .gmt)
                    .padding(.horizontal)
                    .navigationTitle("Sleep night").navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { choosingDay = false }.keyboardShortcut(.cancelAction) }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Use date") {
                                draft.day = Day(local: selectedDate, zone: .gmt)
                                choosingDay = false
                            }
                        }
                    }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { typing = false }
            }
        }
        .onDrop(of: [UTType.image], isTargeted: nil) { items in
            guard !checking, batch == 0, (1...30).contains(items.count) else { return false }
            dropped = items
            return true
        }
        .task(id: batch) {
            guard batch > 0 else { return }
            processed = 0
            problem = nil
            let operation = DeveloperLog.shared.begin(.miniOCR, count: batch)
            var results = [AirMiniDashboard]()
            var unreadable = 0
            let date = today
            let images = dropped
            let picked = photos
            for i in 0..<batch {
                let data: Data?
                if images.isEmpty {
                    data = try? await picked[i].loadTransferable(type: Data.self)
                } else {
                    data = await withCheckedContinuation { continuation in
                        images[i].loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, _ in
                            continuation.resume(returning: data)
                        }
                    }
                }
                let value = await Task.detached(priority: .userInitiated) {
                    data.flatMap { try? AirMiniDashboard.readScreenshot($0, today: date) }
                }.value
                guard !Task.isCancelled else { DeveloperLog.shared.finish(operation, .cancelled); return }
                if value == nil { unreadable += 1 }
                results.append(value ?? AirMiniDashboard())
                processed += 1
            }
            DeveloperLog.shared.finish(operation, unreadable == 0 ? .succeeded : unreadable == results.count ? .invalidReport : .partial,
                                       count: results.count - unreadable)
            entries = results
            index = 0
            draft = results[0]
            checking = true
            ActivityHistory.shared.log(.mini, .ready)
            photos = []
            dropped = []
        }
    }

    @ViewBuilder private var review: some View {
        if !entries.isEmpty {
            Section(fromLog ? String(localized: "Usage") : String(localized: "Screenshots")) {
                ForEach(entries.indices, id: \.self) { i in
                    let entry = i == index ? draft : entries[i]
                    Button {
                        entries[index] = draft
                        select(i)
                    } label: {
                        HStack {
                            Image(systemName: i == index ? "pencil.circle.fill" : (fromLog ? "doc.text" : "photo"))
                            Text("\(i+1)").monospacedDigit()
                            Text(entry.day?.label ?? String(localized: "Choose date"))
                            Spacer()
                            if let row = try? entry.report(addingTo: nil, zone: zone).nights.first {
                                Text(row.usageLabel)
                            } else { Image(systemName: "exclamationmark.triangle") }
                        }
                    }
                }
                if entries.count > 1 {
                    Button(fromLog ? String(localized: "Skip") : String(localized: "Skip this screenshot"), role: .destructive) {
                        entries.remove(at: index)
                        select(min(index, entries.count-1))
                    }
                }
            }
        }
        Section {
            Text("Check against AirMini. Leave missing values blank.")
            Button {
                typing = false
                selectedDate = (draft.day ?? today.advanced(-1)).value
                choosingDay = true
            } label: {
                LabeledContent("Sleep night", value: draft.day?.label ?? String(localized: "Choose date"))
                    .frame(minHeight: 44)
            }
            number(String(localized: "Hours"), $draft.hours)
            number(String(localized: "Minutes"), $draft.minutes)
            number(String(localized: "Events per hour"), $draft.events, decimal: true)
            number(String(localized: "Mask on/off"), $draft.maskCount)
            number(String(localized: "Score out of 100"), $draft.score)
        } header: { Text("Check your night") }
        Section {
            DisclosureGroup("Score breakdown", isExpanded: $pointsExpanded) {
                number(String(localized: "Usage out of 70"), $draft.usagePoints)
                number(String(localized: "Mask seal out of 20"), $draft.sealPoints)
                number(String(localized: "Events out of 5"), $draft.eventPoints)
                number(String(localized: "Mask on/off out of 5"), $draft.maskPoints)
            }
            SetupAction(title: String(localized: "Review import"), icon: "checkmark.circle") {
                typing = false
                do {
                    if entries.isEmpty { entries = [draft] }
                    entries[index] = draft
                    DeveloperLog.shared.log(.miniCheck, .verifying, count: entries.count)
                    var seen = fromLog ? savedMiniDays : Set<Day>()
                    for (i, entry) in entries.enumerated() {
                        do { _ = try entry.report(addingTo: nil, zone: zone) }
                        catch { select(i); throw error }
                        if let day = entry.day, !seen.insert(day).inserted {
                            select(i)
                            DeveloperLog.shared.log(.miniCheck, .ambiguous)
                            problem = fromLog ? String(localized: "This date already has a report.") : String(localized: "Two screenshots have the same date. Correct one or skip a duplicate.")
                            return
                        }
                    }
                    received(try AirMiniDashboard.batch(entries, zone: zone))
                    ActivityHistory.shared.log(.mini, .succeeded)
                } catch {
                    DeveloperLog.shared.log(.miniCheck, .failure(error))
                    ActivityHistory.shared.log(.mini, .invalid, issue: .format)
                    problem = (error as? LocalizedError)?.errorDescription ?? String(localized: "Check the date and numbers.")
                    if let issue = error as? AirMiniDashboard.Problem, issue == .points || issue == .values { pointsExpanded = true }
                }
            }.disabled(draft.day == nil)
            Button("Start again") {
                checking = false
                fromLog = false
                entries = []
                index = 0
                pointsExpanded = false
                problem = nil
                draft = AirMiniDashboard()
            }
        }
    }

    private func select(_ i: Int) {
        typing = false
        index = i
        draft = entries[i]
        pointsExpanded = false
        problem = nil
    }

    private func number(_ label: String, _ binding: Binding<String>, decimal: Bool = false) -> some View {
        LabeledContent(label) {
            TextField("—", text: binding)
                .keyboardType(decimal ? .decimalPad : .numberPad)
                .multilineTextAlignment(.trailing).monospacedDigit()
                .frame(minWidth: 62, minHeight: 36).focused($typing).accessibilityLabel(label)
        }
    }
}
