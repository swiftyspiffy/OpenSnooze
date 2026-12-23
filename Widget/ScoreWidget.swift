import WidgetKit
import SwiftUI

private struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ScoreEntry { ScoreEntry(date: .now, snapshot: nil, preview: true) }
    func getSnapshot(in context: Context, completion: @escaping (ScoreEntry) -> Void) {
        if context.isPreview { completion(placeholder(in: context)) }
        else { completion(ScoreEntry(date: .now, snapshot: ScoreStorage.shared?.load())) }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ScoreEntry>) -> Void) {
        let entry = ScoreEntry(date: .now, snapshot: ScoreStorage.shared?.load())
        // The app requests a reload when sharing changes. A later refresh also
        // retries a read if the protected file was unavailable while locked.
        completion(Timeline(entries: [entry], policy: .after(Date.now.addingTimeInterval(3600))))
    }
}

struct ScoreWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ScoreSnapshot.widgetKind, provider: Provider()) { entry in
            WidgetFace(entry: entry)
                .containerBackground(for: .widget) { WidgetBackdrop.score }
        }
        .configurationDisplayName("Nightly score")
        .description("See your latest shared score and therapy time. OpenSnooze calculates estimates on your device.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
