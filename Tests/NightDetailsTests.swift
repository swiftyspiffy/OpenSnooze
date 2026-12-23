import Testing
@testable import TherapyCore

private let day = Day("2026-12-21")!

@Test func highlightsUseMediansAndPreserveRealZeros() {
    let night = Night(day: day, minutes: 400, apnea: 0.1, hypopnea: 0, leak: 7.2, metrics: [
        Reading(name: "Leak P95", value: 7.2, unit: "L/min"),
        Reading(name: "Leak median", value: 0, unit: "L/min"),
        Reading(name: "Target pressure median", value: 8.4, unit: "cmH₂O"),
        Reading(name: "Mask pressure median", value: 6.24, unit: "cmH₂O"),
        Reading(name: "Respiratory rate median", value: 11.6, unit: "breaths/min"),
        Reading(name: "Respiratory rate max", value: 18, unit: "breaths/min")
    ])
    let details = NightDetails(night)
    #expect(details.highlights.map(\.title) == ["Breathing rate", "Typical mask leak", "Mask pressure"])
    #expect(details.highlights.map(\.reading.value) == [11.6, 0, 6.24])
    #expect(details.sections.map(\.group) == [.events, .breathing, .leak, .pressure])
    #expect(details.sections.first?.items.map(\.value) == [0.1, 0])
    #expect(details.readings.count == 8)
}

@Test func partialReadingsAreNeverReplacedByAnotherStatistic() {
    var night = Night(day: day, minutes: 50)
    #expect(NightDetails(night).readings.isEmpty)
    let extra = Reading(name: "New reading", value: 3, unit: "")
    night.metrics = [
        Reading(name: "Mask pressure P95", value: 5, unit: "cmH₂O"),
        Reading(name: "Leak median", value: 7, unit: "L/s"),
        extra, extra
    ]
    let details = NightDetails(night)
    #expect(details.highlights.isEmpty)
    #expect(details.sections.flatMap(\.items).count == 4)
    #expect(details.sections.last?.items == [extra, extra])
    night.metrics = nil
    night.hypopnea = 0
    #expect(NightDetails(night).readings == [Reading(name: "Hypopneas per hour", value: 0, unit: "")])
}

@Test func otherMachinesKeepTheirOwnReadingNamesAndUnits() {
    let micro = Night(day: day, minutes: 60, apnea: 1, metrics: [
        Reading(name: "Sessions", value: 2, unit: ""),
        Reading(name: "Maximum pressure", value: 9, unit: "cmH₂O"),
        Reading(name: "Peak total leak", value: 15, unit: "L/min")
    ], totalLeak: true)
    #expect(NightDetails(micro).highlights.map(\.reading) == micro.metrics)
    let hms = Night(day: day, minutes: 60, metrics: [
        Reading(name: "Mean pulse", value: 56, unit: "bpm"),
        Reading(name: "Mean oxygen", value: 96, unit: "%"),
        Reading(name: "myAir usage", value: 58, unit: "min")
    ])
    #expect(NightDetails(hms).highlights.map(\.title) == ["Average pulse", "Average oxygen level"])
    #expect(NightDetails(hms).sections.map(\.group) == [.vitals, .comparison])
}
