import Foundation
import Testing
@testable import TherapyCore

@Test func translatedLabelsCoverStoredIdentifiers() throws {
    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Localization/Localizable.xcstrings")
    let source = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any]
    let strings = try #require(source?["strings"] as? [String: Any])
    var labels = Set(JournalEntry.suggestions + SupplyLog.parts)
    func collect<T: CaseIterable & RawRepresentable>(_ type: T.Type) where T.RawValue == String {
        labels.formUnion(type.allCases.map(\.rawValue))
    }
    collect(AlertTiming.self)
    collect(AlertField.self)
    collect(Measure.self)
    collect(Badge.self)
    collect(NightDetails.Group.self)
    collect(HomeMetric.self)
    collect(HomeRoute.self)
    collect(ActivityKind.self)
    collect(ActivityDetail.self)
    collect(DeliverySubject.self)
    collect(DeveloperStep.self)
    collect(BedsideScreen.Style.self)
    collect(BedsideScreen.Sky.self)
    collect(BedsideScreen.Dial.self)
    collect(BedsideScreen.Position.self)
    collect(BedsideScreen.Size.self)
    collect(BedsideScreen.Side.self)
    collect(BedsideScreen.Kind.self)
    collect(BedsideScreen.Metric.self)
    for milestone in [Award.Milestone.started, .other, .nights(1), .nights(3), .nights(5), .nights(7), .nights(14), .nights(21)] {
        let award = Award(milestone: milestone, date: nil)
        labels.insert(award.name)
        labels.insert(award.detail)
    }
    let missing = labels.subtracting(strings.keys).sorted()
    #expect(missing.isEmpty, "Missing manual translations for \(missing)")
}

@Test func oldDefaultAlertsFollowLanguageAndPersonalTextSurvives() throws {
    var rule = AlertRule(.bedtime)
    rule.title = "Bedtime"
    rule.message = "My own reminder"
    let encoder = JSONEncoder()
    let data = try encoder.encode(rule)
    var legacy = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    legacy.removeValue(forKey: "usesLocalizedDefaults")
    let old = try JSONDecoder().decode(AlertRule.self, from: JSONSerialization.data(withJSONObject: legacy))
    let migrated = old.localizedSchedule
    #expect(migrated.title.isEmpty)
    #expect(migrated.text().title == AlertEvent.bedtime.label)
    #expect(migrated.text().body == "My own reminder")
    #expect(migrated.localizedSchedule == migrated)
    // The same text entered intentionally in a new schedule remains a custom title.
    #expect(try JSONDecoder().decode(AlertRule.self, from: data).localizedSchedule == rule)
    #expect(AlertTiming.ended.rawValue == "After a session ends")
    #expect(AlertEvent.stopped.key == "notify.stopped")
}
