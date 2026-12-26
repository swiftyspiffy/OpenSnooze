import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Geometry in the report's local coordinate system, after system navigation and safe areas.
struct ReportLayout {
    enum Mode { case continuous, columns, rows }
    let first: CGRect
    let second: CGRect?
    let mode: Mode
    let expandedChart: Bool

    /// A calendar takes the place of the first report page only in book layout.
    var canPinCalendar: Bool {
        mode == .columns && first.width >= 304 && (second?.width ?? 0) >= 280
    }

    /// Keep transient controls on the side last used, or within the larger safe pane.
    func noticePane(at point: CGPoint?) -> CGRect {
        guard let second else { return first }
        if let point, first.contains(point) { return first }
        return second
    }

    static func useTent(compactHeight: Bool, partiallyOpen: Bool?) -> Bool {
        compactHeight && (partiallyOpen ?? true)
    }

    struct Division {
        let frame: CGRect
        let before: CGFloat
        let after: CGFloat
        let active: Bool
    }

    /// Leave space for two usable report columns beside a seven-day calendar.
    static func calendarWidth(in size: CGSize, largeText: Bool) -> CGFloat? {
        guard !largeText, size.width >= 1024, size.height >= 550 else { return nil }
        return min(390, max(7 * 44 + 24, size.width * 0.32))
    }

    init(size: CGSize, division: Division? = nil, occlusions: [CGRect] = [], largeText: Bool = false,
         singlePage: Bool = false, wideChart: Bool = false, compactColumns: Bool = false, expandFlatChart: Bool = false) {
        let bounds = CGRect(origin: .zero, size: size)
        let minColumn: CGFloat = largeText ? 430 : (compactColumns ? 276 : 310)

        func safe(_ rect: CGRect) -> CGRect {
            // When a camera extends past the system safe area, trim the closest edge
            // of just the pane it touches. Never move content into the other pane.
            occlusions.reduce(rect) { page, cutout in
                let overlap = page.intersection(cutout)
                guard !overlap.isNull, !overlap.isEmpty else { return page }
                let edges: [CGRectEdge] = [.minYEdge, .maxYEdge, .minXEdge, .maxXEdge]
                let amounts = [overlap.maxY - page.minY, page.maxY - overlap.minY,
                               overlap.maxX - page.minX, page.maxX - overlap.minX]
                let i = amounts.indices.min { amounts[$0] < amounts[$1] }!
                return page.divided(atDistance: amounts[i], from: edges[i]).remainder
            }
        }

        // Full-width history is opt-in. Other reports retain their two pages when laid flat.
        if expandFlatChart, let division, !division.active,
           bounds.contains(CGPoint(x: division.frame.midX, y: division.frame.midY)) {
            expandedChart = true
            (first, second, mode) = (safe(bounds), nil, .continuous)
            return
        }
        expandedChart = false
        if let divider = division {
            let frame = divider.frame
            let vertical = frame.height > frame.width
            let length = vertical ? size.width : size.height
            let start = vertical ? frame.minX : frame.minY
            let end = vertical ? frame.maxX : frame.maxY
            // A zero-width crease is still a real boundary. An offscreen crease is not.
            if end >= 0, start <= length,
               vertical ? frame.maxY > 0 && frame.minY < size.height : frame.maxX > 0 && frame.minX < size.width {
                let pad1 = divider.active ? max(0, divider.before) : 0
                let pad2 = divider.active ? max(0, divider.after) : 0
                let a = safe(bounds.divided(atDistance: max(0, start - pad1), from: vertical ? .minXEdge : .minYEdge).slice)
                let b = safe(bounds.divided(atDistance: max(0, length - end - pad2), from: vertical ? .maxXEdge : .maxYEdge).slice)
                let narrowest = min(a.width, b.width)
                let shortest = min(a.height, b.height)
                if narrowest >= (divider.active ? 254 : minColumn), shortest >= 144 {
                    (first, second, mode) = (a, b, vertical ? .columns : .rows)
                    return
                }
                if divider.active {
                    // A sidebar or a narrow window can leave only a sliver past the fold.
                    (first, second, mode) = (a.width * a.height >= b.width * b.height ? a : b, nil, .continuous)
                    return
                }
            }
        }
        if !singlePage, size.width >= (compactColumns ? minColumn * 2 : max(700, minColumn * 2)), size.height >= 290 {
            let width = wideChart ? max(bounds.midX, min(size.width * 0.62, size.width - max(370, minColumn))) : bounds.midX
            let pair = bounds.divided(atDistance: width, from: .minXEdge)
            (first, second, mode) = (safe(pair.slice), safe(pair.remainder), .columns)
        } else {
            (first, second, mode) = (safe(bounds), nil, .continuous)
        }
    }
}

