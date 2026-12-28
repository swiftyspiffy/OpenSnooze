import Foundation

/// Only feature releases get an entry. Build numbers and fixes don't trigger another announcement.
struct WhatsNew: Identifiable, Sendable {
    enum Feature: Sendable {
        case bluetooth, microSync, weeklyGoal, shareGraph
    }

    struct Patch: Identifiable, Sendable {
        let id: String
        let features: [Feature]
    }

    // Newest first. Use the short version for the first release in each series.
    static let announcements = [
        Patch(id: "1.1", features: [.bluetooth, .microSync, .weeklyGoal, .shareGraph])
    ]

    let patches: [Patch]
    let id: String

    init?(version: String, announcements: [Patch] = Self.announcements) {
        guard let installed = Self.components(version) else { return nil }
        let available = announcements.filter { patch in
            guard let parts = Self.components(patch.id) else { return false }
            return parts.prefix(2) == installed.prefix(2) && parts[2] <= installed[2]
        }
        guard let latest = available.first else { return nil }
        id = latest.id
        patches = available
    }

    private static func components(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard (2...3).contains(parts.count) else { return nil }
        let numbers = parts.compactMap { Int($0) }
        guard numbers.count == parts.count, numbers.allSatisfy({ $0 >= 0 }) else { return nil }
        return numbers.count == 2 ? numbers + [0] : numbers
    }

    private static let seenKey = "whatsNew.seen"

    // Run before the 1.0 install migrations create their flags. Debug builds
    // skip the metrics prompt, so they may have a flag but no metrics choice.
    func baselineNewInstall(in defaults: UserDefaults = .standard) {
        guard defaults.object(forKey: Self.seenKey) == nil,
              defaults.object(forKey: "installed.v1.monitor") == nil,
              defaults.object(forKey: "metricsChoice") == nil else { return }
        defaults.set(id, forKey: Self.seenKey)
    }

    func isPending(in defaults: UserDefaults = .standard) -> Bool {
        guard let seen = defaults.string(forKey: Self.seenKey) else { return true }
        return seen.compare(id, options: .numeric) == .orderedAscending
    }

    /// Only one active window may take the announcement, even when several are restored at once.
    @MainActor func claim(in defaults: UserDefaults = .standard) -> Bool {
        guard isPending(in: defaults) else { return false }
        defaults.set(id, forKey: Self.seenKey)
        return true
    }
}
