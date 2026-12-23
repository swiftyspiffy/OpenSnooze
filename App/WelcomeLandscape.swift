import SwiftUI

// The heading can scroll, move into a separate pane, or grow with Dynamic Type.
// Anchor the landscape to it while letting the sky extend under the safe areas.
struct WelcomeHorizon: PreferenceKey {
    static var defaultValue: Anchor<CGRect>? { nil }
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = nextValue() ?? value
    }
}

struct WelcomeHeading: View {
    let mode: ReportLayout.Mode
    let layout: WelcomeLayout
    @ScaledMetric(relativeTo: .largeTitle) private var wordmark: CGFloat = 52
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let paired = layout.pairedGroups(mode) && mode == .continuous
        let wide = paired || (mode == .columns && layout.size.height > 500)
        let shorter = layout.splitActions(mode) && type >= .xxLarge
        VStack(spacing: wide ? 14 : 4) {
            Color.clear.frame(height: layout.artHeight(mode) * (shorter ? 0.76 : 1))
                .anchorPreference(key: WelcomeHorizon.self, value: .bounds) { $0 }
            Text("OpenSnooze")
                .font(wide ? .system(size: wordmark, weight: .bold, design: .rounded)
                      : .system(.largeTitle, design: .rounded, weight: .bold))
                .lineLimit(1).minimumScaleFactor(0.45)
                .accessibilityAddTraits(.isHeader)
            if wide {
                Text("Explore your sessions, breathing events and trends together.")
                    .font(.title3).foregroundStyle(.white.opacity(0.84))
                    .frame(maxWidth: paired ? 600 : 398)
            }
        }
        .multilineTextAlignment(.center)
        .shadow(color: .black.opacity(0.40), radius: 4, y: 2)
        .frame(maxWidth: .infinity)
        .padding(.bottom, paired ? min(42, layout.size.height * 0.036) : 0)
    }
}

struct WelcomeLandscape: View {
    var center: CGFloat?
    var backdropOnly = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var started = Date.now

    var body: some View {
        let moving = !backdropOnly && !reduceMotion && phase == .active
        ZStack {
            Canvas { context, size in
                let scene = Lake(size: size, center: center ?? size.width / 2)
                scene.draw(in: &context)
            }
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !moving)) { tick in
                let t = moving ? max(0, tick.date.timeIntervalSince(started)) : 0
                Canvas { context, size in
                    let scene = Lake(size: size, center: center ?? size.width / 2)
                    scene.lights(in: &context, time: t)
                    if !backdropOnly { scene.mark(in: &context, time: t, reveal: moving ? t : 2) }
                }
            }
        }
        .mask {
            LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .white, location: 0.17),
                                   .init(color: .white, location: 0.70), .init(color: .clear, location: 1)],
                           startPoint: .top, endPoint: .bottom)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
        .onChange(of: backdropOnly) { if !backdropOnly { started = .now } }
    }
}

private struct Lake {
    let size: CGSize
    let center: CGFloat
    var w: CGFloat { size.width }
    var h: CGFloat { size.height }
    var horizon: CGFloat { h * 0.67 }
    var extent: CGFloat { min(center * 1.05, h * 1.25) }

