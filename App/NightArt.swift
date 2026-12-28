import SwiftUI

struct MiniTrend: View {
    let archive: Archive
    let day: Day
    let trend: Trend
    let tint: Color
    var body: some View {
        let nights = archive.period(ending: day, days: 7)
        let points = nights.compactMap { night in
            trend.value(night).map { (x: 6 + night.day.value.timeIntervalSince(day.value) / 86400, y: $0) }
        }
        if points.count > 1, let low = points.map(\.y).min(), let high = points.map(\.y).max() {
            Canvas { context, size in
                var path = Path()
                var previous = -2.0
                for value in points {
                    let level = high == low ? 0.5 : (value.y - low) / (high - low)
                    let point = CGPoint(x: 2 + (size.width - 4) * value.x / 6, y: 2 + (size.height - 4) * (1 - level))
                    if value.x - previous > 1 { path.move(to: point) } else { path.addLine(to: point) }
                    context.fill(Path(ellipseIn: CGRect(x: point.x-1.8, y: point.y-1.8, width: 3.6, height: 3.6)), with: .color(tint))
                    previous = value.x
                }
                context.stroke(path, with: .color(tint), style: .init(lineWidth: 1.6, lineJoin: .round))
            }
            .frame(width: 42, height: 17).accessibilityHidden(true)
        }
    }
}

struct ScoreSegments: View {
    let points: [Int]
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.dynamicTypeSize) private var size
    @State private var appeared = false
    var microScore: Int?
    private var micro: Bool { microScore != nil }
    private var maximum: CGFloat { micro ? 80 : 100 }
    private var colors: [Color] { micro ? [.lagoon, .chartRose, .chartAmber] : [.lagoon, .chartIndigo, .chartRose, .chartAmber] }
    private var names: [String] {
        micro ? [String(localized: "Usage"), String(localized: "Events"), String(localized: "Sessions")]
              : [String(localized: "Usage"), String(localized: "Mask seal"), String(localized: "Events"), String(localized: "Mask on/off")]
    }

    var body: some View {
        let layout = size >= .xxLarge ? AnyLayout(VStackLayout(spacing: 16)) : AnyLayout(HStackLayout(spacing: 20))
        layout {
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.14), lineWidth: 13)
                ForEach(points.indices, id: \.self) { index in
                    let start = CGFloat(points.prefix(index).reduce(0, +)) / maximum
                    let length = max(0, CGFloat(points[index]) / maximum - 0.004)
                    Circle().trim(from: start, to: start + (appeared || reduced ? length : 0))
                        .stroke(colors[index], lineWidth: 13)
                        .rotationEffect(.degrees(-90))
                        .animation(reduced ? nil : .easeOut(duration: 0.65).delay(Double(index) * 0.13), value: appeared)
                }
                Text("\(microScore ?? points.reduce(0, +))").font(.system(size: 35, weight: .bold, design: .rounded))
            }
            .frame(width: 104, height: 104).padding(8).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 7) {
                ForEach(points.indices, id: \.self) { i in
                    HStack {
                        Circle().fill(colors[i]).frame(width: 9, height: 9)
                        Text(names[i])
                        Spacer(minLength: 4)
                        Text("\(points[i])").bold().monospacedDigit()
                    }.font(.subheadline).accessibilityElement(children: .combine)
                }
            }
        }.onAppear { appeared = true }
    }
}
