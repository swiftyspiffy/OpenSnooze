import Foundation

/// Only the score, usage, day and their display context can cross into the optional widget's App Group.
struct ScoreSnapshot: Codable, Equatable, Sendable {
    let day: Day
    let minutes: Int
    let score: Int?
    let source: ScoreSource?
    let partial: Bool?
    let scope: Night.ReadingScope?

    init?(archive: Archive) {
        guard !archive.isSample,
              let latest = archive.nights.last(where: { $0.provisional != true || $0.minutes > 0 })
                ?? archive.nights.last else { return nil }
        day = latest.day
        minutes = latest.minutes
        score = latest.score
        source = score == nil ? nil : latest.scoreSource
        partial = latest.provisional == true || archive.incomplete
        scope = latest.readingScope
    }

    static let widgetKind = "NightlyScore"
}

struct ScoreStorage {
    let directory: URL
    private var file: URL { directory.appending(path: "score.json") }

    #if os(iOS)
    static var shared: ScoreStorage? {
        guard let root = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.swiftyspiffy.OpenSnooze"
        ) else { return nil }
        return ScoreStorage(directory: root.appending(path: "Widget", directoryHint: .isDirectory))
    }
    #endif

    func load() -> ScoreSnapshot? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(ScoreSnapshot.self, from: data)
    }

    func save(_ snapshot: ScoreSnapshot) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var options: Data.WritingOptions = .atomic
        #if os(iOS)
        var folder = directory
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        options.insert(.completeFileProtection)
        #endif
        try JSONEncoder().encode(snapshot).write(to: file, options: options)
    }

    func remove() throws {
        do { try FileManager.default.removeItem(at: file) }
        catch let error as CocoaError where error.code == .fileNoSuchFile { }
    }
}
