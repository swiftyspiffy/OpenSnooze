import SwiftUI

private extension HomeTest {
    var icon: String {
        switch self {
        case .check: "paperplane.fill"
        case .connected: "link"
        case .disconnected: "antenna.radiowaves.left.and.right.slash"
        case .started: "play.fill"
        case .ended: "stop.fill"
        case .live: "waveform.path.ecg"
        case .partial: "clock.fill"
        case .night: "moon.stars.fill"
        case .totalLeak: "wind"
        }
    }

    var detail: String {
        switch self {
        case .check: String(localized: "Check delivery without sending readings.")
        case .connected: String(localized: "The app connects to a machine.")
        case .disconnected: String(localized: "The app loses its connection to the machine.")
        case .started: String(localized: "The machine starts blowing air for therapy.")
        case .ended: String(localized: "The therapy session ends.")
        case .live: String(localized: "A single set of readings during a session.")
        case .partial: String(localized: "A report before the night is over.")
        case .night: String(localized: "A final report with a score and mask leak.")
        case .totalLeak: String(localized: "A report that includes air from the mask vent.")
        }
    }
}

struct HomeTestView: View {
    let home: HomeSharing
    @State private var selected: HomeTest?

    var body: some View {
        List {
            if let settings = home.settings {
                Section {
                    HomeBanner(title: settings.label,
                               detail: String(localized: "Choose an event to preview. Tests use made-up readings and leave your sharing settings alone."),
                               icon: "paperplane.fill")
                    row(.check)
                } footer: {
                    Text("Tests can run real automations and change sensor values. Check your routines first.")
                }
                Section("During a session") {
                    row(.connected)
                    row(.started)
                    row(.live)
                    row(.ended)
                    row(.disconnected)
                }
                Section("Nightly reports") {
                    row(.partial)
                    row(.night)
                    row(.totalLeak)
                }
            }
        }
        .navigationTitle("Test events")
        .navigationBarTitleDisplayMode(.inline)
        .fitVerticalScroll()
        .helpTools(.home)
        .diagnosticSheet(item: $selected) { test in
            HomeTestPreview(home: home, test: test)
        }
    }

