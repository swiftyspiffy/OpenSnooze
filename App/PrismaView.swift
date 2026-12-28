import SwiftUI

struct PrismaButton: View {
    let library: Library
    var body: some View {
        Button { library.connection = .prisma } label: {
            Label("Löwenstein prisma", systemImage: "antenna.radiowaves.left.and.right")
        }
    }
}

struct PrismaView: View {
    let library: Library
    let received: (Archive) -> Void
    @State private var code = ""
    @State private var choice: PrismaReader.Candidate?
    @State private var forgetting = false
    @State private var storageError = false
    private var reader: PrismaReader { library.prisma }

    var body: some View {
        @Bindable var reader = reader
        List {
            Section {
                VStack(spacing: 8) {
                    MachineArt(model: Prisma.modelType).frame(width: 175)
                    Text(verbatim: reader.name ?? "prisma SMART · SOFT").font(.headline)
                    Text("SD card · Bluetooth (plus/max)").foregroundStyle(Color.detailText)
                }.frame(maxWidth:.infinity).padding(.vertical,8)
            }
            if let report = reader.report {
                Button("Review import") { received(report) }.primaryAction()
            }
            if let issue = reader.issue { Text(issue).foregroundStyle(Color.detailText) }
            switch reader.state {
            case .off, .retry:
                Section {
                    if reader.pairedID != nil {
                        Button("Connect") { reader.start(savedPair:true) }.primaryAction()
                    }
                    Button("Find my prisma") { reader.start(savedPair:false) }
                    Text("In standby, enable pairing on the machine. Choose the matching serial ending and enter the four digits shown.")
                    Text("Pairing may disconnect prisma APP.").foregroundStyle(Color.detailText)
                } header: { Text(String(localized:"Experimental Bluetooth") + " · plus / max") }
            case .scanning:
                Section("Choose a machine") {
                    if reader.candidates.isEmpty { ProgressView("Searching…") }
                    ForEach(reader.candidates) { item in
                        Button(item.label) { choice = item }
                    }
                    Button("Cancel") { reader.stop() }
                }
            case .code:
                Section {
                    SecureField("4-digit code", text:$code).keyboardType(.numberPad)
                    Button("Connect") { reader.confirm(code); code = "" }
                        .disabled(code.wholeMatch(of: /[0-9]{4}/) == nil)
                    Button("Cancel") { reader.stop(); code = "" }
                }
            case .connecting, .reading:
                Section {
                    ProgressView(reader.state == .connecting ? String(localized:"Connecting…") : String(localized:"Syncing"))
                    Button("Cancel") { reader.automatic = false; reader.stop() }
                }
            case .connected:
                Section("Live readings") {
                    LabeledContent("Connection", value: reader.active == true ? String(localized:"During therapy") : String(localized:"Connected"))
                    if reader.locked { Text("Wait for standby and try again.") }
                    if let seconds = reader.today {
                        LabeledContent("Today",value:Duration.seconds(seconds).formatted(.time(pattern:.hourMinuteSecond)))
                    }
                    value("Pressure",reader.live.pressure,"hPa*")
                    value("Leak",reader.live.leak,"L/min")
                    value("Breathing rate",reader.live.frequency,"breaths/min".localizedLabel)
                    if let mask = reader.live.mask { LabeledContent("Mask fit",value:"ML " + mask.formatted()) }
                    if reader.live.pressure != nil {
                        Text("* Live pressure units and mask levels need confirmation on your machine.").font(.footnote)
                    }
                    Button("Read nights") { reader.refresh() }.disabled(reader.active != false || reader.locked)
                    Button("Disconnect") { reader.automatic = false; reader.stop() }
                }
            }
            if reader.pairedID != nil {
                Section {
                    Toggle("Save nights automatically", isOn:$reader.automatic)
                        .disabled(reader.pairedID.flatMap(library.prismaProfile) == nil && !reader.automatic)
                    Button("Forget pairing",role:.destructive) { forgetting = true }
                } footer: {
                    Text("After saving a report, keep Bluetooth on to sync when therapy stops.")
                }
            }
            if reader.state == .off || reader.state == .retry || reader.state == .connected {
                Section("SD card") {
                    NavigationLink {
                        CardImportView(library:library,received:received,prisma:true).navigationTitle("SD card")
                    } label: { Label("prisma SMART · SOFT",systemImage:"sdcard") }
                    Text("Choose the card folder, ZIP or statistic.psstat. All summaries and the selected week of recordings are imported.")
                }
            }
        }
        .alert("Pairing may disconnect prisma APP.",isPresented:Binding(get:{ choice != nil },set:{ if !$0 { choice = nil } }),presenting:choice) { item in
            Button("Connect") { reader.connect(item.peripheral) }
            Button("Cancel",role:.cancel) {}
        } message: { item in Text(verbatim:item.label) }
        .confirmationDialog("Forget this pairing?",isPresented:$forgetting) {
            Button("Forget",role:.destructive) { do { try reader.forget() } catch { storageError = true } }
        }
        .alert("Could not access saved pairing",isPresented:$storageError) {}
        .onChange(of:reader.report) { _, report in
            if let report { received(report) }
        }
        .onDisappear { code = ""; reader.close() }
    }

    @ViewBuilder private func value(_ title: LocalizedStringKey, _ number: Double?, _ unit: String) -> some View {
        if let number { LabeledContent(title,value:number.formatted() + " " + unit) }
    }
}
