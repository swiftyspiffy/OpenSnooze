import SwiftUI
import Charts

struct NightDetailsLink: View {
    let night: Night
    let reportZone: String
    let source: String

    var body: some View {
        let details = NightDetails(night)
        if !details.readings.isEmpty || night.traces?.isEmpty == false || !night.intervals.isEmpty {
            NavigationLink {
                NightReadings(night: night, reportZone: reportZone, source: source, details: details)
            } label: {
                NightDetailsSummary(details: details)
                    .panel()
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens all readings for this night.")
        }
    }
}

private struct NightReadings: View {
    let night: Night
    let reportZone: String
    let source: String
    @State private var signal = ""
    @State private var focus: Date?
    let details: NightDetails
    @Environment(\.timeZone) private var localTimeZone
    private var zone: String { localTimeZone.identifier }

    var body: some View {
        List {
            Section {
                Text(night.day.label).font(.headline)
            }
            if let traces = night.traces, !traces.isEmpty {
                ForEach(traces) { trace in
                    if let stats = trace.sampledPressure {
                        Section(trace.name.localizedLabel) {
                            let metric = Trend.signal(trace.name, trace.unit)
                            LabeledContent("Sample mean", value: metric.format(stats.average))
                            LabeledContent("Sample range", value: metric.format(stats.low) + " – " + metric.format(stats.high))
                            if let interval = trace.sampleSeconds {
                                Text("Recorded every \(interval) seconds").font(.caption).foregroundStyle(Color.detailText)
                            }
                        }
                    }
                }
                Section {
                    Signals(traces: traces, zone: zone, signal: $signal, focus: $focus, short: false)
                        .listRowInsets(EdgeInsets())
                    if let focus {
                        AtTime(traces: traces, time: focus, zone: zone) { self.focus = nil }
                            .listRowInsets(EdgeInsets())
                    }
                } footer: {
                    Text("Gaps mean no readings were recorded. The graph shows samples, which may cover only part of the night.")
                }
            } else if source == AirSenseSummary.source {
                Section {
                    Label("Want to see pressure and leak over time?", systemImage: "chart.xyaxis.line").font(.headline)
                    Text("This night has no live samples. For future nights, open Settings → Connection & activity. Turn on Live readings and Save overnight graphs, then stay connected during therapy.")
                        .font(.callout).foregroundStyle(Color.detailText)
                }
            }
            let hours = night.therapyHours(zone: reportZone, displayZone: localTimeZone)
            if !hours.isEmpty {
                Section {
                    Chart(hours) { hour in
                        BarMark(xStart: .value(String(localized: "Start"), hour.start),
                                xEnd: .value(String(localized: "End"), hour.start.addingTimeInterval(3600)),
                                y: .value(String(localized: "Minutes"), hour.minutes))
                            .foregroundStyle(Color.lagoon.gradient).cornerRadius(4)
                            .accessibilityLabel(clock(hour.start, zone))
                            .accessibilityValue(Measure.usage.format(hour.minutes))
                    }
                    .chartYScale(domain: 0...60)
                    .chartYAxis {
                        AxisMarks(values: [0, 30, 60]) { _ in
                            AxisGridLine()
                            AxisValueLabel().foregroundStyle(Color.detailText)
                        }
                    }
                    .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel(format: .dateTime.hour().minute()).foregroundStyle(Color.detailText)
                    } }
                    .environment(\.timeZone, localTimeZone)
                    .frame(height: 145).padding(.vertical, 8)
                } header: { Text("Therapy minutes by hour") } footer: {
                    Text("Each bar counts the minutes of recorded therapy in that hour. Only sessions with a start and end time are included.")
                }
            }
            if details.readings.contains(where: { $0.name.hasSuffix(" median") || $0.name.hasSuffix(" P95") }) {
                Section {
                    Text("Median is the middle reading. That’s the typical value shown on the card. P95 means 95% of readings were at or below that number. Max is the highest reading.")
                        .font(.callout).foregroundStyle(Color.detailText)
                }
            }
            if let row = night.prisma {
                Section("Löwenstein prisma") {
                    if let version = row.firmware { LabeledContent("Firmware", value: version) }
                    if row.card { Label("SD card",systemImage:"sdcard") }
                    if let minutes = row.cardMinutes, minutes != night.minutes {
                        LabeledContent("SD card", value:Measure.usage.format(Double(minutes)))
                    }
                    if row.recordedOnly { LabeledContent("Estimated therapy time", value:night.usageLabel) }
                    if row.radio { Label("Experimental Bluetooth",systemImage:"antenna.radiowaves.left.and.right") }
                    if row.card {
                        Text("RECOVER estimates deep sleep. The recorded event index counts apneas and hypopneas per recorded hour.").font(.footnote)
                    }
                }
            }
            if let row = night.travelPAP {
                TravelPAPDetails(row: row)
            }
            ForEach(details.sections, id: \.group) { section in
                Section(section.group.localizedTitle) {
                    if section.group == .pressure, source == LunaModel.bpap.source {
                        LunaPressureNotice()
                    }
                    ForEach(section.items.indices, id: \.self) { index in
                        let reading = section.items[index]
                        NightReadingRow(title: reading.name.localizedLabel, reading: reading)
                    }
                }
            }
        }
        .fitVerticalScroll()
        .navigationTitle("Night details")
        .navigationBarTitleDisplayMode(.inline)
        .helpTools(.night, counting: .detailViews)
    }
}