/// Setup can use a full-width illustration above two groups on a tall tablet.
/// A fold always takes precedence over the preferred arrangement.
struct WelcomeLayout {
    let size: CGSize
    let largeText: Bool

    var stacked: Bool { size.height >= size.width && size.width >= 660 && size.height >= 790 }

    func pairedGroups(_ mode: ReportLayout.Mode) -> Bool {
        !largeText && ((stacked && mode == .continuous) || (mode == .rows && size.width >= 580))
    }

    func splitActions(_ mode: ReportLayout.Mode) -> Bool {
        (mode == .columns && size.height < 860) || mode == .rows
    }

    func compactSources(_ mode: ReportLayout.Mode) -> Bool {
        switch mode {
        case .continuous: size.height < 744 && !largeText
        case .columns: size.height < 500
        case .rows: !pairedGroups(mode)
        }
    }

    func rowHeight(_ mode: ReportLayout.Mode) -> CGFloat {
        if compactSources(mode) { return 44 }
        if mode == .rows { return min(90, size.height * 0.10) }
        if pairedGroups(mode) { return min(106, max(78, size.height * 0.079)) }
        if mode == .columns && size.width >= 960 && size.height >= 760 {
            return min(92, max(68, (size.height - 414) / 6))
        }
        return 48
    }

    func artHeight(_ mode: ReportLayout.Mode) -> CGFloat {
        // The upper panel loses space to both status controls and the hinge.
        if mode == .rows { return min(190, max(78, size.height * 0.5 - 296)) }
        if pairedGroups(mode) { return min(488, size.height * 0.345, max(150, size.height - 760)) }
        if mode == .columns && compactSources(mode) { return min(140, max(76, size.height - 244)) }
        if mode == .columns { return min(size.width * 0.27, size.height * 0.38) }
        if compactSources(mode) { return min(108, max(76, size.height - 578)) }
        return min(190, max(80, size.height - 681))
    }
}

/// Only reclaim whitespace when doing so will fit the whole page. The geometry
/// includes the margins already in use, so add that space back before measuring.
struct ScrollMargins: Equatable, Sendable {
    var top: CGFloat = 16
    var bottom: CGFloat = 20

    func fitted(overflow: CGFloat, current: ScrollMargins) -> ScrollMargins {
        let room = (current.top + current.bottom - overflow).rounded(.down)
        let minimum: CGFloat = min(8, top / 2, bottom / 2)
        guard room >= 2 * minimum, room < top + bottom else { return self }

        // Reclaim extra space below the last row before moving the first row.
        let upper = min(top, (room / 2).rounded(.down))
        return ScrollMargins(top: upper, bottom: room - upper)
    }
}

// A card can move to a different ScrollView during a fold. Keep the outgoing
// layout's anchor until the incoming page has its own geometry.
enum ReportMark: Hashable {
    case date, card(NightCard, secondary: Bool), review, range, trend, records, night(Day)

    var isDetail: Bool {
        switch self {
        case .records, .night: true
        case .card(_, let secondary): secondary
        default: false
        }
    }
}

@MainActor final class ReportReading {
    var active: [ReportLayout.Mode: Bool] = [:]
    var marks: [ReportLayout.Mode: [Bool: ReportMark]] = [:]

    func move(from old: ReportLayout.Mode, to new: ReportLayout.Mode) -> ReportMark? {
        guard let mark = marks[old]?[active[old] ?? false] else { return nil }
        // The user may fold again before scrolling the newly opened pane.
        let secondary = new != .continuous && mark.isDetail
        active[new] = secondary
        marks[new, default: [:]][secondary] = mark
        return mark
    }
}
