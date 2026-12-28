import SwiftUI

struct DreamStationButton: View {
    let library: Library
    var body: some View {
        Button { library.connection = .dreamStation } label: {
            Label("DreamStation 2", systemImage: "antenna.radiowaves.left.and.right")
        }
    }
}

struct DreamStationView: View {
    let library: Library
    let received: (Archive) -> Void
    @State private var reader = DreamStationReader()
    @State private var choice: DreamStationReader.Candidate?
    @State private var fullRead = false
    @State private var displayID = UUID()
    @Environment(\.scenePhase) private var phase

    var body: some View {
        List {
            if let issue = reader.issue {
                ConnectionProblem(screen: .equipment, issue: issue, message: reader.status, retry: reader.scan) {
                    reader.stop()
                }
            } else if reader.phase == .idle {
                Section {
                    Label("Experimental Bluetooth", systemImage: "antenna.radiowaves.left.and.right")
                    Text("Keep this screen open. Reading older sessions may take several minutes.")
                }
                ConnectionGuide(machine: .dreamStation, start: reader.scan)
            } else if reader.phase == .choosing {
                Section {
                    Text("Choose your DreamStation 2. Look for a name starting with PR BT.")
                    ForEach(reader.devices) { item in
                        Button { choice = item } label: {
                            HStack {
                                MachineArt(model: DreamStationLog.model).frame(width: 60)
                                Text(verbatim: item.label).font(.headline)
                            }.frame(minHeight: 48)
                        }
                    }
                    if reader.devices.contains(where: { library.dreamStation($0.id) != nil }) {
                        Toggle("Read all available sessions", isOn: $fullRead)
                    }
                    Button("Search again", action: reader.scan)
                    Button("Back to setup") { reader.stop() }
                } footer: { Text("Pair only if you recognize your machine.") }
            } else {
                Section {
                    SyncStatus(title: reader.status, source: .dreamStation, connecting: reader.phase != .reading)
                    if reader.phase == .connecting {
                        Text("If prompted, confirm the matching six-digit code on both screens within 30 seconds. Use the code on your machine.")
                    } else if reader.phase == .reading {
                        Text("Keep this screen open. Reading older sessions may take several minutes.")
                    }
                    Button("Cancel") { reader.stop() }
                }
            }
        }
        .fitVerticalScroll()
        .helpTools(.equipment, issue: reader.issue, placement: .topBarLeading)
        .alert("Pair with DreamStation 2?", isPresented: Binding(get: { choice != nil }, set: { if !$0 { choice = nil } }),
               presenting: choice) { item in
            Button("Pair and read") {
                let saved = library.dreamStation(item.id)
                reader.read(item, bookmarks: fullRead ? [:] : saved?.checkpoint.bookmarks ?? [:])
            }
            Button("Cancel", role: .cancel) {}
        } message: { item in
            Text(item.label + "\n\n" + String(localized: "Pairing may replace the connection to DreamMapper or another device. You can search without pairing."))
        }
        .onChange(of: reader.result) {
            guard let archive = reader.result, let checkpoint = reader.checkpoint else { return }
            library.dreamStationReview = checkpoint
            library.importTarget = library.dreamStation(checkpoint.device)?.machine
            if library.importTarget == nil, library.book.backupMatches(archive).contains(where: {
                library.dreamStationDevices[$0.id.uuidString] != nil
            }) {
                library.makeNew = true
            }
            received(archive)
        }
        .onChange(of: phase) { if phase == .background { choice = nil; reader.stop() } }
        .onChange(of: reader.phase == .reading && phase == .active) { _, reading in
            ActiveDisplay.setAwake(reading, for: displayID)
        }
        .onDisappear {
            ActiveDisplay.setAwake(false, for: displayID)
            reader.stop()
        }
    }
}
