import Foundation
import Testing
@testable import TherapyCore

@Test func whatsNewStartsWithOnePointOne() throws {
    for version in ["1.0", "1.0.99", "1.10", "2.1", "Unknown", "1", "1..1", "1.1.beta"] {
        #expect(WhatsNew(version: version) == nil)
    }
    for version in ["1.1", "1.1.0", "1.1.2"] {
        let release = try #require(WhatsNew(version: version))
        #expect(release.id == "1.1")
        #expect(release.patches.first?.features.isEmpty == false)
    }
}

@Test func whatsNewIncludesAllTopicsAndListsEachChangeOnce() throws {
    let release = try #require(WhatsNew(version: "1.1"))
    let patch = try #require(release.patches.first)
    #expect(patch.topics.map(\.id) == [.machines, .night, .history, .bedside, .devices, .support])
    #expect(patch.topics.allSatisfy { !$0.features.isEmpty })
    let changes = patch.features + patch.topics.flatMap(\.features)
    #expect(changes.count == Set(changes).count)
    #expect(patch.features.count == 4)
    #expect(patch.features.contains(.setup) && patch.features.contains(.bluetooth))
    let machines = try #require(patch.topics.first { $0.id == .machines })
    #expect(Set(machines.features).isSuperset(of: [.card, .prisma, .luna, .travelPAP, .dreamStation, .airMiniStatus, .microSync]))
    #expect(changes.contains(.watch))
    let published = WhatsNew.announcements.flatMap { $0.features + $0.topics.flatMap(\.features) }
    #expect(Set(published) == Set(WhatsNew.Feature.allCases))
}

@Test @MainActor func whatsNewSkipsFreshInstallsAndShowsOnceOnUpgrade() throws {
    let release = try #require(WhatsNew(version: "1.1"))
    for marker in [nil, "metricsChoice", "installed.v1.monitor"] as [String?] {
        let name = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        if marker == "metricsChoice" { defaults.set("declined", forKey: "metricsChoice") }
        if marker == "installed.v1.monitor" { defaults.set(false, forKey: "installed.v1.monitor") }
        release.baselineNewInstall(in: defaults)
        defaults.set(true, forKey: "installed.v1.monitor")
        #expect(release.claim(in: defaults) == (marker != nil))
        #expect(!release.claim(in: defaults))
        let fix = try #require(WhatsNew(version: "1.1.1"))
        fix.baselineNewInstall(in: defaults)
        #expect(!fix.isPending(in: defaults))
    }
}

@Test @MainActor func whatsNewGroupsPublishedPatchesAndSkipsDowngrades() throws {
    let name = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    let patches = ["1.2", "1.1.10", "1.1.2", "1.1"].map { WhatsNew.Patch(id: $0, features: [.weeklyGoal]) }
    let early = try #require(WhatsNew(version: "1.1.3", announcements: patches))
    #expect(early.patches.map(\.id) == ["1.1.2", "1.1"])
    early.baselineNewInstall(in: defaults)
    let updated = try #require(WhatsNew(version: "1.1.10", announcements: patches))
    #expect(updated.patches.map(\.id) == ["1.1.10", "1.1.2", "1.1"])
    #expect(updated.claim(in: defaults))
    #expect(!early.claim(in: defaults))
    #expect(!updated.claim(in: defaults))
    let next = try #require(WhatsNew(version: "1.2.0", announcements: patches))
    #expect(next.patches.map(\.id) == ["1.2"])
    #expect(next.claim(in: defaults))
}
