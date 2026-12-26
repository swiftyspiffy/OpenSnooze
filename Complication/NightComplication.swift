import SwiftUI
import WidgetKit

private struct Entry: TimelineEntry {
    let date: Date
    var value: WatchGlance?
}

private struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : read())
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date.now
        completion(Timeline(entries: [read()], policy: .after(now.addingTimeInterval(3600))))
    }
    private func read() -> Entry {
        guard let url = WatchGlance.file, let data = try? Data(contentsOf: url),
              let value = try? JSONDecoder().decode(WatchGlance.self, from: data) else { return Entry(date: .now) }
        return Entry(date: .now, value: value)
    }
}

private struct Face: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family
    var body: some View {
        Group {
            if let value = entry.value {
                let stale = value.day < Day(local: entry.date).advanced(-1)
                let prefix = (stale ? "↺ " : "") + (value.partial ? "* " : "") + (value.estimated ? "≈ " : "")
                let duration = String(format: "%d:%02d", value.minutes / 60, value.minutes % 60)
                if family == .accessoryInline {
                    Text(prefix + value.day.short + " · " + duration)
                } else {
                    VStack(spacing: 1) {
                        Text(prefix + duration).monospacedDigit().font(.headline)
                        Text(value.day.short).font(.caption2)
                        if family == .accessoryRectangular {
                            if stale {
                                Text(value.day.value, style: .relative).font(.caption)
                            } else { Text("Therapy time").font(.caption) }
                        }
                    }.lineLimit(1).minimumScaleFactor(0.5)
                }
            } else {
                Image(systemName: "moon.stars")
            }
        }.privacySensitive().containerBackground(.clear, for: .widget)
    }
}

@main struct NightComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NightComplication", provider: Provider()) { Face(entry: $0) }
            .configurationDisplayName("OpenSnooze")
            .description("Therapy time")
            .supportedFamilies([.accessoryCircular, .accessoryInline, .accessoryRectangular])
    }
}
