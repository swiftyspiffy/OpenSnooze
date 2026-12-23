import SwiftUI

extension GeometryProxy {
    func reportLayout(largeText: Bool, singlePage: Bool, wideChart: Bool, compactColumns: Bool = false) -> ReportLayout {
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
                            singlePage: singlePage, wideChart: wideChart, compactColumns: compactColumns)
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

    var body: some View {
        GeometryReader { proxy in
            let layout = proxy.reportLayout(largeText: type.isAccessibilitySize, singlePage: singlePage,
                                            wideChart: wideChart && UIDevice.current.userInterfaceIdiom == .pad,
                                            compactColumns: compactColumns)
            page(layout.first, mode: layout.mode) {
                overview(layout.mode)
                if layout.second == nil { detail(.continuous) }
            }
            if let second = layout.second {
                page(second, mode: layout.mode) { detail(layout.mode) }
            }
        }
    }

    private func page<Content: View>(_ rect: CGRect, mode: ReportLayout.Mode,
                                     @ViewBuilder content: () -> Content) -> some View {
        let inset: CGFloat = rect.width < 345 ? 10 : (mode == .columns ? 12 : 16)
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) { content() }
                .frame(maxWidth: maximumWidth ?? (mode == .columns && !wideChart ? 570 : 740), alignment: .leading)
                .padding(.horizontal, inset)
                .frame(maxWidth: .infinity)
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
            let split = UIDevice.current.userInterfaceIdiom == .pad &&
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
