import SwiftUI

extension Color {
    init(bedside rgb: Int) {
        self.init(red: Double((rgb >> 16) & 255) / 255,
                  green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
    }
}

/// Local-time color changes update once a minute, independently of the session timer.
struct BedsideSky: View {
    let sky: BedsideScreen.Sky
    var living = false

    private func horizon(_ date: Date) -> some View {
        let c = Calendar.current
        let hour = Double(c.component(.hour, from: date)) + Double(c.component(.minute, from: date)) / 60
        let sunrise = max(0, 1 - abs(hour - 7) / 2.5)
        let twilight = max(0, 1 - abs(hour - 19) / 3)
        let midnight = max(0, 1 - abs(hour < 12 ? hour - 1 : hour - 25) / 6)
        return ZStack {
            Color.black.opacity(0.44 * midnight)
            LinearGradient(colors: [.clear, Color(bedside: 0x553569).opacity(0.40 * twilight),
                                    Color(bedside: 0xEE8268).opacity(0.54 * twilight)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color(bedside: 0xFFD7A0), Color(bedside: 0xF7917F), .clear],
                           center: UnitPoint(x: 0.69, y: 0.91), startRadius: 0, endRadius: 415)
                .opacity(0.62 * sunrise)
        }
    }

    private var colors: [Color] {
        let palette: [Int] = switch sky {
        case .alpine: [0x040A19, 0x0B1D36, 0x18516B, 0x499A9A]
        case .dusk: [0x100D23, 0x211A39, 0x59304E, 0xD48565]
        case .aurora: [0x040B1D, 0x081C32, 0x0F3043, 0x215467]
        case .black: [0, 0, 0, 0]
        }
        return palette.map { Color(bedside: $0) }
    }

