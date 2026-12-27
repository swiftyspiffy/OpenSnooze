import SwiftUI

extension GeometryProxy {
    func reportLayout(largeText: Bool, singlePage: Bool, wideChart: Bool, compactColumns: Bool = false, expandFlatChart: Bool = false) -> ReportLayout {
        var fold: ReportLayout.Division?
        var cutouts: [CGRect] = []
        if #available(iOS 27.1, *) {
            // Use the actual fold, including when a system bar shifts it off center.
            // The inactive division keeps the same reading order when opened flat.
            let regions = reservedRegions(kind: .division, options: .includeInactive)
            if let region = regions.first(where: \.isActive) ?? regions.first {
                let vertical = region.frame.height > region.frame.width
                fold = .init(frame: region.frame,
                             before: vertical ? region.margins.leading : region.margins.top,
                             after: vertical ? region.margins.trailing : region.margins.bottom,
                             active: region.isActive)
            }
            cutouts = reservedRegions(kind: .occlusion).filter(\.isActive).map { region in
                let f = region.frame, m = region.margins
                return CGRect(x: f.minX - m.leading, y: f.minY - m.top,
                              width: f.width + m.leading + m.trailing, height: f.height + m.top + m.bottom)
            }
        }
        return ReportLayout(size: size, division: fold, occlusions: cutouts, largeText: largeText,
                            singlePage: singlePage, wideChart: wideChart, compactColumns: compactColumns,
                            expandFlatChart: expandFlatChart)
    }
}

/// Keep a single vertical reading order on the cover and independently scrollable
/// pages on the inside. Selection, navigation and presentation state live above this view.
struct ReportPages<Overview: View, Detail: View>: View {
    var centered = false
    var singlePage = false
    var wideChart = false
    var maximumWidth: CGFloat?
    var compactColumns = false
    @ViewBuilder var overview: (ReportLayout.Mode) -> Overview
    @ViewBuilder var detail: (ReportLayout.Mode) -> Detail
    @Environment(\.dynamicTypeSize) private var type

    @Environment(\.hingePartlyOpen) private var hinge
    @State private var reading = ReportReading()
    @AppStorage("split.night") private var nightFraction = 0.0
    @AppStorage("split.history") private var historyFraction = 0.0
    @AppStorage("report.dense") private var dense = false
    private var remembersPosition: Bool { hinge != nil || UIDevice.current.hasLargeDisplay }

    var body: some View {
        GeometryReader { proxy in
            let layout = proxy.reportLayout(largeText: type.isAccessibilitySize, singlePage: singlePage,
                                            wideChart: wideChart && UIDevice.current.hasLargeDisplay,
                                            compactColumns: compactColumns, expandFlatChart: wideChart)
            let width = proxy.size.width
            let split = layout.mode == .columns && hinge == nil && UIDevice.current.hasLargeDisplay && !type.isAccessibilitySize && width >= 660
            let fraction = wideChart ? historyFraction : nightFraction
            let firstWidth = split && fraction > 0 ? min(width - 320, max(320, width * fraction)) : layout.first.width
            let delta = firstWidth - layout.first.width
            ScrollViewReader { scroll in
                ZStack(alignment: .topLeading) {
                    page(CGRect(origin: layout.first.origin, size: CGSize(width: firstWidth, height: layout.first.height)), mode: layout.mode, expanded: layout.expandedChart) {
                        overview(layout.mode)
                        if layout.second == nil { detail(.continuous) }
                    }
                    if let second = layout.second {
                        let rect = CGRect(x: second.minX + delta, y: second.minY, width: second.width - delta, height: second.height)
                        page(rect, mode: layout.mode, secondary: true) { detail(layout.mode) }
                        if split {
                            ResizeHandle(value: firstWidth, range: 320...(width - 320), reset: layout.first.width) { next in
                                if wideChart { historyFraction = next / width } else { nightFraction = next / width }
                            }
                            .frame(height: proxy.size.height)
                            .background { Rectangle().fill(.separator).frame(width: 1) }
                            .offset(x: firstWidth - 8)
                        }
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                .onChange(of: layout.mode) { previous, next in
                    guard remembersPosition, let mark = reading.move(from: previous, to: next) else { return }
                    // Wait for the destination scroll view to install its lazy rows.
                    Task { @MainActor in
                        await Task.yield()
                        if case .night(let day) = mark {
                            scroll.scrollTo(day, anchor: .top)
                        } else {
                            scroll.scrollTo(mark, anchor: .top)
                        }
                    }
                }
            }
        }
    }

    private func page<Content: View>(_ rect: CGRect, mode: ReportLayout.Mode, expanded: Bool = false,
                                     secondary: Bool = false, @ViewBuilder content: () -> Content) -> some View {
        let inset: CGFloat = rect.width < 345 ? 10 : (mode == .columns ? 12 : 16)
        return ScrollView {
            VStack(alignment: .leading, spacing: dense && !type.isAccessibilitySize ? 9 : 16) { content() }
                .frame(maxWidth: expanded ? .infinity : (maximumWidth ?? (mode == .columns && !wideChart ? 570 : 740)), alignment: .leading)
                .padding(.horizontal, inset)
                .frame(maxWidth: .infinity)
        }
        .environment(\.expandedHistory, expanded)
        .environment(\.reportPage, !remembersPosition ? nil : ReportPage(reading: reading, mode: mode, secondary: secondary))
        .onScrollPhaseChange { _, phase in
            if phase == .interacting { reading.active[mode] = secondary }
        }
        .defaultScrollAnchor(centered ? .center : .top, for: .alignment)
        .fitVerticalScroll(top: mode == .rows ? 8 : 12, bottom: mode == .rows ? 12 : 24)
        .frame(width: rect.width, height: rect.height)
        .clipped()
        .offset(x: rect.minX, y: rect.minY)
    }
}

extension View {
    /// Apply directly to each ScrollView, List or Form so split pages fit independently.
    func fitVerticalScroll(top: CGFloat = 16, bottom: CGFloat = 20) -> some View {
        modifier(FittingScrollMargins(preferred: ScrollMargins(top: top, bottom: bottom)))
    }
}

private struct FittingScrollMargins: ViewModifier {
    let preferred: ScrollMargins
    @State private var fitted: ScrollMargins?

    func body(content: Content) -> some View {
        let current = fitted ?? preferred
        content
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
            .contentMargins(.top, current.top, for: .scrollContent)
            .contentMargins(.bottom, current.bottom, for: .scrollContent)
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                // The container already excludes the content margins.
                geometry.contentSize.height - geometry.containerSize.height
            } action: { _, overflow in
                let next = preferred.fitted(overflow: overflow, current: current)
                if next != current { fitted = next == preferred ? nil : next }
            }
    }
}

/// Use the actual window width so iPad multitasking keeps the compact reading order.
struct SettingsColumns<Leading: View, Trailing: View>: View {
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var trailing: () -> Trailing
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        GeometryReader { proxy in
            let split = UIDevice.current.hasLargeDisplay &&
                proxy.size.width >= (size.isAccessibilitySize ? 1040 : 790)
            HStack(spacing: 0) {
                List {
                    leading()
                    if !split { trailing() }
                }.fitVerticalScroll()
                if split {
                    List { trailing() }.fitVerticalScroll()
                }
            }
        }
    }
}

