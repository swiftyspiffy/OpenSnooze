import SwiftUI
import Charts

struct PersonalBand: ChartContent {
    let usual: UsualRange
    let start: Day
    let end: Day

    var body: some ChartContent {
        if usual.lower == usual.upper {
            RuleMark(y: .value(String(localized: "Typical"), usual.median))
                .foregroundStyle(Color.chartIndigo.opacity(0.75)).lineStyle(StrokeStyle(lineWidth: 3))
        } else {
            RectangleMark(xStart: .value(String(localized: "First"), start.value.addingTimeInterval(-43200)),
                          xEnd: .value(String(localized: "Last"), end.value.addingTimeInterval(43199)),
                          yStart: .value(String(localized: "Lower"), usual.lower), yEnd: .value(String(localized: "Upper"), usual.upper))
                .foregroundStyle(Color.chartIndigo.opacity(0.19))
                .accessibilityHidden(true)
        }
    }
}

struct RangeKey: View {
    let usual: UsualRange
    let trend: Trend

    var body: some View {
        DisclosureGroup {
            Text("The shaded area shows the middle half of your readings across \(usual.count) completed nights before the end date. A solid line means those readings were alike. Your usual range comes from your own history. It doesn’t set a treatment goal.")
                .font(.callout).foregroundStyle(Color.detailText).frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            Label(String(localized: "Your usual range · ") + usual.label(trend), systemImage: "rectangle.inset.filled")
                .labelStyle(.titleAndIcon).font(.subheadline.bold()).foregroundStyle(Color.chartIndigo)
        }
    }
}

struct NightReviewView: View {
    let night: Night
    let nights: [Night]

    var body: some View {
        let changes = NightChange.highlights(night, in: nights)
        if night.provisional != true, night.minutes > 0,
           let usage = UsualRange(.summary(.usage), before: night.day, in: nights) {
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(changes) { change in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(change.description).font(.headline)
                            Text("This night \(change.id.format(change.value)) · Usually \(change.id.format(change.range.median))")
                                .foregroundStyle(Color.detailText)
                            Text("\(change.range.count) previous nights").font(.footnote).foregroundStyle(Color.detailText)
                        }
                    }
                    Text("We highlight changes outside the middle half of your readings, compared with the middle value of up to 30 earlier completed nights. Small changes and missing readings are left out.")
                        .font(.callout).foregroundStyle(Color.detailText)
                }.padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading)
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Label("What changed?", systemImage: "chart.line.uptrend.xyaxis").font(.headline)
                    Text(changes.first?.description ?? String(localized: "Similar to your previous \(usage.count) nights"))
                        .font(.callout).foregroundStyle(Color.detailText)
                }
            }.panel()
        }
    }
}

struct SunriseGreeting: View {
    let night: Night
    let previous: Night?
    let hour: Int