    var body: some View {
        ZStack {
            Color.black
            if sky != .black {
                let shades = colors
                LinearGradient(stops: [
                    .init(color: shades[0], location: 0), .init(color: shades[1], location: 0.52),
                    .init(color: shades[2], location: 0.76), .init(color: shades[3], location: 0.87)
                ], startPoint: .top, endPoint: .bottom)
                if living { TimelineView(.everyMinute) { horizon($0.date) } }
                Canvas { context, size in
                    let w = size.width, h = size.height
                    if sky == .aurora {
                        for i in 0...2 {
                            let tint = [0x5143AC, 0x107C95, 0x2DA68D][i]
                            let y = h * (0.14 + 0.12 * CGFloat(i))
                            var ribbon = Path()
                            ribbon.move(to: CGPoint(x: 0, y: y + h * 0.16))
                            ribbon.addCurve(to: CGPoint(x: w, y: y - h * 0.12),
                                control1: CGPoint(x: 0.56 * w, y: y - h * 0.28),
                                control2: CGPoint(x: 0.74 * w, y: y + h * 0.24))
                            ribbon.addLine(to: CGPoint(x: w, y: 0))
                            ribbon.addLine(to: .zero)
                            ribbon.closeSubpath()
                            context.fill(ribbon, with: .linearGradient(
                                Gradient(colors: [.clear, Color(bedside: tint).opacity(0.40)]),
                                startPoint: CGPoint(x: 0, y: y - h * 0.16),
                                endPoint: CGPoint(x: 0, y: y + h * 0.09)))
                        }
                    }
                    for i in 1...96 {
                        let x = CGFloat(i * 283 % 997) / 997 * w
                        let y = CGFloat(i * i * 43 % 991) / 991 * h * 0.73
                        let d = (i % 9 == 0 ? 2.2 : 1.3) * min(1.4, w / 340)
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                                     with: .color(.white.opacity(i % 9 == 0 ? 0.54 : 0.28)))
                    }
                    let ridges: [[CGFloat]] = [
                        [0.79,0.80,0.73,0.76,0.81,0.84,0.82,0.78,0.80,0.75,0.77,0.71,0.76],
                        [0.77,0.79,0.82,0.81,0.83,0.86,0.88,0.84,0.83,0.80,0.82,0.78,0.79],
                        [0.83,0.82,0.85,0.87,0.88,0.90,0.89,0.88,0.86,0.86,0.84,0.83,0.80],
                        [0.88,0.87,0.89,0.90,0.92,0.93,0.94,0.93,0.92,0.90,0.89,0.87,0.86]
                    ]
                    for (index, heights) in ridges.enumerated() {
                        var ridge = Path()
                        ridge.move(to: CGPoint(x: 0, y: h))
                        for (i, fraction) in heights.enumerated() {
                            let x = CGFloat(i) * w / CGFloat(heights.count - 1)
                            let y = fraction * h
                            if sky == .alpine || i == 0 {
                                ridge.addLine(to: CGPoint(x: x, y: y))
                            } else {
                                let dx = w / CGFloat(heights.count - 1)
                                ridge.addCurve(to: CGPoint(x: x, y: y),
                                    control1: CGPoint(x: x - dx * 0.5, y: heights[i-1] * h),
                                    control2: CGPoint(x: x - dx * 0.5, y: y))
                            }
                        }
                        ridge.addLine(to: CGPoint(x: w, y: h))
                        ridge.closeSubpath()
                        context.fill(ridge, with: .color(shades[0].opacity([0.35,0.54,0.72,0.94][index])))
                    }
                }
                LinearGradient(colors: [.clear, .black.opacity(0.34)], startPoint: .center, endPoint: .bottom)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct BedsideMoon: View {
    let tint: Color
    let size: CGFloat
    let animate: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 10, paused: !animate || reduceMotion || phase != .active)) { tick in
            let t = animate && !reduceMotion ? tick.date.timeIntervalSinceReferenceDate : 0
            let lift = sin(t * 0.56)
            ZStack {
                Circle().fill(tint.opacity(0.065)).padding(size * 0.10)
                Circle().stroke(tint.opacity(0.20), lineWidth: 1).padding(size * 0.035)
                Circle().fill(tint.opacity(0.08)).padding(size * 0.16)
                MoonPhase(light: 0.34)
                    .fill(LinearGradient(colors: [tint.opacity(0.72), tint, .white], startPoint: .top, endPoint: .bottomTrailing))
                    .rotationEffect(.degrees(141 + lift * 3)).padding(size * 0.16)
                    .shadow(color: tint.opacity(0.38), radius: size * 0.12)
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: "sparkle").font(.system(size: size * [0.16,0.09,0.075][i]))
                        .foregroundStyle(tint)
                        .scaleEffect(1 + 0.12 * sin(t * 1.15 + Double(i) * 2))
                        .offset(x: size * [0.11,0.22,-0.37][i], y: size * [-0.11,-0.31,0.28][i])
                }
            }
            .offset(y: size * 0.027 * lift)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct BedsideDial: View {
    let date: Date
    let tint: Color
    let diameter: CGFloat

    var body: some View {
        Canvas { context, size in
            let r = size.width / 2
            context.translateBy(x: r, y: r)
            func point(_ tick: Double, _ distance: CGFloat) -> CGPoint {
                let angle = tick * .pi / 30
                return CGPoint(x: sin(angle) * distance * r, y: -cos(angle) * distance * r)
            }
            func stroke(_ tick: Double, _ start: CGFloat, _ end: CGFloat, _ width: CGFloat, _ color: Color) {
                var path = Path()
                path.move(to: point(tick, start))
                path.addLine(to: point(tick, end))
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width * r, lineCap: .round))
            }
            let bounds = CGRect(x: -r, y: -r, width: 2*r, height: 2*r)
            context.fill(Path(ellipseIn: bounds), with: .color(.black.opacity(0.24)))
            context.stroke(Path(ellipseIn: bounds.insetBy(dx: 1, dy: 1)), with: .color(tint.opacity(0.28)))
            for tick in 0..<60 {
                let major = tick % 5 == 0
                stroke(Double(tick), major ? 0.82 : 0.91, 0.94, major ? 0.028 : 0.013, tint.opacity(major ? 1 : 0.5))
            }
            for hour in [3, 6, 9, 12] {
                let number = Text(String(hour)).font(.system(size: r * 0.18, weight: .medium, design: .rounded)).foregroundColor(tint)
                context.draw(number, at: point(Double(hour * 5), 0.67))
            }
            let time = Calendar.current.dateComponents([.hour, .minute], from: date)
            let minute = Double(time.minute ?? 0)
            stroke(Double((time.hour ?? 0) % 12) * 5 + minute / 12, -0.06, 0.46, 0.07, tint)
            stroke(minute, -0.10, 0.78, 0.036, .white)
            context.fill(Path(ellipseIn: bounds.insetBy(dx: r * 0.94, dy: r * 0.94)), with: .color(tint))
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement().accessibilityLabel(Text(date, style: .time))
    }
}
