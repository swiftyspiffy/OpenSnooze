import Foundation

struct JournalEntry: Identifiable, Equatable, Codable {
    let day: Day
    var tags = Set<String>()
    var note = ""
    var rested: Int?
    var id: Day { day }
    static let suggestions = ["Travel", "New mask", "Congestion", "Alcohol", "Medication change", "Late bedtime", "Felt rested"]
}

struct SupplyLog: Identifiable, Equatable, Codable {
    var id = UUID()
    let machine: UUID
    var part: String
    var name = ""
    var dates: Set<Day>
    var spares: Int?
    var lowAt: Int?
    var alertOnLow: Bool?
    var goalHours: Int?

    var isLow: Bool { spares.map { $0 <= (lowAt ?? 1) } ?? false }

    mutating func replace(on date: Day, useSpare: Bool) {
        guard dates.insert(date).inserted, useSpare, let spares, spares > 0 else { return }
        self.spares = spares - 1
    }
    struct Replacement: Equatable {
        let before: SupplyLog
        let after: SupplyLog

        init?(before: SupplyLog, after: SupplyLog) {
            guard before.id == after.id, after.dates.isStrictSuperset(of: before.dates) else { return nil }
            self.before = before
            self.after = after
        }

        // Refuse to roll back a later restock, edit or deletion.
        func undo(in book: inout Notebook) {
            guard let i = book.supplies.firstIndex(of: after) else { return }
            book.supplies[i] = before
        }
    }

    static let parts = ["Mask", "Cushion", "Filter", "Hose", "Water chamber", "Headgear"]

    func usage(in nights: [Night]) -> Int? {
        guard let start = dates.max() else { return nil }
        let reports = nights.filter { $0.day >= start }
        return reports.isEmpty ? nil : reports.reduce(0) { $0 + $1.minutes }
    }
}

struct Notebook: Codable, Equatable {
    var entries = [JournalEntry]()
    var supplies = [SupplyLog]()
    var machineArea: MachineArea?
    var bookmarks: [VisitBookmark]?

    mutating func removeMachines(_ ids: Set<UUID>) {
        bookmarks?.removeAll { mark in mark.machine.map(ids.contains) ?? false }
        supplies.removeAll { ids.contains($0.machine) }
        if let area = machineArea, ids.contains(area.home) || ids.contains(area.travel) { machineArea = nil }
    }

    mutating func tagTravel(_ days: [Day]) {
        var pending = Set(days)
        for index in entries.indices where pending.remove(entries[index].day) != nil {
            entries[index].tags.insert("Travel")
        }
        entries += pending.map { JournalEntry(day: $0, tags: ["Travel"]) }
        entries.sort { $0.day > $1.day }
    }

    mutating func save(_ entry: JournalEntry) {
        entries.removeAll { $0.day == entry.day }
        if entry.rested != nil || !entry.tags.isEmpty || !entry.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            entries.append(entry)
            entries.sort { $0.day > $1.day }
        }
    }

    func tagged(_ tag: String, in nights: [Night]) -> NightGroups {
        // An unrecorded night tells us nothing about the presence or absence of a tag.
        let logged = Set(entries.map(\.day))
        let tagged = Set(entries.filter { $0.tags.contains(tag) }.map(\.day))
        let eligible = nights.filter { $0.provisional != true && $0.minutes > 0 && logged.contains($0.day) }
        return NightGroups(first: eligible.filter { tagged.contains($0.day) },
                           second: eligible.filter { !tagged.contains($0.day) })
    }
}

struct NightGroups {
    let first: [Night]
    let second: [Night]

    static func change(_ day: Day, nights: [Night]) -> Self {
        let eligible = nights.filter { $0.provisional != true && $0.minutes > 0 }.sorted { $0.day < $1.day }
        return Self(first: Array(eligible.filter { $0.day < day }.suffix(14)),
                    second: Array(eligible.filter { $0.day >= day }.prefix(14)))
    }

    func label(_ metric: Measure) -> String? {
        let all = first + second
        if metric == .leak {
            return Night.mixedLeakTypes(all) ? nil : all.first { $0.leak != nil }?.leakLabel
        }
        return all.contains { metric.value($0) != nil } ? metric.localizedTitle : nil
    }
}
