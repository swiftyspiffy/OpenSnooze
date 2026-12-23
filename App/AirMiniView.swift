import SwiftUI
import PhotosUI

struct AirMiniButton: View {
    let library: Library
    var body: some View {
        Button { library.connection = .airMini } label: { Label("AirMini", systemImage: "text.viewfinder") }
    }
}

struct AirMiniView: View {
    let current: Archive?
    let received: (Archive) -> Void
    @State private var photo: PhotosPickerItem?
    @State private var checking = false
    @State private var draft = AirMiniDashboard()
    @State private var problem: String?
    @State private var pointsExpanded = false
    @State private var choosingDay = false
    @State private var selectedDate = Day(local: .now).advanced(-1).value
    @FocusState private var typing: Bool

    var body: some View {
        Form {
            if checking {
                review
            } else {
                #if DEBUG && AIRMINI_ACCESSORY
                Section {
                    NavigationLink {
                        AirMiniBluetoothView(received: received)
                    } label: {
                        Label(String(localized: "Read over Bluetooth"), systemImage: "antenna.radiowaves.left.and.right")
                    }
                } footer: { Text(String(localized: "Development only. Requires access to the AirMini accessory.")) }
                #endif
                Section {
                    Label("Bring in a night", systemImage: "text.viewfinder")
                        .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Text("Open the **AirMini app** and let it sync. On **Dashboard**, tap the date above your score to choose a night.")
                    Text("Take a screenshot with the date, score and all four rows visible. Come back here to choose it.")
                    if photo != nil {
                        HStack { ProgressView(); Text("Reading your screenshot…") }
                    } else {
                        PhotosPicker(selection: $photo, matching: .images) {
                            Label("Choose a screenshot", systemImage: "photo").font(.headline).frame(minHeight: 44)
                        }
                        Button("Enter the numbers myself") { checking = true; problem = nil }
                    }
                } footer: {
                    Text("English screenshots are read on this device. OpenSnooze doesn’t keep the picture or change your pairing. For an airmini-sync JSON export, use Import from Files.")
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
        .fitVerticalScroll()
        .scrollDismissesKeyboard(.interactively)
        .helpTools(.airMini, issue: problem == nil ? nil : .format, placement: .topBarLeading)
        .diagnosticSheet(isPresented: $choosingDay) {
            NavigationStack {
                DatePicker("Sleep night", selection: $selectedDate,
                           in: Day("2008-01-01")!.value...Day(local: .now).value, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .environment(\.timeZone, .gmt)
                    .padding(.horizontal)
                    .navigationTitle("Sleep night").navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { choosingDay = false } }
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
        .task(id: photo) {
            guard let photo else { return }
            problem = nil
            do {
                guard let data = try await photo.loadTransferable(type: Data.self) else { throw AirMiniDashboard.Problem.dashboard }
                try Task.checkCancellation()
                let values = try await Task.detached(priority: .userInitiated) {
                    try AirMiniDashboard.readScreenshot(data, today: Day(local: .now))
                }.value
                try Task.checkCancellation()
                ActivityHistory.shared.log(.mini, .ready)
                draft = values
                checking = true
            } catch {
                if !Task.isCancelled {
                    ActivityHistory.shared.log(.mini, .failed, issue: .read)
                    problem = AirMiniDashboard.Problem.dashboard.errorDescription
                }
            }
            self.photo = nil
        }
    }

    @ViewBuilder private var review: some View {
        Section {
            Text("Check the date and numbers against AirMini. You can correct any value. Leave missing numbers blank.")
            Button {
                typing = false
                selectedDate = (draft.day ?? Day(local: .now).advanced(-1)).value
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
            if let current, draft.day != nil, AirMiniDashboard.canExtend(current) {
                if current.nights.contains(where: { $0.day == draft.day }) {
                    Label("This date is already saved. Importing will replace that night and keep your other AirMini nights.", systemImage: "exclamationmark.triangle")
                } else {
                    Text("This night will be added to your AirMini report.")
                }
            }
            SetupAction(title: String(localized: "Review import"), icon: "checkmark.circle") {
                typing = false
                do {
                    received(try draft.report(addingTo: current))
                    ActivityHistory.shared.log(.mini, .succeeded)
                } catch {
                    ActivityHistory.shared.log(.mini, .invalid, issue: .format)
                    problem = (error as? LocalizedError)?.errorDescription ?? String(localized: "Check the date and numbers.")
                    if let issue = error as? AirMiniDashboard.Problem, issue == .points || issue == .values { pointsExpanded = true }
                }
            }.disabled(draft.day == nil)
            Button("Start again") {
                checking = false
                pointsExpanded = false
                problem = nil
                draft = AirMiniDashboard()
            }
        }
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
