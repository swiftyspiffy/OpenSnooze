import Foundation
import Testing
@testable import TherapyCore

private let mayNight = Day("2024-05-14")!
private let mayReport = Day("2024-05-17")!

private func dashboard(_ date: String = "Tuesday, May 14-") throws -> AirMiniDashboard {
    typealias Text = AirMiniDashboard.Fragment
    let labels = [date, "myAir score", "6:00 usage hours", "Good mask seal", "6.7 events per hour", "1 mask on/off", "Total myAir score"]
    let scores = ["60 / 70", "16/20", "4/5", "5 / 5", "85/100"]
    let left = labels.enumerated().map { Text(text: $1, x: 0.2, y: CGFloat(8 - $0), height: 0.4) }
    let right = scores.enumerated().map { Text(text: $1, x: 0.8, y: CGFloat(6 - $0) + 0.05, height: 0.4) }
    return try #require(AirMiniDashboard.recognize(right + left, today: mayReport))
}

@Test func airMiniReadsDashboardColumnsAndRequiresReliableDates() throws {
    let draft = try dashboard()
    #expect(draft.day == mayNight)
    let archive = try draft.report(addingTo: nil, zone: .gmt)
    let night = try #require(archive.nights.first)
    #expect(night.minutes == 360 && night.ahi == 6.7 && night.pairs == 1 && night.score == 85)
    #expect(night.sealPoints == 16 && night.usagePoints == 60 && night.eventPoints == 4 && night.maskPoints == 5)
    #expect(night.leak == nil && night.timeline == nil)
    #expect(try Transfer.read(Transfer.backup(archive)) == archive)
    #expect(try dashboard("Friday, May 14").day == nil)
    #expect(try dashboard("Sunday, December 31").day == nil)
    #expect(AirMiniDashboard.recognize([.init(text:"Score 85", x:0, y:1, height:1)], today: mayReport) == nil)
}

@Test func airMiniReviewRequiresCorrectionsBeforeImport() throws {
    var draft = try dashboard()
    draft.score = "77"
    #expect(throws: AirMiniDashboard.Problem.points) { try draft.report(addingTo: nil) }
    draft.usagePoints = ""
    draft.events = "NaN"
    #expect(throws: AirMiniDashboard.Problem.values) { try draft.report(addingTo: nil) }
    draft.events = "6,7"
    draft.minutes = "60"
    #expect(throws: AirMiniDashboard.Problem.usage) { try draft.report(addingTo: nil) }
    draft.minutes = "07"
    draft.day = nil
    #expect(throws: AirMiniDashboard.Problem.date) { try draft.report(addingTo: nil) }
    draft.day = mayNight
    #expect(try draft.report(addingTo: nil).nights.first?.ahi == 6.7)
}

@Test func airMiniAppendsAndCorrectsOnlyDashboardReports() throws {
    var draft = try dashboard()
    let first = try draft.report(addingTo: nil)
    draft.day = mayNight.advanced(1)
    let two = try draft.report(addingTo: first)
    #expect(two.nights.map(\.day) == [mayNight, mayNight.advanced(1)])
    draft.hours = "5"
    let corrected = try draft.report(addingTo: two)
    #expect(corrected.nights.map(\.minutes) == [360, 300])
    var other = first
    other.source = "AirSense 11 · Bluetooth"
    #expect(try draft.report(addingTo: other).nights.count == 1)
    other = first
    other.isSample = true
    #expect(try draft.report(addingTo: other).nights.count == 1)
}

