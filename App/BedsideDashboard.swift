import SwiftUI
import Charts

struct BedsideDashboardOptions: View {
    @Binding var dashboard: Bool
    @Binding var graph: Bool
    var body: some View {
        Toggle("Landscape dashboard", isOn: $dashboard)
        if dashboard { Toggle("Live pressure graph", isOn: $graph) }
    }
}

struct BedsideDashboard: View {
    let snapshot: BedsideSnapshot
    let ink: Color
    let seconds: Bool
    let size: CGSize
    @AppStorage("bedside.sparkline") private var graph = true
    @State private var readings: [LiveReadings] = []

    var body: some View {
        let large = min(size.height * 0.23, size.width * 0.103)
        let metrics: [BedsideScreen.Metric] = [.pressure, .leak, .rate]
        VStack(spacing: 10) {
            Spacer(minLength: 0)
            HStack(spacing: 16) {
                VStack {
                    Text(clock(snapshot.now, TimeZone.current.identifier, seconds: seconds))
                    Text(snapshot.now, format: .dateTime.weekday(.wide).month().day()).font(.title2)
                }.frame(maxWidth: .infinity)
                Divider().frame(height: large).overlay(ink.opacity(0.35))
                VStack {
                    Text(snapshot.therapyTime(seconds: seconds) ?? "—")
                    Text(snapshot.status).font(.title2)
                }.frame(maxWidth: .infinity)
            }.font(.system(size: large, weight: .semibold, design: .rounded))
            Spacer(minLength: 0)
            if let fresh = snapshot.freshReadings {
                HStack(spacing: 12) {
                    ForEach(metrics) { metric in
                        VStack(spacing: 4) {
                            Text(metric.localizedTitle).font(.title2)
                            Text(metric.value(in: fresh)?.formatted(.number.precision(.fractionLength(0...1))) ?? "—")
                                .font(.system(size: large * 0.66, weight: .medium, design: .rounded))
                            Text(metric.unit.localizedLabel).font(.headline)
                        }.frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(ink.opacity(0.07), in: .rect(cornerRadius: 22))
                    }
                }
                if graph && size.height > 400 && readings.count > 1 {
                    Chart(readings, id: \.date) { sample in
                        if let pressure = sample.pressure {
                            LineMark(x: .value("Time", sample.date), y: .value("cmH₂O", pressure))
                                .lineStyle(StrokeStyle(lineWidth: 2.5))
                        }
                    }.chartXAxis(.hidden).chartYAxis(.hidden)
                        .chartXScale(domain: snapshot.now.addingTimeInterval(-300)...snapshot.now)
                        .frame(height: size.height * 0.17)
                        .accessibilityLabel("Live pressure graph")
                }
            } else {
                Text(snapshot.help ?? snapshot.readingHint ?? String(localized: "Waiting for fresh readings")).font(.title2)
            }
            Spacer(minLength: 0)
        }
        .monospacedDigit().foregroundStyle(ink).minimumScaleFactor(0.45).lineLimit(1)
        .padding(.horizontal, size.width * 0.06).frame(width: size.width, height: size.height)
        .onChange(of: graph ? snapshot.freshReadings : nil, initial: true) { _, sample in
            guard let sample, sample.pressure != nil else { readings = []; return }
            if let last = readings.last, !last.isFresh(at: sample.date) { readings = [] }
            guard readings.last?.date != sample.date else { return }
            readings.removeAll { sample.date.timeIntervalSince($0.date) > 300 }
            readings.append(sample)
        }
    }
}
