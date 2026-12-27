import SwiftUI

/// The editor and the overnight display use the same layout, including across a fold.
struct BedsideFace: View {
    let screen: BedsideScreen
    let snapshot: BedsideSnapshot
    var animate = true
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var type
    @ScaledMetric(relativeTo: .body) private var labelSize = 18.0

    private var items: [BedsideScreen.Item] {
        if snapshot.warning && !screen.contains(.status) { return screen.items + [.init(.status)] }
        return screen.items
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let wide = size.width > size.height && !type.isAccessibilitySize && items.count > 1
            let layout = proxy.reportLayout(largeText: type.isAccessibilitySize, singlePage: !wide, wideChart: false)
            if let second = layout.second, items.count > 1 {
                panes(layout.first, second)
            } else if wide && layout.first.width >= 550 {
                let pair = layout.first.divided(atDistance: layout.first.width / 2, from: .minXEdge)
                panes(pair.slice, pair.remainder)
            } else {
                pane(items[...], in: layout.first)
            }
        }
    }

    @ViewBuilder private func panes(_ first: CGRect, _ second: CGRect) -> some View {
        let split = screen.split
        pane(items[..<split], in: first)
        pane(items[split...], in: second)
    }

    private func pane(_ part: ArraySlice<BedsideScreen.Item>, in rect: CGRect) -> some View {
        let width = max(1, min(rect.width - 32, 710))
        let scale = min(1.65, max(0.8, width / 350), max(1, rect.height / 460))
        let alignment: Alignment = switch screen.position {
        case .top: .top
        case .middle: .center
        case .bottom: .bottom
        }
        return ViewThatFits(in: .vertical) {
            elements(part, width: width, scale: scale, gap: 18 * scale)
            elements(part, width: width, scale: scale * 0.79, gap: 8)
            if !type.isAccessibilitySize {
                elements(part, width: width, scale: scale * 0.64, gap: 6)
            }
            ScrollView {
                elements(part, width: width, scale: scale * 0.79, gap: 8)
            }.scrollBounceBehavior(.basedOnSize)
        }
        .frame(width: width)
        .frame(width: rect.width, height: rect.height, alignment: alignment)
        .clipped().offset(x: rect.minX, y: rect.minY)
    }

    private func elements(_ part: ArraySlice<BedsideScreen.Item>, width: CGFloat, scale: CGFloat, gap: CGFloat) -> some View {
        VStack(spacing: gap) {
            ForEach(part) { item in
                let align: Alignment = item.side == .center ? .center : item.side == .leading ? .leading : .trailing
                let ink = Color(bedside: item.color ?? screen.tint)
                element(item, width: width, factor: scale * item.size.scale, ink: ink)
                    .foregroundStyle(ink)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, alignment: align)
            }
        }
        .padding(.vertical, 6)
        .frame(width: width)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private func element(_ item: BedsideScreen.Item, width: CGFloat, factor: CGFloat, ink: Color) -> some View {
        let text = max(labelSize * 0.88, labelSize * factor)
        switch item.kind {
        case .moon:
            BedsideMoon(tint: ink, size: min(width, 144 * factor), animate: animate && screen.motion)
        case .date:
            Text(snapshot.now, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                .font(.system(size: text, weight: .medium, design: .rounded))
        case .clock:
            if screen.dial == .analog {
                BedsideDial(date: snapshot.now, tint: ink, diameter: min(width, 196 * factor))
            } else {
                Text(clockText(size: 92 * factor))
                    .font(.system(size: 92 * factor, weight: screen.dial == .light ? .light : .semibold,
                                  design: screen.dial == .mono ? .monospaced : .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.38)
            }
        case .elapsed:
            VStack(spacing: 2) {
                if let duration = snapshot.therapyTime(seconds: screen.seconds) {
                    Text(duration)
                        .font(.system(size: 46 * factor, weight: .medium, design: .rounded))
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                    Text(snapshot.clock?.pausedAt != nil && !screen.contains(.status) ? String(localized: "Therapy paused") : String(localized: "Therapy time"))
                        .font(.system(size: text, weight: .medium))
                } else {
                    Text("Waiting for therapy").font(.system(size: text, weight: .semibold))
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityHint("Therapy time excludes breaks.")
        case .start:
            if let since = snapshot.clock?.since, snapshot.elapsed != nil {
                Label("Detected at \(since.formatted(date: .omitted, time: .shortened))", systemImage: "bed.double.fill")
                    .font(.system(size: text, weight: .medium))
            }
        case .status:
            let icon = snapshot.clock?.pausedAt == nil ? "checkmark.circle.fill" : "pause.circle.fill"
            VStack(spacing: 8) {
                Label(snapshot.status, systemImage: snapshot.warning ? "antenna.radiowaves.left.and.right.slash" : icon)
                    .font(.system(size: text, weight: .semibold, design: .rounded))
                    .padding(.vertical, 9).padding(.horizontal, 15)
                    .background(.black.opacity(0.42), in: RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(ink.opacity(0.28)))
                if let help = snapshot.help {
                    Text(help).font(.callout).frame(maxWidth: 400)
                }
            }
        case .readings:
            if let sample = snapshot.freshReadings {
                readings(sample, width: width, factor: factor)
            } else {
                Label(snapshot.readingHint ?? String(localized: "Waiting for fresh readings"), systemImage: "waveform.path.ecg")
                    .font(.callout).padding(12)
                    .background(.black.opacity(0.36), in: RoundedRectangle(cornerRadius: 18))
            }
        }
    }

    private func clockText(size: CGFloat) -> AttributedString {
        var time = snapshot.now.formatted(.dateTime.hour().minute().locale(locale).attributedStyle)
        for run in time.runs where run.dateField == .amPM {
            time[run.range].font = .system(size: size * 0.35, weight: .medium, design: .rounded)
        }
        return time
    }

    private func readings(_ sample: LiveReadings, width: CGFloat, factor: CGFloat) -> some View {
        let count = screen.metrics.count
        let columns = type.isAccessibilitySize ? 1 : min(count, width >= 326 && count != 4 ? 3 : 2)
        let cell = min((width - CGFloat(columns - 1) * 8) / CGFloat(columns), max(124, 174 * factor))
        return VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: count, by: columns)), id: \.self) { start in
                HStack(spacing: 8) {
                    ForEach(screen.metrics[start..<min(count, start + columns)]) { metric in
                        let value = metric.value(in: sample)
                        VStack(spacing: 4) {
                            Text(metric.localizedTitle).font(.system(size: max(14, labelSize * 0.78 * factor), weight: .medium))
                            Text(value?.formatted(.number.precision(.fractionLength(0...1))) ?? "—")
                                .font(.system(size: max(24, 32 * factor), weight: .semibold, design: .rounded))
                                .lineLimit(1).minimumScaleFactor(0.5).monospacedDigit()
                            Text(metric.unit.localizedLabel).font(.system(size: max(14, labelSize * 0.78 * factor)))
                        }
                        .padding(.vertical, 10).padding(.horizontal, 4)
                        .frame(width: cell).frame(maxHeight: .infinity)
                        .background(.black.opacity(0.42), in: RoundedRectangle(cornerRadius: 18))
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}

/// An OLED-friendly glance view for the outer display when the phone stands on its edges.
struct TentFace: View {
    let screen: BedsideScreen
    let snapshot: BedsideSnapshot
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let item = screen.items.first { $0.kind == .readings }
            let rowHeight = item == nil ? 0 : min(96, size.height * 0.37)
            let clockHeight = max(0, size.height - rowHeight)
            VStack(spacing: 0) {
                clocks(width: size.width, height: clockHeight)
                    .frame(height: clockHeight)
                if let item {
                    if let sample = snapshot.freshReadings {
                        HStack(spacing: 6) {
                            ForEach(screen.metrics) { metric in
                                let number = metric.value(in: sample)
                                VStack(spacing: 1) {
                                    Text(metric.localizedTitle)
                                        .font(.system(size: min(17, rowHeight * 0.21), weight: .medium))
                                    Text(number?.formatted(.number.precision(.fractionLength(0...1))) ?? "—")
                                        .font(.system(size: rowHeight * 0.39, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                    Text(metric.unit.localizedLabel)
                                        .font(.system(size: min(15, rowHeight * 0.2)))
                                }
                                .lineLimit(1).minimumScaleFactor(0.55)
                                .frame(maxWidth: .infinity)
                                .accessibilityElement(children: .combine)
                            }
                        }
                        .foregroundStyle(Color(bedside: item.color ?? screen.tint))
                        .frame(height: rowHeight)
                    } else if !snapshot.warning {
                        Text(snapshot.readingHint ?? String(localized: "Waiting for fresh readings"))
                            .font(.callout).minimumScaleFactor(0.65).multilineTextAlignment(.center)
                            .frame(height: rowHeight)
                    }
                }
            }
            .padding(.horizontal, 16)
            .foregroundStyle(tint)
            .frame(width: size.width, height: size.height)
        }
    }

    private func clocks(width: CGFloat, height: CGFloat) -> some View {
        let scale = min(width / 6, height * 0.62)
        return HStack(spacing: 16) {
            VStack(spacing: 3) {
                Text(snapshot.now, format: .dateTime.hour().minute())
                    .font(.system(size: max(32, scale), weight: .medium, design: .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.35)
                Text(snapshot.now, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                    .font(.headline).lineLimit(1).minimumScaleFactor(0.6)
                    .foregroundStyle(color(for: .date))
            }.foregroundStyle(color(for: .clock)).frame(maxWidth: .infinity)
            Rectangle().fill(tint.opacity(0.28)).frame(width: 1, height: height * 0.6)
            VStack(spacing: 6) {
                if let duration = snapshot.therapyTime(seconds: false) {
                    Text(duration).font(.system(size: max(30, scale * 0.65), weight: .medium, design: .rounded))
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.52)
                        .foregroundStyle(color(for: .elapsed))
                }
                Label(snapshot.status, systemImage: snapshot.warning ? "antenna.radiowaves.left.and.right.slash" : "moon.stars.fill")
                    .font(.headline).lineLimit(2).minimumScaleFactor(0.65)
                    .foregroundStyle(color(for: .status))
            }.frame(maxWidth: .infinity)
        }
    }

    private func color(for kind: BedsideScreen.Kind) -> Color {
        Color(bedside: screen.items.first { $0.kind == kind }?.color ?? screen.tint)
    }
}
