import SwiftUI

/// The illuminated edge sweeps from a crescent to a full moon.
struct MoonPhase: Shape {
    var light: CGFloat
    var animatableData: CGFloat {
        get { light }
        set { light = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width, rect.height) / 2
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let edge = radius * (1 - 2 * light)
        let k: CGFloat = 0.552285
        var path = Path()
        path.addArc(center: center, radius: radius, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
        path.addCurve(to: CGPoint(x: center.x + edge, y: center.y),
                      control1: CGPoint(x: center.x + k * edge, y: center.y + radius),
                      control2: CGPoint(x: center.x + edge, y: center.y + k * radius))
        path.addCurve(to: CGPoint(x: center.x, y: center.y - radius),
                      control1: CGPoint(x: center.x + edge, y: center.y - k * radius),
                      control2: CGPoint(x: center.x + k * edge, y: center.y - radius))
        path.closeSubpath()
        return path
    }
}

private extension ScoreBand {
    var glow: Color {
        switch self {
        case .encouragement: Color(red: 0.79, green: 0.70, blue: 1)
        case .good: Color(red: 0.46, green: 0.82, blue: 1)
        case .great: .seafoam
        case .excellent: Color(red: 1, green: 0.80, blue: 0.62)
        case .perfect: Color(red: 1, green: 0.87, blue: 0.38)
        }
    }

    var light: CGFloat {
        switch self {
        case .encouragement: 0.27
        case .good: 0.5
        case .great: 0.72
        case .excellent: 0.9
        case .perfect: 1
        }
    }
}

struct ScoreMoon: View {
    let score: Int?
    let diameter: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        let band = score.map(ScoreBand.init)
        let glow = band?.glow ?? .seafoam
        let visible = appeared || reduceMotion
        let width = diameter * 0.115
        ZStack {
            if let score {
                let fraction = CGFloat(score) / 100
                Circle().stroke(.white.opacity(0.15), lineWidth: width)
                // Flat ends leave a visible gap at 99. Round caps used to meet at 96.
                Circle().trim(from: 0, to: visible ? fraction : 0)
                    .stroke(AngularGradient(colors: [glow, .white, glow], center: .center), lineWidth: width)
                    .rotationEffect(.degrees(-90))
                    .shadow(color: glow.opacity(0.3), radius: 5)
            }
            TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion || phase != .active)) { tick in
                let t = reduceMotion ? 0 : tick.date.timeIntervalSinceReferenceDate
                let lift = sin(t * 1.25)
                ZStack {
                    ZStack {
                        Circle().fill(glow.opacity(0.14))
                        MoonPhase(light: band?.light ?? 0.38)
                            .fill(LinearGradient(colors: [.white, glow], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .shadow(color: glow.opacity(0.48), radius: 9)
                            .rotationEffect(.degrees((visible ? -22 : -34) + lift * 7))
                    }
                    .frame(width: diameter * 0.44, height: diameter * 0.44)
                    .scaleEffect(visible ? 1 : 0.88)
                    .offset(y: lift * diameter * 0.039)
                    star(0.17, glow, sin(t * 2.35)).offset(x: -diameter * 0.244, y: -diameter * 0.226)
                    star(0.12, .white, -sin(t * 3.1)).offset(x: diameter * 0.25, y: diameter * 0.21)
                }
            }
        }
        .frame(width: diameter, height: diameter)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.48), value: appeared)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.38), value: score)
        .onAppear { appeared = true }
        .accessibilityHidden(true)
    }

    private func star(_ scale: CGFloat, _ tint: Color, _ pulse: Double) -> some View {
        Image(systemName: "sparkle")
            .font(.system(size: diameter * scale)).foregroundStyle(tint)
            .scaleEffect(1 + pulse * 0.34)
            .rotationEffect(.degrees(pulse * 16))
            .opacity(reduceMotion ? 1 : 0.7 + pulse * 0.3)
    }
}