    private func row(_ test: HomeTest) -> some View {
        Button { selected = test } label: {
            HStack(spacing: 13) {
                Image(systemName: test.icon)
                    .font(.title3).foregroundStyle(Color.lagoon)
                    .frame(width: 40, height: 40).background(Color.lagoon.opacity(0.12), in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(test.localizedTitle).font(.headline)
                    switch home.testResults[test] {
                    case .sending: Text("Sending…")
                    case .pairing:
                        Label("Finish pairing in Home Assistant", systemImage: "number.square")
                            .foregroundStyle(Color.lagoon)
                    case .sent(let date):
                        Label("Sent \(date.formatted(date: .omitted, time: .standard))", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Color.lagoon)
                    case .failed(.unconfirmed):
                        Label("Delivery unconfirmed", systemImage: "questionmark.circle").foregroundStyle(Color.chartAmber)
                    case .failed:
                        Label("Couldn’t send", systemImage: "exclamationmark.circle").foregroundStyle(Color.chartRose)
                    case nil:
                        Text(test.detail).foregroundStyle(Color.detailText)
                    }
                }.font(.subheadline)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(Color.detailText)
            }
            .padding(.vertical, 4).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct HomeTestPreview: View {
    let home: HomeSharing
    let test: HomeTest
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let settings = home.settings {
                    let event = HomeEvent(simulating: test)
                    Section {
                        HomeBanner(title: test.localizedTitle, detail: test.detail, icon: test.icon)
                        LabeledContent("Send to", value: settings.label)
                        if let host = try? settings.destination().host {
                            Text(host).font(.subheadline).foregroundStyle(Color.detailText)
                        }
                    }
                    if event.event_type == .night || test == .live {
                        Section("Made-up readings") {
                            if let date = event.date, let day = Day(date) { LabeledContent("Night", value: day.label) }
                            ForEach(event.summary, id: \.self) { Text($0) }
                            if let value = event.pressure_cm_h2o { LabeledContent("Mask pressure", value: String(localized: "\(value.formatted()) cmH₂O")) }
                            if let value = event.live_leak_l_min { LabeledContent("Leak", value: String(localized: "\(value.formatted()) L/min")) }
                            if let value = event.respiratory_rate { LabeledContent("Breathing rate", value: String(localized: "\(value.formatted()) /min")) }
                            if let value = event.tidal_volume_ml { LabeledContent("Tidal volume", value: String(localized: "\(value.formatted()) mL")) }
                            if let value = event.minute_ventilation_l_min { LabeledContent("Minute ventilation", value: String(localized: "\(value.formatted()) L/min")) }
                        }
                    }
                    Section {
                        Label(test == .check ? String(localized: "This test can run real automations.")
                              : String(localized: "This can run real automations and replace readings at the destination."),
                              systemImage: "exclamationmark.triangle")
                            .font(.callout).fixedSize(horizontal: false, vertical: true)
                        if case .pairing(let digits) = home.testResults[test] {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Tailscale pairing code", systemImage: "number.square.fill")
                                    .font(.headline)
                                Text(verbatim: digits)
                                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                                    .monospacedDigit().foregroundStyle(Color.lagoon)
                                    .accessibilityLabel(digits.map(String.init).joined(separator: " "))
                                    .privacySensitive()
                                Text("Enter these digits in Home Assistant and choose Approve device. Then send another check to confirm the connection.")
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        } else if case .sent(let date) = home.testResults[test] {
                            Label("Sent \(date.formatted(date: .omitted, time: .standard))", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(Color.lagoon)
                            Text(guidance(settings.route)).font(.callout)
                        } else if case .failed(let error) = home.testResults[test] {
                            Label(error.localizedDescription, systemImage: "exclamationmark.circle")
                            if error == .unconfirmed {
                                HomeAssistantDeliveryHelp()
                            } else {
                                Text("Check the destination before trying again. It may have received the event.")
                            }
                            ReportButton(screen: .home, issue: .home)
                        }
                        Button { home.sendTest(test) } label: {
                            HStack {
                                if home.testResults[test] == .sending { ProgressView(); Text("Sending…") }
                                else { Label(home.testResults[test] == nil ? String(localized: "Send test event") : String(localized: "Send again"), systemImage: "paperplane.fill") }
                            }
                            .font(.headline).frame(maxWidth: .infinity, minHeight: 36)
                        }
                        .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).disabled(home.testing)
                    } footer: {
                        Text("Only this destination receives the test. OpenSnooze won’t retry it automatically.")
                    }
                    Section {
                        DisclosureGroup("Event details") {
                            LabeledContent(String("event_type"), value: event.event_type.rawValue)
                            if let connected = event.connected { LabeledContent("connected", value: String(connected)) }
                            if let partial = event.partial { LabeledContent("partial", value: String(partial)) }
                            LabeledContent("simulated", value: "true")
                            if settings.route == .mqtt, let topic = try? HomeMessage.event(event).publication(for: settings).topic {
                                Text(topic).font(.callout.monospaced()).textSelection(.enabled)
                            }
                            Text("Includes the send time and a new event ID.").foregroundStyle(Color.detailText)
                        }
                    }
                }
            }
            .fitVerticalScroll()
            .helpTools(.home, placement: .topBarLeading)
            .navigationTitle("Preview test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) } }
        }
    }

    private func guidance(_ route: HomeRoute) -> String {
        switch route {
        case .assistant:
            if test == .live { return String(localized: "Check the live sensors in Home Assistant. Live readings don’t trigger the Update event.") }
            if [.partial, .night, .totalLeak].contains(test) {
                return String(localized: "Check the report sensors. Home Assistant may skip older reports or a partial night that’s already complete.")
            }
            return String(localized: "Check the Update event in Home Assistant or look at your automation’s trace.")
        case .mqtt: return String(localized: "Check the topic in your MQTT app. Your subscriber must be online to see the event.")
        case .webhook: return String(localized: "Check the run history in the receiving app to see which actions ran.")
        }
    }
}
