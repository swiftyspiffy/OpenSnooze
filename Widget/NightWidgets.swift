#if !targetEnvironment(macCatalyst)
import ActivityKit
#endif
import SwiftUI
import WidgetKit

@main struct OpenSnoozeWidgets: WidgetBundle {
    var body: some Widget {
        ScoreWidget()
        DurationWidget()
        EventsWidget()
        LeakWidget()
        WeekWidget()
        MaskWidget()
        CalendarWidget()
        OverviewWidget()
        #if !targetEnvironment(macCatalyst)
        SessionWidget()
        #endif
    }
}

private struct Entry: TimelineEntry {
    let date = Date.now
    let report: PersonalSnapshot?
}

private struct Nights: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        let end = Day(local: .now)
        let times = [400, 370, 497, 290, 341, 429, 454]
        return Entry(report: PersonalSnapshot(Archive(source: "", created: .now, zone: "GMT", nights:
            times.enumerated().map { index, minutes in
                Night(day: end.advanced(index - 6), minutes: minutes, score: 94,
                      ahi: [2.8, 2, 3, 1, 2, 0.9, 1.4][index], leak: [9, 12, 8, 4, 7, 8, 6][index], pairs: 2)
            })))
    }

    private func entry() -> Entry {
        Entry(report: ScoreStorage.shared.flatMap { PersonalSnapshot.read($0.detailsFile) })
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [entry()], policy: .after(.now.addingTimeInterval(3600))))
    }
}

private struct NightWidget {
    let metric: WidgetMetric
    @MainActor var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OpenSnooze." + metric.rawValue, provider: Nights()) { entry in
            SummaryFace(metric: metric, report: entry.report)
                .containerBackground(for: .widget) { WidgetBackdrop.summary(metric.color) }
        }
        .configurationDisplayName(metric.localizedTitle)
        .description(metric.description)
        .supportedFamilies(metric == .overview
                           ? [.systemMedium, .systemLarge, .accessoryRectangular]
                           : [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline, .accessoryCircular])
    }
}

#if !targetEnvironment(macCatalyst)
private struct SessionWidget: Widget {
    private func timer(_ state: SessionAttributes.ContentState) -> Text {
        Text(timerInterval: state.start...Date.distantFuture, pauseTime: state.pausedAt, countsDown: false)
    }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SessionAttributes.self) { context in
            let paused = context.state.pausedAt != nil
            let title = paused ? String(localized: "Therapy paused") : String(localized: "AirSense session")
            HStack {
                Label(context.isStale ? String(localized: "Check session") : title,
                      systemImage: paused ? "pause.circle.fill" : "moon.stars.fill")
                    .font(.headline).foregroundStyle(.mint)
                Spacer()
                if !context.isStale { timer(context.state).monospacedDigit().multilineTextAlignment(.trailing).frame(width: 94) }
            }.padding().activityBackgroundTint(Color(red: 0.05, green: 0.09, blue: 0.18)).foregroundStyle(.white)
        } dynamicIsland: { context in
            let paused = context.state.pausedAt != nil
            let icon = context.isStale ? "questionmark.circle" : paused ? "pause.circle.fill" : "moon.stars.fill"
            let title = paused ? String(localized: "Therapy paused") : String(localized: "Therapy time")
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Label("AirSense", systemImage: icon).foregroundStyle(.mint) }
                DynamicIslandExpandedRegion(.trailing) {
                    if !context.isStale { timer(context.state).monospacedDigit() }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.isStale ? String(localized: "Open OpenSnooze to check") : title)
                }
            } compactLeading: { Image(systemName: icon).foregroundStyle(.mint) }
              compactTrailing: {
                  if !context.isStale { timer(context.state).monospacedDigit().frame(width: 60) }
              }
              minimal: { Image(systemName: paused || context.isStale ? icon : "moon.fill").foregroundStyle(.mint) }
        }
    }
}

#endif

private struct DurationWidget: Widget {
    var body: some WidgetConfiguration { NightWidget(metric: .duration).body }
}

private struct EventsWidget: Widget {
    var body: some WidgetConfiguration { NightWidget(metric: .events).body }
}

private struct LeakWidget: Widget {
    var body: some WidgetConfiguration { NightWidget(metric: .leak).body }
}

private struct WeekWidget: Widget {
    var body: some WidgetConfiguration { NightWidget(metric: .week).body }
}

private struct OverviewWidget: Widget {
    var body: some WidgetConfiguration { NightWidget(metric: .overview).body }
}

private struct MaskWidget: Widget {
    var body: some WidgetConfiguration { NightWidget(metric: .mask).body }
}

private struct CalendarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OpenSnooze.Fortnight", provider: Nights()) { entry in
            FortnightFace(report: entry.report)
                .containerBackground(for: .widget) { WidgetBackdrop.fortnight }
        }
        .configurationDisplayName("Two weeks")
        .description("A calendar of therapy time. Brighter dates have more usage. A dash marks missing data.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