extension EnvironmentValues {
    @Entry var expandedHistory = false
    // nil on devices without a hinge. The status drives Bedside mode, never pane geometry.
    @Entry var hingePartlyOpen: Bool?
}

struct HingeInput: ViewModifier {
    @State private var partial: Bool?

    func body(content: Content) -> some View {
        if #available(iOS 27.1, *) {
            content.environment(\.hingePartlyOpen, partial)
                .onHingeChange { _, context in
                    partial = context.hinge.map { $0.status == .partiallyOpen }
                }
        } else {
            content
        }
    }
}

extension GeometryProxy {
    /// Only split when the system actually reports two usable regions.
    var foldLayout: ReportLayout {
        reportLayout(largeText: false, singlePage: true, wideChart: false)
    }
}

extension View {
    func inPane(_ rect: CGRect, alignment: Alignment = .center) -> some View {
        frame(width: rect.width, height: rect.height, alignment: alignment)
            .clipped().offset(x: rect.minX, y: rect.minY)
    }

    /// A system sheet can be confined to one side of a fold. Keep the same
    /// presentation for the whole session, including when opened on the cover.
    func reportSheet<Content: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil,
                                    @ViewBuilder content: @escaping () -> Content) -> some View {
        modifier(ReportPresentation(presented: isPresented, onDismiss: onDismiss, report: content))
    }
}

private struct ReportPresentation<Report: View>: ViewModifier {
    @Binding var presented: Bool
    let onDismiss: (() -> Void)?
    let report: () -> Report
    @Environment(\.hingePartlyOpen) private var hinge

    func body(content: Content) -> some View {
        content
            .diagnosticSheet(isPresented: binding(forCover: false), onDismiss: onDismiss, content: report)
            .fullScreenCover(isPresented: binding(forCover: true), onDismiss: onDismiss) {
                report().recordingNotice()
            }
    }

    private func binding(forCover cover: Bool) -> Binding<Bool> {
        Binding(get: { (hinge != nil) == cover && presented }, set: { value in
            if (hinge != nil) == cover { presented = value }
        })
    }
}

private struct ReportPage {
    let reading: ReportReading
    let mode: ReportLayout.Mode
    let secondary: Bool
}

private extension EnvironmentValues {
    @Entry var reportPage: ReportPage?
}

private struct ReportAnchor: ViewModifier {
    let mark: ReportMark
    @Environment(\.reportPage) private var page

    func body(content: Content) -> some View {
        if let page {
            content.id(mark)
                .onGeometryChange(for: ReportLayout.Mode?.self) { proxy in
                    let rect = proxy.frame(in: .scrollView)
                    return rect.minY <= 32 && rect.maxY > 16 ? page.mode : nil
                } action: { visible in
                    if let visible {
                        page.reading.marks[visible, default: [:]][page.secondary] = mark
                    }
                }
        } else {
            content
        }
    }
}

extension View {
    func reportAnchor(_ mark: ReportMark) -> some View { modifier(ReportAnchor(mark: mark)) }
}
