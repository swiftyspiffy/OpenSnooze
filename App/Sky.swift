import SwiftUI

struct NightSky: View {
    @Environment(\.strongContrast) private var strong
    var body: some View {
        ZStack {
            LinearGradient(colors:[Color(red:0.18,green:0.19,blue:0.48), .dusk, Color(red:0.05,green:0.32,blue:0.42)],
                           startPoint:.topLeading, endPoint:.bottomTrailing)
            RadialGradient(colors:[Color.indigo.opacity(strong ? 0.25 : 0.6),.clear], center:.topTrailing,
                           startRadius:0, endRadius:235)
            Canvas { context, size in
                let w = size.width, h = size.height
                for i in 1...44 {
                    let x = CGFloat(i*71 % 131)/131 * w
                    let y = CGFloat(i*i*37 % 103)/103 * h * 0.84
                    let d: CGFloat = i % 5 == 0 ? 2.5 : 1.3
                    context.fill(Path(ellipseIn:CGRect(x:x,y:y,width:d,height:d)),
                                 with:.color(.white.opacity(i % 5 == 0 ? 0.55 : 0.26)))
                }
                for i in 0..<4 {
                    let step = CGFloat(i) * h * 0.052
                    var ridge = Path()
                    ridge.move(to:CGPoint(x:0,y:h*0.69 + step))
                    ridge.addCurve(to:CGPoint(x:w,y:h*0.65 + step),control1:CGPoint(x:w*0.36,y:h*(1.13 - 0.09 * CGFloat(i))),
                                   control2:CGPoint(x:w*0.68,y:h*(0.49 + 0.16 * CGFloat(i))))
                    ridge.addLine(to:CGPoint(x:w,y:h))
                    ridge.addLine(to:CGPoint(x:0,y:h))
                    ridge.closeSubpath()
                    context.fill(ridge,with:.linearGradient(Gradient(colors:[.indigo.opacity(0.26),.seafoam.opacity(0.14)]),
                                                          startPoint:.zero,endPoint:CGPoint(x:w,y:h)))
                }
            }
        }.accessibilityHidden(true)
    }
}

/// Used on the score card only. Other NightSky backgrounds stay still.
struct TwinklingStars: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12, paused: reduceMotion || phase != .active)) { tick in
            Canvas { context, size in
                let t = reduceMotion ? 0 : tick.date.timeIntervalSinceReferenceDate
                for i in 1...10 {
                    let x = size.width * (0.57 + CGFloat(i * 17 % 38) / 100)
                    let y = size.height * CGFloat(i * 23 % 59 + 5) / 100
                    let glow = 0.55 + 0.4 * sin(t * (1.7 + Double(i % 4) * 0.35) + Double(i))
                    let d = 1 + glow * 2.5
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                                 with: .color(.white.opacity(glow)))
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The sky follows the viewer's local clock, independent of the report's time zone.
struct ScoreSky: View {
    var body: some View {
        TimelineView(.everyMinute) { tick in
            let hour = Calendar.current.component(.hour, from: tick.date)
            if hour < 5 || hour >= 21 {
                NightSky().overlay { TwinklingStars() }
            } else {
                let sunrise = hour < 9
                let sunset = hour >= 17
                let horizon: Color = sunrise ? .orange : (sunset ? .pink : .cyan)
                ZStack {
                    LinearGradient(colors: [.dusk, sky(hour), horizon.opacity(0.9)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    RadialGradient(colors: [.yellow.opacity(0.6), .clear],
                                   center: UnitPoint(x: 0.85, y: sunrise || sunset ? 0.71 : 0.16),
                                   startRadius: 0, endRadius: 108)
                    Canvas { context, size in
                        let w = size.width, h = size.height
                        for layer in 0..<3 {
                            let y = h * (0.69 + CGFloat(layer) * 0.105)
                            var ridge = Path()
                            ridge.move(to: CGPoint(x: 0, y: y))
                            ridge.addCurve(to: CGPoint(x: w, y: y - 0.1 * h),
                                           control1: CGPoint(x: w * 0.48, y: y + 0.32 * h),
                                           control2: CGPoint(x: w * 0.75, y: y - (layer == 1 ? 0.23 : 0.11) * h))
                            ridge.addLine(to: CGPoint(x: w, y: h))
                            ridge.addLine(to: CGPoint(x: 0, y: h))
                            ridge.closeSubpath()
                            context.fill(ridge, with: .color(.dusk.opacity(0.34)))
                        }
                    }
                    LinearGradient(colors: [.dusk.opacity(0.65), .dusk.opacity(0.21)],
                                   startPoint: .leading, endPoint: .trailing)
                    if sunrise || sunset { TwinklingStars().opacity(0.65) }
                }
            }
        }.accessibilityHidden(true)
    }

    private func sky(_ hour: Int) -> Color {
        if hour < 9 { return Color(red: 0.42, green: 0.36, blue: 0.67) }
        if hour >= 17 { return Color(red: 0.45, green: 0.22, blue: 0.58) }
        return Color(red: 0.03, green: 0.46, blue: 0.65)
    }
}

struct ShootingStar: View {
    @State private var crossed = false

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: -3) {
                Capsule().fill(LinearGradient(colors: [.clear, .white], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 78, height: 2)
                Image(systemName: "sparkle").foregroundStyle(.white).shadow(color: .yellow, radius: 4)
            }
            .rotationEffect(.degrees(-18))
            .position(x: crossed ? proxy.size.width + 66 : -66, y: proxy.size.height * (crossed ? 0.04 : 0.68))
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.15)) { crossed = true } }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}