    var body: some View {
        HStack(spacing: 12) {
            Canvas { context, size in
                let w = size.width, h = size.height
                let sun = CGPoint(x: w * 0.52, y: h * 0.46)
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(
                    Gradient(colors: [.yellow, .chartAmber, .chartRose, .chartIndigo]), center: sun, startRadius: 3, endRadius: w * 0.66))
                context.fill(Path(ellipseIn: CGRect(x: sun.x - 10, y: sun.y - 10, width: 20, height: 20)), with: .color(.white))
                for i in 0...2 {
                    let y = h * (0.53 + Double(i) * 0.13)
                    var hill = Path()
                    hill.move(to: CGPoint(x: 0, y: y))
                    hill.addQuadCurve(to: CGPoint(x: w, y: y - 6), control: CGPoint(x: w * 0.5, y: y + (i == 1 ? -12 : 11)))
                    hill.addLine(to: CGPoint(x: w, y: h))
                    hill.addLine(to: CGPoint(x: 0, y: h))
                    hill.closeSubpath()
                    context.fill(hill, with: .color(Color.dusk.opacity(0.4 + Double(i) * 0.23)))
                }
            }.frame(width: 48, height: 48).clipShape(.circle).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(hour < 12 ? String(localized: "Good morning") : String(localized: "Good afternoon")).font(.system(.title3, design: .rounded, weight: .bold))
                Text(message).font(.subheadline).foregroundStyle(Color.detailText)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var message: String {
        if night.readingScope == .pdfChart { return String(localized: "\(night.usageLabel) of therapy from your PDF.") }
        if let previous, previous.provisional != true, night.minutes >= previous.minutes + 15 {
            let difference = Measure.usage.format(Double(night.minutes - previous.minutes))
            return String(localized: "\(difference) more therapy than your previous night.")
        }
        return String(localized: "You recorded \(night.usageLabel) of therapy.")
    }
}

struct EmptyHint: View {
    let title: String
    let detail: String
    let icon: String

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().fill(Color.lagoon.opacity(0.12)).frame(width: 64, height: 64)
                Image(systemName: icon).font(.title).foregroundStyle(Color.lagoon)
                Image(systemName: "sparkle").foregroundStyle(Color.chartIndigo).offset(x: 28, y: -22)
                Image(systemName: "sparkle").font(.caption).foregroundStyle(Color.lagoon).offset(x: -30, y: 18)
            }.accessibilityHidden(true)
            Text(title).font(.headline)
            Text(detail).foregroundStyle(Color.detailText).font(.callout)
        }
        .multilineTextAlignment(.center).padding(.vertical, 8).frame(maxWidth: .infinity)
    }
}

struct MilestoneSky: View {
    @State private var visible = false
    var body: some View {
        ZStack {
            ShootingStar()
            Canvas { context, size in
                let stars = [CGPoint(x: 0.54, y: 0.18), CGPoint(x: 0.64, y: 0.08),
                             CGPoint(x: 0.75, y: 0.14), CGPoint(x: 0.85, y: 0.05), CGPoint(x: 0.93, y: 0.17)]
                    .map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
                var path = Path()
                path.addLines(stars)
                context.stroke(path, with: .color(.white.opacity(0.5)), lineWidth: 1.4)
                for point in stars {
                    context.draw(Text(Image(systemName: "sparkle")).foregroundColor(.white), at: point)
                }
            }
            .opacity(visible ? 1 : 0)
            .onAppear { withAnimation(.easeInOut(duration: 0.68).repeatCount(2, autoreverses: true)) { visible = true } }
        }.accessibilityHidden(true).allowsHitTesting(false)
    }
}


struct MomentReadout: View {
    let night: Night
    let time: Date
    let zone: String
    let stage: String?
    var showSignals = true

    var body: some View {
        let events = (night.timeline ?? []).filter {
            let elapsed = time.timeIntervalSince($0.time)
            return abs(elapsed) <= 30 || (elapsed >= 0 && elapsed < Double($0.seconds ?? 0))
        }
        let rows = Moment.rows(events)
        let usingMachine = night.recordedIntervals.contains { $0.start <= time && time < $0.end }
        VStack(alignment: .leading, spacing: 8) {
            if !night.intervals.isEmpty {
                Label(usingMachine ? String(localized: "Therapy recorded") : String(localized: "Outside recorded therapy"), systemImage: "facemask")
            }
            if let stage { Label(stage + String(localized: " sleep stage"), systemImage: "bed.double.fill") }
            ForEach(rows.indices, id: \.self) { i in
                LabeledContent(rows[i].title, value: clock(rows[i].event.time, zone, seconds: night.scoreSource != .micro))
            }
            if night.scoreSource == .micro && rows.contains(where: { $0.count > 1 }) {
                Text("The Micro records event times to the minute. Matching events are shown together.")
                    .font(.footnote).foregroundStyle(Color.detailText)
            }
            if showSignals, let traces = night.traces {
                ForEach(traces) { trace in
                    if let sample = trace.sample(at: time) {
                        LabeledContent(trace.name, value: sample.value.formatted(.number.precision(.fractionLength(0...2))) + " " + trace.unit)
                    }
                }
            }
            Text("Events within 30 seconds or in progress. Only available readings appear.").font(.footnote).foregroundStyle(Color.detailText)
        }.font(.callout).monospacedDigit().padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.lagoon.opacity(0.09), in: .rect(cornerRadius: 14))
    }
}
