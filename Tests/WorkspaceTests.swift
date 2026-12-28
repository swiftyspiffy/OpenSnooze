import Foundation
import Testing
@testable import TherapyCore

@Test func graphAxesAlignLocalNightsAndElapsedTime() throws {
    let start = try #require(ISO8601DateFormatter().date(from: "2026-02-02T05:00:00Z"))
    let day = try #require(Day("2026-02-01"))
    var night = Night(day: day, minutes: 180, timeline: [
        Moment(kind: .therapyStart, time: start),
        Moment(kind: .therapyStop, time: start.addingTimeInterval(10800))
    ])
    night.originZone = "America/Los_Angeles"
    let wall = GraphAxis(night, zone: "GMT", clockTime: true)
    #expect(wall.zone == "GMT")
    #expect(wall.offset(start) == 17 * 3600)
    #expect(wall.date(20 * 3600) == start.addingTimeInterval(10800))
    let pacific = GraphAxis(night, zone: "America/Los_Angeles", clockTime: true)
    #expect(pacific.offset(start) == 9 * 3600)
    #expect(pacific.date(12 * 3600) == wall.date(20 * 3600))
    let elapsed = GraphAxis(night, zone: "GMT", clockTime: false)
    #expect(elapsed.offset(start) == 0)
    #expect(elapsed.limits == 0...10800)
    #expect(GraphAxis.window(elapsed.limits, center: 1, length: 60) == 0...60)
    #expect(GraphAxis.window(elapsed.limits, center: 10800, length: 0) == 10798...10800)
    #expect(GraphAxis.window(elapsed.limits, center: 30000, length: 60000) == elapsed.limits)
}

@Test func airflowSelectionUsesRawSamplesEvenWhenOverviewIsReduced() {
    let start = Date(timeIntervalSince1970: 1720000000)
    let file = FlowRecording(start: start, hz: 25, gain: 0.5, offset: 0,
                             samples: Data([0,0, 2,0, 8,0, 252,255, 1,0, 10,0, 0,0, 0,0]))
    let window = start.addingTimeInterval(0.04)...start.addingTimeInterval(0.20)
    let indices = file.indices(in: window)
    #expect(indices == 1..<6)
    var stats = SampleStats()
    #expect(stats.average == nil)
    for index in indices { stats.add(file.value(index)) }
    #expect(stats.count == 5)
    #expect(stats.low == -2)
    #expect(stats.high == 5)
    #expect(stats.average == 1.7)
    #expect(file.envelope(in: window, bins: 1).map(\.value) == [-2,5])
    #expect(file.reading(at: start.addingTimeInterval(0.12)) == -2)
    #expect(file.reading(at: file.end) == nil)
    #expect(file.reading(at: start.addingTimeInterval(-1)) == nil)
    #expect(file.indices(in: file.end...file.end.addingTimeInterval(1)).isEmpty)
}

@Test func historySortKeepsUnavailableReadingsLastAndLeakTypesSeparate() throws {
    let day = try #require(Day("2026-01-01"))
    let zero = Night(day: day, minutes: 12, ahi: 0, leak: 0)
    let other = Night(day: day.advanced(1), minutes: 0, ahi: 1, leak: 9, provisional: true, totalLeak: true)
    let missing = Night(day: day.advanced(2), minutes: 34)
    let rows = [missing, other, zero].map { HistoryRow(night: $0, machine: "A") }
    #expect(HistoryRow.sorted(rows, by: .ahi, ascending: true).map(\.id) == [zero.day, other.day, missing.day])
    #expect(HistoryRow.sorted(rows, by: .ahi, ascending: false).map(\.id) == [other.day, zero.day, missing.day])
    #expect(ReportColumn.leak.value(zero) == 0)
    #expect(ReportColumn.leak.value(other) == nil)
    #expect(ReportColumn.totalLeak.value(other) == 9)
    #expect(ReportColumn.usage.value(other) == nil)
    #expect(ReportColumn.pressure.value(other) == nil)
}

@Test func columnPreferencesMigrateAndSanitize() throws {
    var layout = ColumnLayout(order: [.date, .ahi], hidden: [.date, .pressure], widths: [.date: 600, .ahi: -4])
    let restored = ColumnLayout.load(try JSONEncoder().encode(layout))
    #expect(restored.visible.prefix(2) == [.date, .ahi])
    #expect(!restored.visible.contains(.pressure))
    #expect(restored.width(.date) == 360)
    #expect(restored.width(.ahi) == 90)
    #expect(restored.order.count == ReportColumn.allCases.count)
    layout.order.append(.ahi)
    #expect(ColumnLayout.load(try JSONEncoder().encode(layout)) == ColumnLayout())
}

@Test func therapyPressureColumnDoesNotSubstituteMaskPressure() throws {
    let day = try #require(Day("2026-01-01"))
    let mask = Trace(name: "Mask pressure", unit: "cmH₂O", points: [.init(time: day.value, value: 12)])
    var night = Night(day: day, minutes: 42, traces: [mask])
    #expect(ReportColumn.pressure.value(night) == nil)
    night.traces?.append(Trace(name: "Therapy pressure", unit: "cmH₂O", points: [
        .init(time: day.value, value: 6),
        .init(time: day.value.addingTimeInterval(60), value: 9)
    ]))
    #expect(ReportColumn.pressure.value(night) == 7.5)
}
