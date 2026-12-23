import Foundation

enum NightCard: String, Codable, CaseIterable, Identifiable {
    case score, usage, seal, events, mask, signals, timeline, details, sleep, milestones
    var id: Self { self }
    var isMetric: Bool { [.usage, .seal, .events, .mask].contains(self) }
}

struct DashboardLayout: Codable, Equatable {
    static let key = "dashboard.layout.v1"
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
        return result
    }
}

enum Badge: String, CaseIterable, Identifiable {
    case first = "First night"
    case week = "Seven nights in a row"
    case hours = "100 hours"
    case month = "One month together"
    case travel = "First travel night"
    case perfect = "Perfect score"
    case hundred = "100 nights"
    var id: Self { self }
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
        var run = 0
        var best = [String: Int]()
        for night in archive.nights where night.minutes > 0 && night.provisional != true {
            let day = night.day
            run = latest?.advanced(1) == day ? run + 1 : 1
            latest = day
            longest = max(longest, run)
            nights += 1
            minutes += night.minutes
            if nights == 1 { earned[.first] = day }
            if nights == 30 { earned[.month] = day }
            if nights == 100 { earned[.hundred] = day }
            if run == 7 && earned[.week] == nil { earned[.week] = day }
            if minutes >= 6000 && earned[.hours] == nil { earned[.hours] = day }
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
