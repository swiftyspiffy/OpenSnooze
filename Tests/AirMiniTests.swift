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

private func accepted(_ stream: Int, _ channels: [AirMiniLog.Channel] = [.usage, .leak]) -> String {
    let names = channels.map { #"{"dataId":"\#($0.rawValue)"}"# }.joined(separator: ",")
    return #"{"logStreamId":\#(stream),"dataIds":[\#(names)]}"#
}

private func logged(_ stream: Int, _ rows: String) -> String {
    #"{"jsonrpc":"2.0","method":"LoggedData","params":{"logStreamId":\#(stream),"data":[\#(rows)]}}"#
}

private func terminal(_ id: AirMiniLog.Channel, _ fields: String = "") -> String {
    let payload = fields.isEmpty ? "" : "," + fields.dropFirst().dropLast()
    return #"{"dataId":"\#(id.rawValue)","complete":true\#(payload)}"#
}

@Test func airMiniDelayedCompletionCannotCloseOrExtendTheRetry() throws {
    let start = ContinuousClock.now
    var a = AirMiniLog(now: start)
    try a.acceptChannels(accepted(41), now: start)
    let late = logged(41, terminal(.leak, #"{"periodic":{"startTime":"2024-05-14T23:00:00Z","interval":60,"values":[4]}}"#))
    let retry = start.advanced(by: .seconds(36))
    #expect(a.deadline < retry)
    #expect(throws: AirMiniLog.Problem.timeout) { try a.receive(late, now: retry) }
    #expect(throws: AirMiniLog.Problem.invalid) { try a.report(zone: .gmt) }

    var book = MachineLibrary()
    try book.add(try dashboard().report(addingTo: nil))
    let saved = book.machines
    var b = AirMiniLog(now: retry)
    try b.acceptChannels(accepted(42), now: retry)
    try b.receive(logged(42, terminal(.usage, usage)), now: retry)
    let due = b.deadline
    #expect(try !b.receive(late, now: retry.advanced(by: .seconds(30))))
    #expect(b.deadline == due && b.pending == [.leak])
    #expect(!b.finished && book.machines == saved)
    #expect(throws: AirMiniLog.Problem.invalid) { try b.report(zone: .gmt) }

    let correct = terminal(.leak, #"{"periodic":{"startTime":"2024-05-14T23:01:00Z","interval":60,"values":[0.4]}}"#)
    try b.receive(logged(42, correct), now: retry.advanced(by: .seconds(32)))
    #expect(b.finished)
    let result = try b.report(zone: .gmt)
    #expect(result.nights.first?.leak == 24)
    #expect(result.nights.first?.traces?.first?.points.count == 1)
    let preview = try book.preview(result)
    #expect(book.machines == saved && preview.added == 1)
}

@Test func airMiniBluetoothWaitsForEveryAcceptedChannel() throws {
    var log = AirMiniLog()
    try log.acceptChannels("""
    {"logStreamId":8,"dataIds":[{"dataId":"\(channel.usage.rawValue)"},{"dataId":"\(channel.breathing.rawValue)"},
      {"dataId":"\(channel.pressure.rawValue)","valid":false}]}
    """)
    func message(_ id: AirMiniLog.Channel, _ content: String) -> String {
        let row = content.dropFirst().dropLast()
        return """
        {"method":"LoggedData","params":{"logStreamId":8,"data":[{"dataId":"\(id.rawValue)","complete":true,\(row)}]}}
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
    {"logStreamId":8,"dataIds":[{"dataId":"\(channel.usage.rawValue)","valid":true},
     {"dataId":"\(channel.breathing.rawValue)","valid":true},
     {"dataId":"\(channel.leak.rawValue)","valid":false}]}
    """)
    try log.receive("""
    {"method":"LoggedData","params":{"logStreamId":8,"data":[{"dataId":"\(channel.usage.rawValue)","complete":true,\(usage.dropFirst().dropLast())},
     {"dataId":"\(channel.leak.rawValue)","periodic":{"startTime":"2024-05-14T23:00:00Z","values":[23]}}]}}
    """)
    #expect(!log.finished)
    try log.receive("""
    {"method":"LoggedData","params":{"logStreamId":8,"data":[{"dataId":"\(channel.breathing.rawValue)","complete":true,\(breathing.dropFirst().dropLast())}]}}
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
    #expect(throws: AirMiniLog.Problem.usageRejected) {
        try log.acceptChannels("""
        {"logStreamId":8,"dataIds":[{"dataId":"\(channel.usage.rawValue)","valid":false},
         {"dataId":"\(channel.pressure.rawValue)","valid":true}]}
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

@Test func airMiniBuffersOnlyUntilAcceptanceThenReplaysTheMatchingStream() throws {
    let start = ContinuousClock.now
    var log = AirMiniLog(now: start)
    let due = log.deadline
    let usageRow = terminal(.usage, usage)
    let leak = terminal(.leak, #"{"periodic":{"startTime":"2024-05-14T23:00:00Z","interval":60,"values":[0.2]}}"#)
    try log.receive(logged(7, leak), now: start)
    try log.receive(logged(8, usageRow), now: start)
    try log.receive(logged(8, usageRow), now: start.advanced(by: .seconds(12)))
    #expect(log.deadline == due && log.pending.count == 4 && !log.finished)
    try log.acceptChannels(accepted(8), now: start.advanced(by: .seconds(15)))
    #expect(log.pending == [.leak] && log.deadline > due)
    let waiting = log.deadline
    for message in [logged(8, usageRow), logged(8, terminal(.pressure)),
                    logged(7, leak), logged(8, ""), logged(8, #"{"dataId":"Other","complete":true}"#),
                    logged(8, leak).replacingOccurrences(of: "LoggedData", with: "StreamData"),
                    #"{"method":"LoggedData","params":{"data":[\#(leak)]}}"#] {
        #expect(try !log.receive(message, now: start.advanced(by: .seconds(20))))
    }
    #expect(log.pending == [.leak] && log.deadline == waiting)
    try log.receive(logged(8, terminal(.leak)), now: start.advanced(by: .seconds(21)))
    #expect(log.finished)
    #expect(try !log.receive(logged(8, leak)))
    #expect(try log.report(zone: .gmt).nights.first?.leak == nil)
}

@Test func airMiniAcceptanceIsBoundedAndRequiresAStream() throws {
    var log = AirMiniLog()
    #expect(throws: AirMiniLog.Problem.missingStream) { try log.acceptChannels(#"{"dataIds":[]}"#) }
    #expect(throws: AirMiniLog.Problem.missingStream) { try log.acceptChannels(#"{"error":{"code":-1}}"#) }
    #expect(throws: (any Error).self) { try log.acceptChannels(#"{"logStreamId":-1}"#) }
    #expect(throws: AirMiniLog.Problem.usageRejected) { try log.acceptChannels(accepted(5, [.leak])) }
    let early = logged(5, terminal(.usage, usage))
    for _ in 0..<128 { try log.receive(early) }
    #expect(throws: AirMiniLog.Problem.invalid) { try log.receive(early) }
    var another = AirMiniLog()
    let big = logged(1, String(repeating: " ", count: 512 * 1024))
    #expect(throws: AirMiniLog.Problem.invalid) { try another.receive(big) }
    let due = another.deadline
    #expect(throws: AirMiniLog.Problem.timeout) { try another.acceptChannels(accepted(1), now: due) }
}

@Test func airMiniTerminalBatchesAreOrderIndependentAndConvertBluetoothLeakOnly() throws {
    let leak = #"{"periodic":{"startTime":"2024-05-14T23:00:00.125Z","interval":60,"values":[0.10,0.20,0.40]}}"#
    let pressure = #"{"periodic":{"startTime":"2024-05-14T23:00:00Z","interval":60,"values":[6,12,24]}}"#
    let rows = [terminal(.leak, leak), terminal(.pressure, pressure), terminal(.usage, usage), terminal(.breathing, breathing)]
    var log = AirMiniLog()
    try log.receive(logged(0, rows.reversed().joined(separator: ",").replacingOccurrences(of: "true", with: "1")))
    try log.acceptChannels(#"{"logStreamId":0}"#)
    #expect(log.finished)
    let report = try log.report(zone: .gmt)
    let night = try #require(report.nights.first)
    #expect(night.minutes == 120 && night.ahi == 1 && night.leak == 24)
    let traces = try #require(night.traces)
    #expect(traces.map(\.unit) == ["cmH₂O", "L/min"])
    #expect(traces.allSatisfy { $0.points.map(\.value) == [6, 12, 24] })
    #expect(traces[1].points[2].time.timeIntervalSince(traces[0].points[0].time) == 120.125)
    #expect(try Transfer.read(Transfer.backup(report)) == report)

    let file = #"{"\#(channel.usage.rawValue)":[\#(usage)],"\#(channel.leak.rawValue)":[\#(pressure)]}"#
    let legacy = try AirMiniLog.read(Data(file.utf8), zone: .gmt)
    #expect(legacy.nights.first?.leak == 24)
    #expect(legacy.nights.first?.traces?.first?.points.map(\.value) == [6, 12, 24])
}

@Test func airMiniOnlyNewSamplesAndTerminalsExtendTheDeadline() throws {
    let start = ContinuousClock.now
    var log = AirMiniLog(now: start)
    try log.acceptChannels(accepted(1), now: start)
    func packet(_ minute: String, _ value: String) -> String {
        #"{"dataId":"\#(channel.leak.rawValue)","periodic":{"startTime":"2024-05-14T23:\#(minute):00Z","values":[\#(value)],"interval":60},"complete":0}"#
    }
    let late = logged(1, packet("05", "0.4"))
    #expect(try log.receive(late, now: start.advanced(by: .seconds(10))))
    let deadline = log.deadline
    #expect(try !log.receive(late, now: start.advanced(by: .seconds(20))))
    #expect(log.deadline == deadline)
    let rows = [terminal(.leak), packet("00", "0"), terminal(.usage, usage), terminal(.leak)]
    try log.receive(logged(1, rows.joined(separator: ",")), now: start.advanced(by: .seconds(25)))
    let result = try #require(log.report(zone: .gmt).nights.first)
    let trace = try #require(result.traces?.first)
    #expect(trace.segments.count == 2 && trace.points.map(\.value) == [0, 24])
}

@Test func airMiniRejectsInvalidMinuteRowsAndStringCompletions() throws {
    for fields in [#""values":[0.1]"#, #""values":[2],"interval":0.04"#, #""values":[2],"interval":59"#,
                   #""values":[1e9999],"interval":60"#, #""values":["NaN"],"interval":60"#] {
        var log = AirMiniLog()
        try log.acceptChannels(accepted(3))
        let row = terminal(.leak, #"{"periodic":{"startTime":"2024-05-14T23:00:00Z",\#(fields)}}"#)
        #expect(throws: (any Error).self) { try log.receive(logged(3, row)) }
        #expect(!log.finished)
    }
    var log = AirMiniLog()
    try log.acceptChannels(accepted(3))
    for flag in ["2", #""true""#, #""false""#] {
        let row = terminal(.leak).replacingOccurrences(of: "true", with: flag)
        #expect(throws: AirMiniLog.Problem.invalid) { try log.receive(logged(3, row)) }
    }
    #expect(log.pending == [.usage, .leak])
}

@Test func airMiniMatchesCSRToTheSourceSessionAndPreservesCoincidentEvents() throws {
    let events = #"""
    {"events":[
     {"time":"2024-05-15T03:00:06.125Z","event":"CsrEnd","backdateSeconds":3.7},
     {"time":"2024-05-15T03:00:06.125Z","event":"CsrStart","backdateSeconds":700},
     {"time":"2024-05-15T03:00:06.125Z","event":"SpO2DesaturationEnd","backdateSeconds":45},
     {"time":"2024-05-15T03:00:06.125Z","event":"HypopneaEnd","durationSeconds":16},
     {"time":"2024-05-15T03:00:06.125Z","event":"ReraEnd"},
     {"time":"2024-05-15T03:00:06.125Z","event":"CentralApneaEnd"},
     {"time":"2024-05-15T03:00:06.125Z","event":"HypopneaEnd","durationSeconds":16},
     {"time":"2024-05-15T01:01:00Z","event":"CsrEnd","backdateSeconds":3800}]}
    """#
    var log = AirMiniLog()
    try log.acceptChannels(accepted(11, [.usage, .breathing]))
    try log.receive(logged(11, terminal(.breathing, events)))
    try log.receive(logged(11, terminal(.usage, usage)))
    let night = try #require(log.report(zone: .gmt).nights.first)
    let markers = try #require(night.timeline?.filter(\.kind.breathing))
    #expect(markers.count == 6 && night.ahi == 1)
    let start = night.intervals[1].start
    #expect(markers[0].kind == .csr && !markers[0].endOnly && markers[0].time == start)
    #expect(markers[1].kind == .csr && markers[1].endOnly && markers[1].time.timeIntervalSince(start) == 3.125)
    #expect(markers.dropFirst(2).allSatisfy { $0.time.timeIntervalSince(start) == 6.125 })
    #expect(markers.first { $0.kind == .hypopnea }?.seconds == 16)
}

@Test func airMiniNoonUsesLocalStartsAndDSTUsesElapsedTime() throws {
    let zone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let file = #"""
    {"UsageEvents-TherapyStatusEvent":[{"events":[
      {"event":"MaskOff","time":"2024-11-03T02:30:00-08:00"},
      {"event":"MaskOn","time":"2024-11-03T00:30:00-07:00"},
      {"event":"MaskOn","time":"2024-03-10T01:30:00-08:00"},
      {"event":"PowerOff","time":"2024-03-10T03:30:00-07:00"},
      {"event":"MaskOn","time":"2024-05-14T11:59:00-07:00"},
      {"event":"PowerOff","time":"2024-05-14T12:09:00-07:00"},
      {"event":"MaskOff","time":"2024-05-14T12:09:00-07:00"},
      {"event":"MaskOn","time":"2024-05-14T12:09:00-07:00"},
      {"event":"MaskOff","time":"2024-05-14T12:29:00-07:00"}]}]}
    """#
    let report = try AirMiniLog.read(Data(file.utf8), zone: zone)
    #expect(report.nights.map(\.minutes) == [60,10,20,180])
    #expect(report.nights.map(\.day.iso) == ["2024-03-09","2024-05-13","2024-05-14","2024-11-02"])
    #expect(report.nights[0].timeline?.last?.kind == .powerOff)
    #expect(report.nights[1].timeline?.last?.kind == .maskOff)
}

@Test func airMiniRereadWithRejectedSignalsPreservesSavedMeasurements() throws {
    var original = AirMiniLog()
    try original.acceptChannels(accepted(7, [.usage, .breathing, .leak]))
    try original.receive(logged(7, [terminal(.usage, usage), terminal(.breathing, breathing),
        terminal(.leak, #"{"periodic":{"startTime":"2024-05-14T23:00:00Z","interval":60,"values":[0.10]}}"#)
    ].joined(separator: ",")))
    let first = try original.report(zone: .gmt)
    var book = MachineLibrary()
    try book.add(first)
    var retry = AirMiniLog()
    try retry.acceptChannels(accepted(8, [.usage]))
    try retry.receive(logged(8, terminal(.usage, usage)))
    let result = try retry.report(zone: .gmt)
    #expect(result.nights.first?.ahi == nil && result.nights.first?.leak == nil)
    let preview = try book.preview(result)
    #expect(preview.unchanged == 1 && preview.machine.archive.nights == first.nights)
}

@Test func airMiniRejectedMalformedChannelsAndUnrelatedDataHaveNoEffect() throws {
    let stream = 9
    var log = AirMiniLog()
    try log.acceptChannels("""
    {"logStreamId":9,"dataIds":[{"dataId":"\(channel.usage.rawValue)","valid":1},
        {"dataId":"\(channel.leak.rawValue)","valid":0},{"dataId":"\(channel.breathing.rawValue)"}]}
    """)
    let bad = #"{"dataId":"\#(channel.leak.rawValue)","periodic":{"values":"not a minute series"},"complete":"false"}"#
    #expect(try !log.receive(logged(stream, bad)))
    #expect(try !log.receive(logged(102, #"{"dataId":"\#(channel.usage.rawValue)","events":false}"#)))
    try log.receive(logged(stream, [terminal(.usage, usage), terminal(.breathing)].joined(separator: ",")))
    let night = try #require(log.report(zone: .gmt).nights.first)
    #expect(night.ahi == nil && night.leak == nil && night.minutes == 120)
}

@Test func airMiniNearestRankOmitsOneHighOutlierFromTwentyAndKeepsZero() throws {
    let values = (["0.9", "0"] + Array(repeating: "0.2", count: 18)).joined(separator: ",")
    let readings = #"{"periodic":{"startTime":"2024-05-14T23:00:00Z","interval":60,"values":[\#(values)]}}"#
    var log = AirMiniLog()
    try log.acceptChannels(accepted(6, [.usage, .breathing, .leak]))
    try log.receive(logged(6, [terminal(.usage, usage), terminal(.breathing, #"{"events":[]}"#),
                                terminal(.leak, readings)].joined(separator: ",")))
    let night = try #require(log.report(zone: .gmt).nights.first)
    #expect(night.leak == 12 && night.ahi == 0)
    #expect(night.traces?.first?.points.first?.value == 54)
    #expect(night.traces?.first?.points[1].value == 0)
}
