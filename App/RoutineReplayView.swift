import SwiftUI

struct RoutineReplayView: View {
    let library: Library
    @State private var machineID: UUID?
    @State private var date: Day?
    @State private var choosing = false
    private var machines: [MachineProfile] {
        if !library.book.machines.isEmpty { return library.book.machines }
        guard let archive = library.archive, archive.isSample else { return [] }
        return [MachineProfile(id: sampleID, name: String(localized: "Example machine"), archive: archive)]
    }
    @State private var sampleID = UUID()

    var body: some View {
        let profiles = machines
        List {
            Section {
                HomeBanner(title: String(localized: "Practice a night"), detail: String(localized: "See what OpenSnooze would send with today’s settings. Nothing leaves this device."), icon: "play.rectangle.fill")
            }
            if let profile = profiles.first(where: { $0.id == (machineID ?? library.book.selected) }) ?? profiles.first {
                let nights = AirSenseSummary.nightly(profile.archive).nights.filter { $0.minutes > 0 }
                let night = nights.first { $0.day == date } ?? nights.last
                Section {
                    if profiles.count > 1 {
                        Picker("Machine", selection: Binding(get: { profile.id }, set: { machineID = $0; date = nil })) {
                            ForEach(profiles) { Text($0.name).tag($0.id) }
                        }
                    }
                    if let night {
                        Button { choosing = true } label: {
                            LabeledContent("Recorded night", value: night.day.label)
                        }
                        .diagnosticSheet(isPresented: $choosing) {
                            NightPicker(title: String(localized: "Replay a night"), nights: nights, selected: night.day) { date = $0.day }
                        }
                    }
                } footer: {
                    Text("Assumes a continuous connection and a save after the night. Live events require AirSense 11 or HMS-CPAP monitoring. Your home’s own rules run separately.")
                }
                if let night {
                    if night.intervals.isEmpty {
                        Label("No start and stop times were saved. Only the report can be previewed.", systemImage: "clock.badge.questionmark")
                    }
                    let destinations = HomeHub.shared.destinations.compactMap(\.settings)
                    if destinations.isEmpty {
                        let sample = HomeSettings(sendNights: true, sendStart: true, sendEnd: true, wakeWindow: WakeWindow())
                        preview(profile, night, sample, title: String(localized: "Example · morning filter"))
                        Text("This example waits for three hours of therapy and a stop between 6 AM and 1 PM. Add a destination to preview your own rules.").font(.callout)
                    } else {
                        ForEach(destinations, id: \.channel) { settings in
                            preview(profile, night, settings, title: settings.label)
                        }
                    }
                } else { Text("Choose a machine with at least one recorded session.") }
            } else {
                ContentUnavailableView("No recorded nights", systemImage: "moon.zzz", description: Text("Save a report or explore sample nights to try a replay."))
            }
        }
        .navigationTitle("Automation simulator")
        .navigationBarTitleDisplayMode(.inline)
        .scrollBounceBehavior(.basedOnSize)
    }

    private func preview(_ machine: MachineProfile, _ night: Night, _ settings: HomeSettings, title: String) -> some View {
        let replay = RoutineReplay(machine: machine, night: night, settings: settings,
                                   minimum: SessionTiming.minimum, grace: SessionTiming.grace)
        return Section(title) {
            ForEach(replay.steps.indices, id: \.self) { index in
                let step = replay.steps[index]
                result(clock(step.date, TimeZone.current.identifier) + (step.active ? String(localized: " · Session started") : String(localized: " · Session ended")), step.decision)
            }
            result(String(localized: "After saving"), replay.report)
            if !replay.readings.isEmpty {
                Text(replay.readings.joined(separator: "  ·  ")).font(.callout)
            }
        }
    }

    private func result(_ title: String, _ decision: RoutineReplay.Decision) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(decision.message).foregroundStyle(Color.detailText)
            }
        } icon: {
            Image(systemName: decision == .forward ? "checkmark.circle.fill" : "minus.circle")
                .foregroundStyle(decision == .forward ? Color.lagoon : .detailText)
        }.padding(.vertical, 4)
    }
}