    func draw(in context: inout GraphicsContext) {
        let sky = Path(CGRect(x: 0, y: 0, width: w, height: horizon))
        let palette = [0x09132C, 0x162956, 0x334687, 0x8575B0, 0xFFBCAA]
        context.fill(sky, with: .linearGradient(Gradient(colors: palette.map(Color.init(bedside:))),
                                              startPoint: .zero, endPoint: CGPoint(x: 0, y: horizon)))
        // Long veils of light, with the strongest color along the lower edge.
        for i in 0..<3 {
            let y = h * (0.19 + 0.09 * CGFloat(i))
            var ribbon = Path()
            ribbon.move(to: CGPoint(x: 0, y: y))
            ribbon.addCurve(to: CGPoint(x: w, y: y - h * 0.13),
                            control1: CGPoint(x: center * 0.86, y: y + 0.54 * h),
                            control2: CGPoint(x: center * 0.96, y: y - 0.36 * h))
            ribbon.addLine(to: CGPoint(x: w, y: 0))
            ribbon.addLine(to: .zero)
            ribbon.closeSubpath()
            let tint = Color(bedside: [0x7D72FC, 0x4DEAD3, 0x75BBFF][i])
            context.fill(ribbon, with: .linearGradient(Gradient(colors: [.clear, tint.opacity(0.27)]),
                                                      startPoint: .zero, endPoint: CGPoint(x: 0, y: y + 0.14 * h)))
        }
        let focus = CGPoint(x: center, y: horizon * 0.57)
        context.fill(sky, with: .radialGradient(Gradient(colors: [Color(bedside: 0x112554), .clear]),
                                              center: focus, startRadius: h * 0.086, endRadius: h * 0.36))
        for i in 1...82 {
            let x = w * CGFloat(i * 271 % 983) / 983
            let y = h * CGFloat(i * i * 37 % 997) / 997 * 0.52
            let d = i.isMultiple(of: 7) ? 1.9 : 1.1
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                         with: .color(.white.opacity(0.25 + Double(i % 5) * 0.12)))
        }
        ridges(in: &context)
        let lake = Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon))
        context.fill(lake, with: .linearGradient(Gradient(colors: [Color(bedside: 0x263F68), Color("WelcomeNight")]),
                                               startPoint: CGPoint(x: center, y: horizon),
                                               endPoint: CGPoint(x: center, y: h * 0.83)))
        context.fill(lake, with: .radialGradient(Gradient(colors: [.seafoam.opacity(0.34), .clear]),
                                               center: CGPoint(x: center, y: horizon), startRadius: 0, endRadius: h * 0.12))
    }

    private func ridges(in context: inout GraphicsContext) {
        let colors = [0x60609C, 0x343F7C, 0x182E58, 0x0C1B37]
        for layer in colors.indices {
            let i = CGFloat(layer)
            func height(_ x: CGFloat) -> CGFloat {
                let u = (x - center) / max(1, extent)
                let side = min(1, abs(u))
                let peaks = sin(u * 11 + i * 4) * 0.045 + sin(u * 23 - i) * 0.019 + sin(u * 49) * 0.006
                return horizon - h * ((3 - i) * 0.027 + side * (0.22 - 0.035 * i + peaks))
            }
            var path = Path()
            path.move(to: CGPoint(x: 0, y: horizon))
            for x in stride(from: CGFloat.zero, through: w + 2, by: 2) {
                path.addLine(to: CGPoint(x: x, y: height(x)))
            }
            path.addLine(to: CGPoint(x: w, y: horizon))
            path.closeSubpath()
            if layer >= 2 {
                let spacing = max(3, h * 0.021)
                for j in 0...Int(w / spacing) {
                    let x = CGFloat(j) * spacing
                    let side = min(1, abs(x - center) / max(1, extent))
                    let base = height(x) + 2
                    let tree = h * (0.028 + CGFloat(j * 37 % 29) / 290) * side * side * (i - 1)
                    for tier in 0..<3 {
                        let tip = base - tree * (1 - CGFloat(tier) * 0.26)
                        let radius = tree * (0.08 + CGFloat(tier) * 0.036)
                        path.move(to: CGPoint(x: x, y: tip))
                        path.addLine(to: CGPoint(x: x + radius, y: tip + tree * 0.51))
                        path.addLine(to: CGPoint(x: x - radius, y: tip + tree * 0.51))
                        path.closeSubpath()
                    }
                }
            }
            context.fill(path, with: .color(Color(bedside: colors[layer])))
        }
    }

    func lights(in context: inout GraphicsContext, time t: Double) {
        for i in 1...16 {
            let x = center + (CGFloat(i * 23 % 37) / 18 - 1) * extent
            let y = h * (0.09 + CGFloat(i * 17 % 41) / 100)
            guard abs(x - center) > 0.24 * h else { continue }
            let glow = 0.5 + 0.5 * sin(t * 1.65 + Double(i * 13))
            sparkle(in: &context, at: CGPoint(x: x, y: y), radius: 1.3 + glow * 2.7,
                    color: .white.opacity(0.32 + 0.65 * glow))
        }
        let progress = (t.truncatingRemainder(dividingBy: 12) - 1.5) / 1.2
        if (0...1).contains(progress) {
            let tip = CGPoint(x: center + extent * (0.94 - progress * 0.64), y: h * (0.13 + progress * 0.28))
            let tail = CGPoint(x: tip.x + extent * 0.31, y: tip.y - h * 0.136)
            let tint = Color.white.opacity(sin(progress * .pi))
            var streak = Path()
            streak.move(to: tail)
            streak.addLine(to: tip)
            context.stroke(streak, with: .linearGradient(Gradient(colors: [.clear, tint]), startPoint: tail, endPoint: tip),
                           lineWidth: 1.3)
            sparkle(in: &context, at: tip, radius: 3.5, color: tint)
        }
        for i in 0..<12 {
            let pulse = sin(t * 1.9 + Double(i) * 2.2)
            let width = h * (0.045 + 0.024 * pulse + CGFloat(i % 3) * 0.016)
            let x = center - width / 2 + h * (0.062 * sin(Double(i) * 1.85) + 0.015 * pulse)
            let line = CGRect(x: x, y: horizon + h * 0.009 * CGFloat(i), width: width, height: max(0.7, h * 0.004))
            context.fill(Path(roundedRect: line, cornerRadius: 2),
                         with: .color(.seafoam.opacity((1 - CGFloat(i) / 12) * (0.52 + 0.25 * pulse))))
        }
    }

    // The open ring, breathing wave and star use the proportions of Art/Mark.svg.
    func mark(in context: inout GraphicsContext, time t: Double, reveal: Double) {
        let scale = min(h * 0.51, w * 0.43) / 1024
        let breath = sin(t * .pi / 3.5)
        context.translateBy(x: center, y: h * (0.39 + 0.009 * breath))
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -512, y: -512)
        func ease(_ start: Double, _ length: Double) -> Double {
            let x = min(1, max(0, (reveal - start) / length))
            return 1 - pow(1 - x, 3)
        }
        var ring = Path()
        ring.addArc(center: CGPoint(x: 512, y: 512), radius: 311, startAngle: .degrees(-95),
                    endAngle: .degrees(-355), clockwise: true)
        let mint = Gradient(colors: [Color(bedside: 0x71E1C5), Color(bedside: 0xBAFAEE)])
        context.stroke(ring.trimmedPath(from: 0, to: 0.12 + 0.88 * ease(0, 1.05)),
                       with: .linearGradient(mint, startPoint: CGPoint(x: 30, y: 920), endPoint: CGPoint(x: 980, y: 98)),
                       style: StrokeStyle(lineWidth: 86, lineCap: .round))
        var wave = Path()
        wave.move(to: CGPoint(x: 188, y: 550))
        wave.addCurve(to: CGPoint(x: 442, y: 425 - breath * 34), control1: CGPoint(x: 345, y: 550),
                      control2: CGPoint(x: 336, y: 410 - breath * 34))
        wave.addCurve(to: CGPoint(x: 645, y: 582 + breath * 34), control1: CGPoint(x: 548, y: 440 - breath * 34),
                      control2: CGPoint(x: 515, y: 667 + breath * 34))
        wave.addCurve(to: CGPoint(x: 824, y: 490), control1: CGPoint(x: 743, y: 518), control2: CGPoint(x: 743, y: 488))
        if reveal > 0.22 {
            context.stroke(wave.trimmedPath(from: 0, to: ease(0.22, 1)), with: .color(Color(bedside: 0xB4BDFF)),
                           style: StrokeStyle(lineWidth: 72, lineCap: .round))
        }
        let star = CGPoint(x: 724, y: 282)
        let glow = 0.5 + 0.5 * sin(t * 2.5)
        let radius = ease(0.58, 0.52) * (118 + 28 * glow)
        let gold = Color(bedside: 0xFFF3CA)
        context.fill(Path(ellipseIn: CGRect(x: 434, y: -8, width: 580, height: 580)),
                     with: .radialGradient(Gradient(colors: [gold.opacity(0.48 * radius / 146), .clear]),
                                           center: star, startRadius: 0, endRadius: 290))
        sparkle(in: &context, at: star, radius: radius, color: gold)
    }

    private func sparkle(in context: inout GraphicsContext, at point: CGPoint, radius: CGFloat, color: Color) {
        var star = Path()
        star.move(to: CGPoint(x: point.x, y: point.y - radius))
        for (x, y): (CGFloat, CGFloat) in [(1, 0), (0, 1), (-1, 0), (0, -1)] {
            star.addQuadCurve(to: CGPoint(x: point.x + x * radius, y: point.y + y * radius), control: point)
        }
        context.fill(star, with: .color(color))
    }
}