private struct TravelPAPDetails: View {
    let row: Night.TravelDay

    var body: some View {
        Section {
            Text("High leak time comes from the daily summary. Its percentage uses the longer of therapy time and recorded machine run time.")
            Text("The machine may include mask vent flow in its leak readings.")
        }.font(.footnote).foregroundStyle(Color.detailText)
        let groups: [(String, Int?)] = [
            (String(localized: "Pressure"), row.pressureRows), (String(localized: "Apnea"), row.apneaRows),
            (String(localized: "Hypopnea"), row.hypopneaRows), (String(localized: "Central apnea"), row.centralRows),
            (String(localized: "Snoring"), row.snoreRows), (String(localized: "Leak"), row.leakRows)
        ]
        if groups.contains(where: { $0.1 != nil }) {
            Section {
                ForEach(groups.indices, id: \.self) { i in
                    if let value = groups[i].1 { LabeledContent(groups[i].0, value: value.formatted()) }
                }
            } header: { Text("Detail records") } footer: {
                Text("These are record counts. Event times and overlap between apnea groups are unknown.")
            }
        }
    }
}

struct NightDetailsSummary: View {
    let details: NightDetails

    var body: some View {
        let highlights = details.highlights
        let count = details.readings.count
        VStack(alignment: .leading, spacing: 14) {
            Text("Night details").font(.headline)
            ForEach(highlights, id: \.title) { item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: item.symbol).foregroundStyle(Color.lagoon)
                        .frame(width: 22).accessibilityHidden(true)
                    NightReadingRow(title: item.title, reading: item.reading)
                }
            }
            if !highlights.isEmpty { Divider() }
            HStack {
                if count > 1 && count > highlights.count {
                    Text("See all \(count) readings")
                } else {
                    Text("View details")
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").accessibilityHidden(true)
            }
            .font(.callout.weight(.semibold)).foregroundStyle(.primary)
        }
        .multilineTextAlignment(.leading)
    }
}

struct NightReadingRow: View {
    let title: String
    let reading: Reading

    var body: some View {
        let label = Text(title)
        let value = Text(Trend.reading(reading.name, reading.unit).format(reading.value))
            .monospacedDigit().fontWeight(.semibold)
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                label.fixedSize()
                Spacer(minLength: 10)
                value.fixedSize()
            }
            VStack(alignment: .leading, spacing: 4) {
                label
                value
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.callout)
        .accessibilityElement(children: .combine)
    }
}
