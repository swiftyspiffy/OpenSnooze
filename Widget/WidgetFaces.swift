import SwiftUI
import WidgetKit

enum WidgetBackdrop: View {
    case score, summary(Color), fortnight

    var body: some View {
        switch self {
        case .score:
            LinearGradient(colors: [Color(red: 0.10, green: 0.24, blue: 0.33),
                                    Color(red: 0.06, green: 0.10, blue: 0.20)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        case .summary(let tint):
            ZStack {
                Color(red: 0.05, green: 0.09, blue: 0.18)
                RadialGradient(colors: [tint.opacity(0.27), .clear], center: .topTrailing,
                               startRadius: 2, endRadius: 200)
            }
        case .fortnight:
            LinearGradient(colors: [Color(red: 0.1, green: 0.19, blue: 0.32),
                                    Color(red: 0.04, green: 0.10, blue: 0.18)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

enum WidgetMetric: String, CaseIterable {
    case mask = "Mask on/off", duration = "Therapy time", events = "AHI", leak = "Leak", week = "My week", overview = "Night at a glance"

    var description: String {
        switch self {
        case .mask: String(localized: "Mask on and off counts reported by your machine.")
        case .duration: String(localized: "Therapy time on your latest night and recent usage.")
        case .events: String(localized: "Breathing events per hour over seven nights.")
        case .leak: String(localized: "Nightly leak in L/min. Total leak is shown separately.")
        case .week: String(localized: "Compare therapy time across the last seven dates in your report.")
        case .overview: String(localized: "Your latest available results in one place.")
        }
    }

    var icon: String {
        switch self {
        case .mask: "facemask.fill"
        case .duration: "moon.stars.fill"
        case .events: "lungs.fill"
        case .leak: "wind"
        case .week: "chart.bar.fill"
        case .overview: "sunrise.fill"
        }
    }

    var color: Color {
        switch self {
        case .mask: Color(red: 1, green: 0.75, blue: 0.85)
        case .duration: .mint
        case .events: Color(red: 0.78, green: 0.73, blue: 1)
        case .leak: .cyan
        case .week: Color(red: 1, green: 0.82, blue: 0.55)
        case .overview: .mint
        }
    }

    func number(_ row: PersonalSnapshot.Row, latest: PersonalSnapshot.Row) -> Double? {
        switch self {
        case .mask: row.mask.map(Double.init)
        case .events: row.ahi
        case .leak: row.total == latest.total ? row.leak : nil
        default: Double(row.minutes)
        }
    }
}


struct SummaryFace: View {
    let metric: WidgetMetric
    let report: PersonalSnapshot?
    var previewFamily: WidgetFamily? = nil
    @Environment(\.widgetFamily) private var actualFamily
    private var family: WidgetFamily { previewFamily ?? actualFamily }
    @Environment(\.widgetRenderingMode) private var rendering
    @Environment(\.showsWidgetContainerBackground) private var background
    private var vivid: Bool {
        if let previewFamily { return [.systemSmall, .systemMedium, .systemLarge].contains(previewFamily) }
        return rendering == .fullColor && background
    }
    private var tint: Color { vivid ? metric.color : .primary }
    private var accessory: Bool { [.accessoryInline, .accessoryCircular, .accessoryRectangular].contains(family) }

    var body: some View {
        Group {
            if let report {
                let row = report.latest
                let title = title(for: row)
                let unit = metric == .leak && row.leak != nil ? String(localized: " L/min") : metric == .events && row.ahi != nil ? String(localized: " /h") : ""
                let date = row.day.short + (row.partial ? String(localized: " · Partial") : "")
                let value = display(report)
                switch family {
                case .accessoryInline:
                    Label("\(title) \(value)\(unit) · \(date)", systemImage: metric.icon)
                case .accessoryCircular:
                    ZStack {
                        AccessoryWidgetBackground()
                        VStack(spacing: 1) {
                            Image(systemName: metric.icon)
                            Text(value).font(.caption.bold())
                            Text(row.partial ? String(localized: "Partial") : row.day.short).font(.caption2)
                        }.padding(4)
                    }.accessibilityLabel("\(title) \(value)\(unit) · \(date)")
                case .accessoryRectangular:
                    VStack(alignment: .leading, spacing: 2) {
                        Label(title, systemImage: metric.icon).font(.caption.bold()).widgetAccentable()
                        Text(value + unit + (metric == .overview ? String(localized: " · AHI ") + row.ahiText : "")).font(.headline)
                        Text(date).font(.caption2)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                default:
                    if metric == .overview { overview(report, date: date) }
                    else {
                        let wide = family == .systemMedium
                        let layout = wide ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                        layout {
                            VStack(alignment: .leading, spacing: 4) {
                                Label(title, systemImage: metric.icon).font(.subheadline.bold()).foregroundStyle(tint).widgetAccentable()
                                Text(value + unit).font(.system(size: 28, weight: .bold, design: .rounded))
                                Text(metric == .week ? String(localized: "Avg · to ") + date : date).font(.caption).opacity(0.84)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                            bars(report, labels: wide)
                        }
                    }
                }
            } else if accessory {
                Label("Enable widgets", systemImage: "moon")
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: metric.icon).foregroundStyle(tint)
                    Text(metric.localizedTitle).font(.headline)
                    Text("Unlock and enable Detailed widgets in Settings.").font(.caption).lineLimit(4)
                }
            }
        }.lineLimit(1).minimumScaleFactor(0.65).monospacedDigit()
            .foregroundStyle(vivid ? Color.white : .primary).privacySensitive()
    }

    private func title(for row: PersonalSnapshot.Row) -> String {
        switch metric {
        case .events where row.scope == .machineDay: String(localized: "Day AHI")
        case .events where row.scope == .weightedNoon: String(localized: "Combined AHI")
        case .leak: row.leakTitle + (row.scope == .machineDay ? String(localized: " · day") : row.scope == .weightedNoon ? String(localized: " · first part") : "")
        default: metric.localizedTitle
        }
    }

    private func display(_ report: PersonalSnapshot) -> String {
        switch metric {
        case .mask: report.latest.mask.map(String.init) ?? "—"
        case .week: report.weeklyAverage
        case .leak: report.latest.leakText
        case .events: report.latest.ahiText
        default: report.latest.duration
        }
    }

    private func overview(_ report: PersonalSnapshot, date: String) -> some View {
        let row = report.latest
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(date, systemImage: metric.icon).font(.subheadline.bold()).foregroundStyle(tint).widgetAccentable()
                Spacer()
                if let score = row.score { Text("\(row.scoreLabel) \(score)/100").font(.subheadline.bold()) }
            }
            Text(row.duration).font(.system(.largeTitle, design: .rounded, weight: .bold))
            HStack {
                stat(row.scope == .machineDay ? String(localized: "Day AHI") : row.scope == .weightedNoon ? String(localized: "Combined AHI") : "AHI", row.ahiText)
                stat(row.scope == .machineDay ? String(localized: "Day leak · L/min") : row.scope == .weightedNoon ? String(localized: "First leak · L/min") : row.leakTitle + String(localized: " L/min"), row.leakText)
                stat(String(localized: "Mask on/off"), row.mask.map(String.init) ?? "—")
            }
            if family == .systemLarge {
                Divider()
                Text(String(localized: "7 days · ") + report.weeklyAverage + String(localized: " average")).font(.subheadline.bold())
                bars(report, labels: true)
            }
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).opacity(0.85)
            Text(value).font(.headline)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func bars(_ report: PersonalSnapshot, labels: Bool) -> some View {
        let days = report.week
        let values = days.map { row in row.flatMap { metric.number($0, latest: report.latest) } }
        let peak = max(values.compactMap { $0 }.max() ?? 1, 1)
        return GeometryReader { proxy in
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(0..<7, id: \.self) { index in
                    let day = report.latest.day.advanced(index - 6)
                    VStack(spacing: 5) {
                        let height = max(4, proxy.size.height - (labels || report.weekIncludesEstimates ? 20 : 0))
                        ZStack(alignment: .bottom) {
                            Capsule().fill(tint.opacity(0.10)).frame(height: height)
                            if let number = values[index] {
                                Capsule().fill(tint.opacity(index == 6 ? 1 : 0.65))
                                    .frame(height: max(3, height * number / peak)).widgetAccentable()
                            }
                        }
                        if let row = days[index], row.estimated, values[index] != nil {
                            Text("Est.").font(.caption2.bold()).minimumScaleFactor(0.55)
                        } else if labels { Text(String(day.iso.suffix(2))).font(.caption2) }
                    }.frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel([day.short, values[index].map { $0.formatted() } ?? String(localized: "No value"),
                                             values[index] == nil ? nil : days[index]?.readingNote].compactMap { $0 }.joined(separator: ", "))
                }
            }
        }
    }
}


struct FortnightFace: View {
    let report: PersonalSnapshot?
    var previewFamily: WidgetFamily? = nil
    @Environment(\.widgetFamily) private var actualFamily
    private var family: WidgetFamily { previewFamily ?? actualFamily }
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.showsWidgetContainerBackground) private var background
    private var vivid: Bool {
        if let previewFamily { return [.systemSmall, .systemMedium, .systemLarge].contains(previewFamily) }
        return background && mode == .fullColor
    }
    private var large: Bool { family == .systemLarge }

    var body: some View {
        if let report {
            let end = report.latest.day
            let peak = max(1, report.rows.map(\.minutes).max() ?? 1)
            VStack(alignment: .leading, spacing: large ? 14 : 6) {
                HStack {
                    Label("Therapy time", systemImage: "calendar").font(.subheadline.bold())
                    Spacer()
                    Text(end.advanced(-13).short + " – " + end.short).font(.caption)
                }
                ForEach(0..<2, id: \.self) { week in
                    HStack(spacing: 5) {
                        ForEach(0..<7, id: \.self) { index in
                            let day = end.advanced(week * 7 + index - 13)
                            let row = report.rows.first { $0.day == day }
                            let intensity: Double = row.map { 0.13 + 0.35 * Double($0.minutes) / Double(peak) } ?? 0.04
                            let label = (row?.estimated == true ? "≈" : "") + String(day.iso.suffix(2))
                            VStack(spacing: 2) {
                                Text(label).font(.subheadline.bold())
                                if large {
                                    Text(row.map { String(localized: "\($0.minutes / 60)h") } ?? "—").font(.caption)
                                    Text(row.map { String(localized: "\($0.minutes % 60)m") } ?? "").font(.caption2)
                                } else if row == nil { Text("–").font(.caption2) }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background((vivid ? Color.mint : Color.primary).opacity(intensity), in: .rect(cornerRadius: 8))
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(day.short + ", " + (row?.duration ?? String(localized: "No reading")))
                        }
                    }
                }
                Text((report.rows.contains { $0.estimated } ? String(localized: "≈ PDF estimate · – missing") : String(localized: "Brighter means more time · – missing")) + (report.rows.contains { $0.partial } ? String(localized: " · Includes partial") : ""))
                    .font(.caption2)
            }.lineLimit(1).minimumScaleFactor(0.65).privacySensitive()
                .foregroundStyle(vivid ? Color.white : .primary)
        } else {
            Label("Enable Detailed widgets in Settings", systemImage: "calendar")
        }
    }
}

struct ScoreEntry: TimelineEntry {
    let date: Date
    let snapshot: ScoreSnapshot?
    var preview = false
}


struct WidgetFace: View {
    let entry: ScoreEntry
    var previewFamily: WidgetFamily? = nil
    @Environment(\.widgetFamily) private var actualFamily
    private var size: WidgetFamily { previewFamily ?? actualFamily }
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    @Environment(\.widgetRenderingMode) private var mode
    private var bright: Bool {
        if let previewFamily { return [.systemSmall, .systemMedium, .systemLarge].contains(previewFamily) }
        return showsBackground && mode == .fullColor
    }

    var body: some View {
        Group {
            if let snapshot = entry.snapshot {
                summary(score: snapshot.score, minutes: snapshot.minutes, label: snapshot.day.label,
                        title: snapshot.source?.label ?? String(localized: "Score"), partial: snapshot.partial == true, estimate: snapshot.scope == .pdfChart)
                    .privacySensitive()
            } else if entry.preview {
                summary(score: 94, minutes: 452, label: String(localized: "Example night"))
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "moon.stars.fill").font(.title2).widgetAccentable()
                    Text("Nightly score").font(.headline)
                    Text("Unlock and check widget sharing in Settings.").font(.caption)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }.foregroundStyle(bright ? Color.white : Color.primary).minimumScaleFactor(0.75)
    }

    private func summary(score: Int?, minutes: Int, label: String, title: String = String(localized: "Sample score"), partial: Bool = false, estimate: Bool = false) -> some View {
        let wide = size == .systemMedium
        let accent = bright ? Color(red: 0.51, green: 0.94, blue: 0.82) : Color.primary
        let time = (estimate ? String(localized: "Est. ") : "") + Measure.usage.format(Double(minutes))
        let layout = wide ? AnyLayout(HStackLayout(spacing: 18)) : AnyLayout(VStackLayout(spacing: 6))
        return layout {
            ZStack {
                Circle().stroke(accent.opacity(0.18), lineWidth: 7)
                Circle().trim(from: 0, to: CGFloat(score ?? 0) / 100)
                    .stroke(accent, style: .init(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90)).widgetAccentable()
                VStack(spacing: 0) {
                    Text(score.map(String.init) ?? "—")
                        .font(.system(size: wide ? 38 : 28, weight: .semibold, design: .rounded))
                    Text("of 100").font(.caption2)
                }
            }.frame(width: wide ? 98 : 68, height: wide ? 98 : 68).padding(4)
            VStack(alignment: wide ? .leading : .center, spacing: wide ? 6 : 2) {
                if wide { Label(title, systemImage: "moon.stars.fill").font(.headline).foregroundStyle(accent).lineLimit(2) }
                else { Text(title).font(.caption.bold()).foregroundStyle(accent).lineLimit(1).minimumScaleFactor(0.75) }
                Text(partial ? String(localized: "Partial · ") + label : label).font(.caption).lineLimit(1)
                Text(time).font(wide ? .title2.bold() : .subheadline.bold()).lineLimit(1)
                if wide { Text(estimate ? String(localized: "Estimate from PDF") : String(localized: "Therapy time")).font(.caption) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label + (partial ? String(localized: ", partial, ") : ", ") + (score.map { String(localized: "\(title) \($0) of 100") } ?? String(localized: "Score unavailable")) + String(localized: ", therapy time ") + time)
    }
}
