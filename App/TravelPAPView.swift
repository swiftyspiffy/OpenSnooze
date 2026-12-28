import SwiftUI

struct TravelPAPButton: View {
    let library: Library
    var body: some View {
        Button { library.connection = .travelPAP } label: {
            Label("Luna TravelPAP", systemImage: "antenna.radiowaves.left.and.right")
        }
    }
}

struct TravelPAPView: View {
    let library: Library
    let received: (Archive) -> Void
    @State private var reader = TravelPAPReader()
    @State private var choice: TravelPAPReader.Candidate?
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
                    Text("Review nights before saving.")
                }
                ConnectionGuide(machine: .travelPAP, start: reader.scan)
            } else if reader.phase == .choosing {
                Section {
                    Text("Match the name to the serial number on your LT2000 label.")
                    ForEach(reader.devices) { item in
                        Button { choice = item } label: {
                            HStack {
                                MachineArt(model: TravelPAP.modelType).frame(width: 62)
                                VStack(alignment: .leading) {
                                    Text(verbatim: item.label).font(.headline).privacySensitive()
                                    if let saved = library.travelPAP(item.id) {
                                        Text(verbatim: saved.machine.name).font(.caption).foregroundStyle(Color.detailText)
                                    }
                                }
                            }.frame(minHeight: 48)
                        }
                    }
                    if reader.devices.contains(where: { library.travelPAP($0.id) != nil }) {
                        Toggle("Read all available nights", isOn: $fullRead)
                    }
                    Button("Search again", action: reader.scan)
                    Button("Back to setup") { reader.stop() }
                } footer: { Text("Pair only if you recognize your machine.") }
            } else {
                Section {
                    SyncStatus(title: reader.status, source: .travelPAP, connecting: reader.phase != .reading)
                    if reader.phase == .reading {
                        if reader.count > 0 { LabeledContent("Nights", value: reader.count.formatted()) }
                        Text("Stay close and keep this screen open. Reading completed nights can take a minute.")
                    } else if reader.phase == .searching {
                        Text("Match the name to the serial number on your LT2000 label.")
                    }
                    Button("Cancel") { reader.stop() }
                }
            }
        }
        .fitVerticalScroll()
        .helpTools(.equipment, issue: reader.issue, placement: .topBarLeading)
        .alert("Luna TravelPAP", isPresented: Binding(get: { choice != nil }, set: { if !$0 { choice = nil } }),
               presenting: choice) { item in
            Button("Pair and read") {
                let saved = library.travelPAP(item.id)
                let zone = saved.flatMap { TimeZone(identifier: $0.machine.archive.zone) } ?? .current
                reader.read(item, saved: fullRead ? 0 : saved?.record ?? 0, zone: zone)
            }
            Button("Cancel", role: .cancel) {}
        } message: { item in
            Text(verbatim: item.label + "\n\n" + String(localized: "Match the name to the serial number on your LT2000 label."))
        }
        .onChange(of: reader.result) {
            guard let report = reader.result, let checkpoint = reader.checkpoint else { return }
            library.travelReview = checkpoint
            let saved = library.travelPAP(checkpoint.device)?.machine.id
            let choices = library.book.backupMatches(report)
            let unbound = choices.filter { library.travelDevices[$0.id.uuidString] == nil }
            library.importTarget = saved ?? (unbound.count == 1 ? unbound[0].id : nil)
            library.makeNew = saved == nil && unbound.isEmpty && !choices.isEmpty
            received(report)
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

struct LightTripPoints: View {
    let score: TravelPAP.Score

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LabeledContent("LightTrip score", value: "\(score.total)/100").font(.headline)
            bar(String(localized: "Usage"), score.usage, 60, .lagoon)
            bar(String(localized: "Average leak"), score.leak, 20, .chartIndigo)
            bar(String(localized: "AHI"), score.events, 20, .chartRose)
            Text("Usage points include every selected day. Average use includes only days with therapy. Leak and AHI are weighted by therapy minutes.")
                .font(.footnote).foregroundStyle(Color.detailText)
        }.monospacedDigit()
    }

    private func bar(_ label: String, _ points: Int, _ maximum: Int, _ color: Color) -> some View {
        VStack(spacing: 5) {
            LabeledContent(label, value: "\(points)/\(maximum)")
            ProgressView(value: Double(points), total: Double(maximum)).tint(color).accessibilityHidden(true)
        }
    }
}

struct TravelPAPReportView: View {
    let report: TravelPAP.Report
    let end: Day

    var body: some View {
        List {
            Section {
                LabeledContent("Days of use", value: fraction(report.used, report.usagePercent))
                LabeledContent("At least \(4) hours", value: fraction(report.fourHours, report.fourHourPercent))
                LabeledContent("Average use", value: Measure.usage.format(report.averageUse.map(Double.init)))
                LabeledContent("Therapy time", value: Measure.usage.format(Double(report.minutes)))
            } header: {
                Text(end.advanced(1 - report.days).label + " – " + end.label)
            }
            if let score = report.score {
                Section { LightTripPoints(score: score).padding(.vertical, 6) }
            }
            Section {
                ForEach(report.readings, id: \.name) { reading in
                    NightReadingRow(title: reading.name.localizedLabel, reading: reading)
                }
            } footer: {
                Text("P95 is the therapy-weighted average of daily percentiles. TravelPAP leak may include mask vent flow.")
            }
        }.navigationTitle("Luna TravelPAP").navigationBarTitleDisplayMode(.inline)
    }

    private func fraction(_ count: Int, _ percent: Double) -> String {
        "\(count)/\(report.days) · " + (percent / 100).formatted(.percent.precision(.fractionLength(0...1)))
    }
}
