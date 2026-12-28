import Foundation

enum NightCard: String, Codable, CaseIterable, Identifiable {
    case score, usage, seal, events, mask, signals, timeline, details, sleep, milestones
    var id: Self { self }
    var isMetric: Bool { [.usage, .seal, .events, .mask].contains(self) }
}

struct DashboardLayout: Codable, Equatable {
    static let key = "dashboard.layout.v1"
    static var essentials: Self {
        let show: [NightCard] = [.usage, .events, .seal]
        let hide = NightCard.allCases.filter { !show.contains($0) }
        return Self(order: show + hide, hidden: Set(hide))
    }

    var order = NightCard.allCases
    var pinned = Set<NightCard>()
    var hidden = Set<NightCard>()

    static func load(_ data: Data) -> Self {
        guard var layout = try? JSONDecoder().decode(Self.self, from: data),
              Set(layout.order).count == layout.order.count else { return Self() }
        layout.order += NightCard.allCases.filter { !layout.order.contains($0) }
        layout.hidden.subtract(layout.pinned)
        return layout.canDisplay ? layout : Self()
    }

    var visible: [NightCard] {
        order.filter { pinned.contains($0) } + order.filter { !pinned.contains($0) && !hidden.contains($0) }
    }

    // Signals and Health can be unavailable for an entire report.
    private var canDisplay: Bool { visible.contains { $0 != .signals && $0 != .sleep && $0 != .details } }

    func canHide(_ card: NightCard) -> Bool {
        var copy = self
        copy.pinned.remove(card)
        copy.hidden.insert(card)
        return copy.canDisplay
    }

    mutating func hide(_ card: NightCard) {
        guard canHide(card) else { return }
        pinned.remove(card)
        hidden.insert(card)
    }

    mutating func pin(_ card: NightCard) {
        hidden.remove(card)
        pinned.insert(card)
    }

    // Keep the score and its metric tiles together, including a pinned tile before the score.
    static func splitIndex(_ groups: [[NightCard]]) -> Int {
        let summary = groups.prefix { $0 == [.score] || $0.first?.isMetric == true }.count
        let count = summary > 0 ? summary : (groups.count + 1) / 2
        return min(max(1, count), max(1, groups.count - 1))
    }

    // Adjacent metrics share a grid. Pinning keeps a tile in the first group.
    func groups(for night: Night, sample: Bool) -> [[NightCard]] {
        var result = [[NightCard]]()
        for card in visible {
            if night.prisma != nil {
                if card == .timeline && night.timeline == nil { continue }
                if card == .events && ReportColumn.obstructive.value(night) == nil { continue }
                if card == .seal && ReportColumn.highLeak.value(night) == nil { continue }
                if card == .mask && ReportColumn.p90.value(night) == nil { continue }
            }
            if card == .signals && (night.traces ?? []).isEmpty { continue }
            if card == .sleep && sample { continue }
            if card == .details && NightDetails(night).readings.isEmpty &&
                (night.traces ?? []).isEmpty && night.intervals.isEmpty { continue }
            if card.isMetric && result.last?.first?.isMetric == true {
                result[result.count - 1].append(card)
            } else {
                result.append([card])
            }
        }
        if result.isEmpty && night.prisma != nil { return [[.usage]] }
        return result
    }
}

enum Badge: String, CaseIterable, Identifiable {
    case first = "First night"
    case threeInARow = "3 nights in a row"
    case week = "7 nights in a row"
    case ten = "10 nights"
    case fortnight = "14 nights in a row"
    case hours = "100 hours"
    case month = "One month together"
    case thirtyInARow = "30 nights in a row"
    case fifty = "50 nights"
    case fiveHundredHours = "500 hours"
    case hundred = "100 nights"
    case thousandHours = "1000 hours"
    case oneEighty = "180 nights"
    case year = "365 nights"
    case travel = "First travel night"
    case perfect = "Perfect score"
    var id: Self { self }

    static let nightGoals: [Badge: Int] = [
        .first: 1, .ten: 10, .month: 30, .fifty: 50, .hundred: 100, .oneEighty: 180, .year: 365
    ]
}

struct Milestones {
    private(set) var earned = [Badge: Day]()
    private(set) var nights = 0
    private(set) var minutes = 0
    private(set) var longest = 0
    private(set) var records = Set<Day>()
    private(set) var latest: Day?

    init(archive: Archive, book: MachineLibrary = MachineLibrary()) {
        // Use machine provenance even if a combined day displays the longer home report.
        let sources = book.machines.filter { book.selected == nil || $0.id == book.selected }.map(\.archive)
        for report in (archive.isSample || sources.isEmpty ? [archive] : sources)
        where report.device == "Transcend Micro" || report.device == AirMiniDashboard.device {
            if let day = report.nights.first(where: { $0.minutes > 0 && $0.provisional != true })?.day {
                earned[.travel] = min(earned[.travel] ?? day, day)
            }
        }
        let streakGoals: [Int: Badge] = [3: .threeInARow, 7: .week, 14: .fortnight, 30: .thirtyInARow]
        let hourGoals: [Int: Badge] = [100: .hours, 500: .fiveHundredHours, 1000: .thousandHours]
        var run = 0
        var best = [String: Int]()
        for night in archive.nights where night.minutes > 0 && night.provisional != true {
            let day = night.day
            run = latest?.advanced(1) == day ? run + 1 : 1
            latest = day
            longest = max(longest, run)
            nights += 1
            minutes += night.minutes
            for (badge, goal) in Badge.nightGoals where nights == goal { earned[badge] = day }
            if let badge = streakGoals[run], earned[badge] == nil { earned[badge] = day }
            for (hours, badge) in hourGoals where minutes >= hours * 60 && earned[badge] == nil {
                earned[badge] = day
            }
            if let score = night.score {
                if score == 100 && earned[.perfect] == nil { earned[.perfect] = day }
                let scale = night.scoreName ?? "myAir"
                if let prior = best[scale], score > prior { records.insert(day) }
                best[scale] = max(score, best[scale] ?? score)
            }
        }
    }

    func recognition(_ night: Night) -> String? {
        guard night.minutes > 0, night.provisional != true, night.scoreGuidance == nil else { return nil }
        if night.score == 100 { return String(localized: "All 100 points! What a night.") }
        if records.contains(night.day) { return String(localized: "A new personal best on this night!") }
        if let badge = Badge.allCases.reversed().first(where: { earned[$0] == night.day }) {
            return String(localized: "\(badge.localizedTitle) · Well done!")
        }
        return nil
    }

    func celebrate(_ night: Night, today: Day) -> Bool {
        latest == night.day && night.day >= today.advanced(-1) && night.day <= today && recognition(night) != nil
    }
}
