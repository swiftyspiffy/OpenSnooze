import Foundation

/// Explicitly opt in on each surface. Never transfer machine, pairing or profile identifiers.
struct PersonalSnapshot: Codable, Equatable, Sendable {
    // WatchConnectivity dictionary keys are part of the wire format.
    static let reportKey = "report"

    struct Row: Codable, Equatable, Sendable, Identifiable {
        let day: Day
        let minutes: Int
        let score: Int?
        let source: ScoreSource?
        var scoreLabel: String { source?.label ?? String(localized: "Score") }
        let ahi: Double?
        let leak: Double?
        let total: Bool
        let partial: Bool
        let mask: Int?
        // Optional so existing Watch and widget caches remain readable on upgrade.
        let scope: Night.ReadingScope?
        var estimated: Bool { scope == .pdfChart }
        var readingNote: String? {
            switch scope {
            case .pdfChart: String(localized: "Estimates from PDF charts")
            case .machineDay: String(localized: "Rates and leak cover the machine’s reporting day.")
            case .weightedNoon: String(localized: "Rates combine both parts. Leak comes from the first report.")
            case nil: nil
            }
        }
        var id: Day { day }
        var duration: String { (estimated ? String(localized: "Est. ") : "") + Measure.usage.format(Double(minutes)) }
        var leakTitle: String { total ? String(localized: "Total leak") : String(localized: "Leak") }
        var leakText: String { Measure.leak.format(leak, showUnit: false) }
        var ahiText: String { (estimated && ahi != nil ? String(localized: "Est. ") : "") + Measure.events.format(ahi, showUnit: false) }
    }

    let rows: [Row]
    let updated: Date
    var latest: Row { rows[rows.count - 1] }

    init?(_ archive: Archive?) {
        guard let archive, !archive.isSample,
              let last = archive.nights.last(where: { $0.provisional != true || $0.minutes > 0 }) else { return nil }
        rows = archive.period(ending: last.day, days: 14).filter(\.hasRecordedUsage).map {
            Row(day: $0.day, minutes: $0.minutes, score: $0.score, source: $0.score == nil ? nil : $0.scoreSource, ahi: $0.ahi, leak: $0.leak,
                total: $0.totalLeak == true, partial: $0.provisional == true || archive.incomplete, mask: $0.pairs, scope: $0.readingScope)
        }
        updated = archive.created
    }

    var week: [Row?] {
        (-6...0).map { offset in rows.first { $0.day == latest.day.advanced(offset) } }
    }

    var weekIncludesEstimates: Bool { week.contains { $0?.estimated == true } }

    var weeklyAverage: String {
        let values = week.compactMap { $0?.minutes }
        guard !values.isEmpty else { return "—" }
        return (weekIncludesEstimates ? String(localized: "Est. ") : "") + Measure.usage.format(Double(values.reduce(0, +)) / Double(values.count))
    }

    static func read(_ url: URL) -> Self? {
        guard let data = try? Data(contentsOf: url), let value = try? JSONDecoder().decode(Self.self, from: data),
              !value.rows.isEmpty, value.rows.count <= 14 else { return nil }
        return value
    }
}

#if os(iOS)
extension ScoreStorage {
    var detailsFile: URL { directory.appending(path: "recent.json") }
    func details(_ data: PersonalSnapshot?) throws {
        if let data {
            var folder = directory
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var fields = URLResourceValues()
            fields.isExcludedFromBackup = true
            try folder.setResourceValues(fields)
            try JSONEncoder().encode(data).write(to: detailsFile, options: [.atomic, .completeFileProtection])
        } else if FileManager.default.fileExists(atPath: detailsFile.path) {
            try FileManager.default.removeItem(at: detailsFile)
        }
    }
}
#endif

#if os(iOS) && canImport(ActivityKit)
import ActivityKit
struct SessionAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable { var start: Date }
}
#endif

struct MorningCheckIn: Codable, Sendable {
    let day: Day
    let rested: Int
    func valid(for snapshot: PersonalSnapshot?) -> Bool {
        guard let latest = snapshot?.rows.last else { return false }
        return latest.day == day && !latest.partial && (1...5).contains(rested)
    }
}

#if os(watchOS)
struct WatchGlance: Codable {
    let day: Day
    let minutes: Int
    let partial: Bool
    let estimated: Bool

    static var file: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.swiftyspiffy.OpenSnooze")?
            .appending(path: "Watch/latest.json")
    }
    static func publish(_ row: PersonalSnapshot.Row?) throws {
        guard let url = file else { throw CocoaError(.fileWriteNoPermission) }
        guard let row else {
            do { try FileManager.default.removeItem(at: url) }
            catch let e as CocoaError where e.code == .fileNoSuchFile {}
            return
        }
        var dir = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var attrs = URLResourceValues()
        attrs.isExcludedFromBackup = true
        try dir.setResourceValues(attrs)
        let value = Self(day: row.day, minutes: row.minutes, partial: row.partial, estimated: row.estimated)
        try JSONEncoder().encode(value).write(to: url, options: [.atomic, .completeFileProtection])
    }
}
#endif
