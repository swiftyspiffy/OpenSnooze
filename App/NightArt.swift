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

struct MachineArt: View {
    let model: String

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 120, size.height / 78)
            context.translateBy(x: (size.width - scale * 120) / 2, y: (size.height - scale * 78) / 2)
            context.scaleBy(x: scale, y: scale)
            let shell = [Color.white, Color(red: 0.8, green: 0.86, blue: 0.92), Color.gray]
            let panel = [Color(red: 0.22, green: 0.3, blue: 0.38), .black]
            let light = Color(red: 0.22, green: 0.94, blue: 0.77)
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ colors: [Color]) {
                let shape = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
                context.fill(shape, with: .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: x, y: y),
                                                         endPoint: CGPoint(x: x + w * 0.24, y: y + h)))
                context.stroke(shape, with: .color(.black.opacity(0.22)), lineWidth: 0.7)
            }
            func button(_ x: CGFloat, _ y: CGFloat) {
                box(x, y, 16, 10, 5, panel)
                box(x+6, y+3, 4, 4, 2, [light, .teal])
            }
            box(15, 67, 91, 6, 3, [.black.opacity(0.15), .clear])
            switch model {
            case "transcend_micro":
                box(72, 26, 30, 28, 8, panel)
                box(16, 7, 74, 62, 31, shell)
                box(18, 4, 70, 57, 29, [.white, .init(white: 0.87)])
                box(24, 10, 58, 45, 22, [.init(white: 0.91), .white])
                button(45, 17)
                for i in 0..<3 { box(39 + CGFloat(i)*11, 35, 6, 5, 2, [.gray, .black]) }
            case "airmini":
                box(3, 32, 24, 26, 7, panel)
                box(18, 16, 96, 50, 24, shell)
                box(23, 27, 87, 36, 18, panel)
                box(39, 41, 6, 6, 3, [light, .teal])
                for i in 0..<6 { box(55+CGFloat(i)*6, 36, 3, 19, 1.5, [.gray, .init(white: 0.3)]) }
                button(55, 14)
            case "hms_cpap":
                for i in 0...2 {
                    let y = CGFloat(8+i*21)
                    box(15, y, 90, 18, 6, panel)
                    box(23, y+6, 6, 6, 3, [light, .teal])
                    box(40, y+6, 51, 5, 2, shell)
                }
            default:
                box(3, 11, 114, 57, 15, shell)
                box(87, 17, 30, 45, 9, [.white.opacity(0.5), .cyan.opacity(0.18)])
                box(7, 15, 80, 44, 12, panel)
                box(17, 21, 47, 33, 5, [.black, .init(white: 0.2)])
                box(21, 25, 18, 19, 2, [.cyan, .blue])
                box(41, 25, 19, 19, 2, [.purple, .indigo])
                box(21, 46, 39, 4, 2, [.teal, .blue])
                button(40, 6)
            }
        }.aspectRatio(120/78, contentMode: .fit).accessibilityHidden(true)
    }
}