private let usage = #"""
{"events":[
{"time":"2024-05-14T23:00:00.000Z","event":"MaskOn"},
{"time":"2024-05-15T00:00:00Z","event":"MaskOff"},
{"time":"2024-05-15T03:00:00Z","event":"MaskOn"},
{"time":"2024-05-15T04:00:00Z","event":"MaskOff"}
]}
"""#
private let breathing = #"""
{"events":[
{"time":"2024-05-14T23:15:00Z","event":"ApneaEnd"},
{"time":"2024-05-14T23:15:00Z","event":"ObstructiveApneaEnd","durationSeconds":13.4},
{"time":"2024-05-15T01:00:00Z","event":"ApneaEnd"},
{"time":"2024-05-15T03:17:00Z","event":"HypopneaEnd"},
{"time":"2024-05-15T03:18:00Z","event":"ReraEnd"}
]}
"""#
private let channel = AirMiniLog.Channel.self

@Test func airMiniRequestsFullUTCDateAndKeepsFractionalSeconds() throws {
    #expect(AirMiniLog.historyStart(now: mayNight.value) == "2024-04-14T12:00:00.000Z")
    let row = usage.replacingOccurrences(of: "00.000Z", with: "00.125Z")
    let data = Data("{\"UsageEvents-TherapyStatusEvent\":[\(row)]}".utf8)
    let archive = try Transfer.read(data, zone: .gmt)
    let start = try #require(archive.nights.first?.timeline?.first?.time)
    #expect(start.timeIntervalSince(mayNight.value) == 11 * 3600 + 0.125)
}

@Test func airMiniSyncExportBuildsNightsFromCompletedSessionsOnly() throws {
    let input = """
    {"\(channel.usage.rawValue)":[\(usage)], "\(channel.breathing.rawValue)":[\(breathing)],
     "\(channel.pressure.rawValue)":[{"periodic":{"startTime":"2024-05-14T23:00:00Z","interval":60,"values":[6.5,7]}}],
     "\(channel.leak.rawValue)":[{"periodic":{"startTime":"2024-05-15T03:00:00Z","values":[2,5,4]}}]}
    """
    let archive = try Transfer.read(Data(input.utf8), zone: .gmt)
    let night = try #require(archive.nights.first)
    #expect(archive.nights.count == 1 && night.day == mayNight)
    #expect(night.minutes == 120 && night.pairs == 2 && night.intervals.count == 2)
    #expect(night.ahi == 1 && night.apnea == 0.5 && night.hypopnea == 0.5)
    #expect(night.timeline?.filter(\.kind.breathing).count == 3)
    #expect(night.timeline?.first(where: { $0.kind == .obstructiveApnea })?.seconds == 13)
    #expect(night.leak == 5 && night.traces?.first?.points.map(\.value) == [6.5, 7])
    #expect(try Transfer.read(Transfer.backup(archive)) == archive)
    #expect(try Transfer.read(Transfer.csv(archive)).nights.first?.ahi == 1)
}

@Test func airMiniBluetoothWaitsForEveryAcceptedChannel() throws {
    var log = AirMiniLog()
    try log.acceptChannels("""
    {"dataIds":[{"dataId":"\(channel.usage.rawValue)"},{"dataId":"\(channel.breathing.rawValue)"},
      {"dataId":"\(channel.pressure.rawValue)","valid":false}]}
    """)
    func message(_ id: AirMiniLog.Channel, _ content: String) -> String {
        let row = content.dropFirst().dropLast()
        return """
        {"params":{"data":[{"dataId":"\(id.rawValue)","complete":true,\(row)}]}}
        """
    }
    try log.receive(message(.usage, usage))
    #expect(!log.finished)
    try log.receive(message(.breathing, breathing))
    #expect(log.finished)
    let report = try log.report(zone: .gmt)
    #expect(report.nights.first?.ahi == 1)
    #expect(report.nights.first?.leak == nil)
    #expect(report.nights.first?.score == nil)
}

@Test func airMiniBluetoothUsesSelectedZoneAndReviewsCompletedNightsOnlyOnce() throws {
    var log = AirMiniLog()
    try log.acceptChannels("""
    {"result":{"dataIds":[{"dataId":"\(channel.usage.rawValue)","valid":true},
     {"dataId":"\(channel.breathing.rawValue)","valid":true},
     {"dataId":"\(channel.leak.rawValue)","valid":false}]}}
    """)
    try log.receive("""
    {"params":{"data":[{"dataId":"\(channel.usage.rawValue)","complete":true,\(usage.dropFirst().dropLast())},
     {"dataId":"\(channel.leak.rawValue)","periodic":{"startTime":"2024-05-14T23:00:00Z","values":[23]}}]}}
    """)
    #expect(!log.finished)
    try log.receive("""
    {"params":{"data":[{"dataId":"\(channel.breathing.rawValue)","complete":true,\(breathing.dropFirst().dropLast())}]}}
    """)
    #expect(log.finished)
    let zone = try #require(TimeZone(secondsFromGMT: 13 * 3600))
    let report = try log.report(zone: zone)
    #expect(report.source == "AirMini · Bluetooth" && report.zone == zone.identifier)
    #expect(!AirMiniDashboard.canExtend(report))
    let night = try #require(report.nights.first)
    #expect(night.day == mayNight.advanced(1) && night.ahi == 1 && night.leak == nil)
    let book = MachineLibrary()
    let plan = try book.preview(report)
    #expect(book.machines.isEmpty && plan.added == 1)
    let again = try plan.book.preview(report)
    #expect(again.unchanged == 1 && again.added == 0 && again.updated == 0)
}

@Test func airMiniBluetoothRequiresAcceptedUsageChannel() {
    var log = AirMiniLog()
    #expect(throws: AirMiniLog.Problem.noNights) {
        try log.acceptChannels("""
        {"result":{"dataIds":[{"dataId":"\(channel.usage.rawValue)","valid":false},
         {"dataId":"\(channel.pressure.rawValue)","valid":true}]}}
        """)
    }
    #expect(!log.finished)
}

@Test func airMiniMissingChannelsAreNotZerosAndAnOpenMaskDoesNotInventAnEnd() throws {
    let open = #"{"events":[{"time":"2024-05-15T05:00:00Z","event":"MaskOn"}]}"#
    let input = "{\"UsageEvents-TherapyStatusEvent\":[\(usage),\(open)]}"
    let report = try Transfer.read(Data(input.utf8), zone: .gmt)
    #expect(report.incomplete && report.nights.first?.minutes == 120)
    #expect(report.nights.first?.ahi == nil && report.nights.first?.provisional == true)
    #expect(throws: AirMiniLog.Problem.noNights) {
        try Transfer.read(Data("{\"UsageEvents-TherapyStatusEvent\":[\(open)]}".utf8))
    }
    #expect(throws: (any Error).self) {
        try Transfer.read(Data(input.replacingOccurrences(of: "2024-05-14", with: "bad").utf8))
    }
}

@Test func explicitShorterDashboardCorrectionSurvivesAMergeAndNearbySync() throws {
    var draft = try dashboard()
    let first = try draft.report(addingTo: nil)
    var library = MachineLibrary()
    try library.add(first)
    draft.day = mayNight.advanced(1)
    try library.add(draft.report(addingTo: nil))
    let before = try #require(library.current)
    draft.day = mayNight
    draft.hours = "4"
    let shorter = try draft.report(addingTo: nil)
    let routine = try library.preview(shorter)
    #expect(routine.updated == 0 && routine.unchanged == 1 && routine.replacing == nil)
    let plan = try library.preview(shorter, dashboard: true)
    #expect(plan.replacing?.minutes == 360 && plan.updated == 1)
    let after = plan.machine.archive
    #expect(after.nights.map(\.minutes) == [240, 360])
    #expect(try NearbyReport.merge(before, after) == after)
    #expect(try NearbyReport.merge(after, before) == after)
    #expect(try plan.book.preview(shorter, dashboard: true).unchanged == 1)
    #expect(try plan.book.preview(first).updated == 0)
    #expect(throws: Transfer.Problem.invalid) { try library.preview(before, dashboard: true) }
}
