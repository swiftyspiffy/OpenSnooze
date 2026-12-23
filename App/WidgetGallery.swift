import SwiftUI
import WidgetKit

struct WidgetGallery: View {
    let archive: Archive
    @State private var dark = false
    @State private var style = Style.medium
    private enum Style: String, CaseIterable {
        case small = "Small", medium = "Medium", large = "Large"
        case rectangular = "Lock Screen · Rectangle", circular = "Lock Screen · Circle", inline = "Lock Screen · Inline"
        var family: WidgetFamily {
            switch self {
            case .small: .systemSmall
            case .medium: .systemMedium
            case .large: .systemLarge
            case .rectangular: .accessoryRectangular
            case .circular: .accessoryCircular
            case .inline: .accessoryInline
            }
        }
        var lock: Bool { self == .rectangular || self == .inline || self == .circular }
        var width: CGFloat {
            switch self {
            case .small, .rectangular: 170
            case .circular: 76
            case .inline: 300
            default: 360
            }
        }
        var height: CGFloat {
            switch self {
            case .large: 365
            case .inline: 40
            case .rectangular, .circular: 76
            default: 170
            }
        }
    }

    var body: some View {
        let report = PersonalSnapshot(archive)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                Text("Preview your selected history here. Previewing does not change your sharing settings.").font(.subheadline)
                Picker("Size", selection: $style) {
                    ForEach(Style.allCases, id: \.self) { Text($0.localizedTitle) }
                }.pickerStyle(.menu).padding(.leading, -12)
                Picker("Wallpaper", selection: $dark) {
                    Text("Light").tag(false)
                    Text("Dark").tag(true)
                }.pickerStyle(.segmented)
                if style == .medium || style == .small {
                    preview(String(localized: "Nightly score"), backdrop: .score) {
                        WidgetFace(entry: ScoreEntry(date: .now, snapshot: ScoreSnapshot(archive: archive)), previewFamily: style.family)
                    }
                }
                ForEach(WidgetMetric.allCases, id: \.rawValue) { metric in
                    if metric == .overview ? [.medium, .large, .rectangular].contains(style) : style != .large {
                        preview(metric.localizedTitle, backdrop: .summary(metric.color)) {
                            SummaryFace(metric: metric, report: report, previewFamily: style.family)
                        }
                    }
                }
                if style == .large || style == .medium {
                    preview(String(localized: "Two weeks"), backdrop: .fortnight) {
                        FortnightFace(report: report, previewFamily: style.family)
                    }
                }
                Text("For the score, enable Nightly score widget. For all other previews, enable Detailed widgets. Add OpenSnooze from the widget picker on your Home Screen or Lock Screen. Actual sizes and tint depend on your device.")
                    .font(.footnote).foregroundStyle(Color.detailText)
            }.padding().frame(maxWidth: 540)
        }.fitVerticalScroll().navigationTitle("Widget gallery")
    }

    private func preview<Face: View>(_ title: String, backdrop: WidgetBackdrop, @ViewBuilder face: @escaping () -> Face) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            GeometryReader { proxy in
                face().dynamicTypeSize(.large)
                    .environment(\.colorScheme, dark ? .dark : .light)
                    .padding(style.lock ? 0 : 15)
                    .frame(width: style.width, height: style.height)
                    .background {
                        if !style.lock {
                            backdrop.clipShape(.rect(cornerRadius: 24))
                        }
                    }
                    .scaleEffect(min(1, (proxy.size.width - 24) / style.width))
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
            .frame(height: style.height + 30)
            .background(LinearGradient(colors: dark ? [Color.indigo.opacity(0.85), Color.black] : [Color(white: 0.95), Color(red: 0.70, green: 0.88, blue: 0.97)], startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 24))
        }
    }
}
