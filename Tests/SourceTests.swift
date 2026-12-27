import Foundation
import Testing
@testable import TherapyCore

private func fixture() -> Archive {
    let day = Day("2026-01-01")!
    let t = day.value
    return Archive(source:"Fixture",created:t,zone:"GMT",nights:[
        Night(day:day,minutes:0),
        Night(day:day.advanced(1),minutes:90,score:90,ahi:0,apnea:0,hypopnea:0,leak:5,pairs:1,
              timeline:[Moment(kind:.therapyStart,time:t),Moment(kind:.therapyStop,time:t.addingTimeInterval(5400))],
              traces:[Trace(name:"Pressure",unit:"cmH₂O",points:[.init(time:t,value:8)])],
              metrics:[Reading(name:"Mean pulse",value:54,unit:"bpm")],provisional:true,totalLeak:true)
    ])
}

#if os(macOS)
@Test func macReportAndWidgetFoldersArePrivate() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let folder = root.appendingPathComponent("Therapy")
    try LocalFile.prepare(folder)
    let report = fixture()
    let file = folder.appendingPathComponent("report.json")
    try Transfer.backup(report).write(to: file, options: LocalFile.options())
    #expect(try Transfer.read(contentsOf: file) == report)
    let storage = ScoreStorage(directory: root.appendingPathComponent("Widget"))
    let snapshot = try #require(ScoreSnapshot(archive: report))
    try storage.save(snapshot)
    #expect(storage.load() == snapshot)
    for directory in [folder, storage.directory] {
        let attributes = try FileManager.default.attributesOfItem(atPath: directory.path)
        #expect(attributes[.posixPermissions] as? Int == 0o700)
    }
}
#endif

@Test func fileImportsUseTheSameValidationAsData() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("report.json")
    let report = fixture()
    try Transfer.backup(report).write(to: file)
    #expect(try Transfer.read(contentsOf: file) == report)
    try Data("invalid".utf8).write(to: file)
    #expect(throws: Transfer.Problem.self) { try Transfer.read(contentsOf: file) }
    #expect(throws: Transfer.Problem.self) { try Transfer.read(contentsOf: directory) }
    #expect(throws: Transfer.Problem.self) { try Transfer.read(contentsOf: URL(string: "https://example.org/report.json")!) }
}

@Test func completeBackupRoundTrip() throws {
    let data = fixture()
    let restored = try Transfer.read(Transfer.backup(data))
    #expect(restored == data)
    #expect(restored.nights.last?.intervals.count == 1)
    #expect(Trend.signal("Pressure","cmH₂O").average(restored.nights) == 8)
    #expect(Trend.available(in:restored.nights).contains(.reading("Mean pulse","bpm")))
}

@Test func rejectMalformedAndDuplicateNights() throws {
    var report = fixture()
    report.nights.append(report.nights[1])
    #expect(throws:Transfer.Problem.self) { try Transfer.read(Transfer.backup(report)) }
    report = fixture()
    report.nights[1].timeline?.reverse()
    #expect(throws:Transfer.Problem.self) { try Transfer.read(Transfer.backup(report)) }
    report = fixture()
    report.nights[1].score = 101
    #expect(throws:Transfer.Problem.self) { try Transfer.read(Transfer.backup(report)) }
    #expect(throws:Transfer.Problem.self) { try Transfer.read(Data(#"{"kind":"unrelated"}"#.utf8)) }
}

@Test func reviewerFixtureImportsAsAnIsolatedSevenNightHistory() throws {
    let path = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Examples/Review-Synthetic.csv")
    let report = try Transfer.read(Data(contentsOf: path), zone: .gmt)
    #expect(!report.isSample)
    #expect(report.nights.count == 7)
    let last = try #require(PersonalSnapshot(report)?.latest)
    #expect(last.minutes == 405)
    #expect(last.score == 98)
    #expect(last.source == .imported)
    #expect(!last.partial)
}

@Test func csvPreservesZeroAndLeakKind() throws {
    let report = fixture()
    let csv = Transfer.csv(report)
    let imported = try Transfer.read(csv)
    #expect(Transfer.csv(imported) == csv)
    #expect(imported.nights[0].ahi == nil)
    #expect(imported.nights[1].ahi == 0)
    #expect(imported.nights[1].totalLeak == true)
    #expect(imported.nights[1].provisional == true)
    #expect(imported.nights[1].timeline == nil)
    for edit in ["nan","-1","1e300","oops"] {
        let damaged = String(decoding:csv,as:UTF8.self).replacingOccurrences(of:",,5.0,",with:",," + edit + ",")
        #expect(throws:Transfer.Problem.self) { try Transfer.read(Data(damaged.utf8)) }
    }
}

@Test func microGroupsAtNoonAndDropsIncompleteSessions() throws {
    let t = try Date("2026-01-02T03:00:00Z",strategy:.iso8601)
    func event(_ m:Int, _ type:Int, _ value:Int = 0) -> TranscendLog.Event {
        .init(date:t.addingTimeInterval(Double(m)*60),type:type,value:value)
    }
    let reply = TranscendLog.encode([event(0,1),event(5,22,19),event(10,22,22),event(14,9),event(19,10),
                                     event(32,17,110),event(60,2),event(540,1),event(590,2),event(595,1)])
    let bundle = try JSONSerialization.data(withJSONObject:["kind":"transcend.capture","exchanges":[
        ["command":"R02","base64":reply.base64EncodedString(),"outcome":"complete"]]])
    let report = try Transfer.read(bundle,zone:.gmt)
    let older = String(decoding: bundle, as: UTF8.self).replacingOccurrences(of: "transcend.capture", with: "example.transcend.capture")
    #expect(try Transfer.read(Data(older.utf8), zone: .gmt).nights == report.nights)
    try #require(report.nights.count == 2)
    let n = report.nights[0]
    #expect(n.day.iso == "2026-01-01")
    #expect(n.minutes == 60 && n.ahi == 2 && n.leak == 22)
    #expect(n.score == 25 && n.totalLeak == true && n.scoreSource == .micro)
    #expect(n.sealPoints == nil && n.maskPoints == nil && n.pairs == nil)
    #expect(report.nights[1].score == 13) // 10/80, rounded up. No leak required.
    #expect(n.traces?.first?.points.count == 2)
    #expect(n.metrics?.contains { $0.name == "Maximum pressure" && $0.value == 11 } == true)
    #expect(report.nights[1].minutes == 50)
    #expect(throws:TranscendLog.Problem.self) { try TranscendLog.archive(reply:Data(reply.dropLast()),zone:.gmt) }
    #expect(throws:TranscendLog.Problem.self) { try TranscendLog.request(argument:"\r\n") }
}

@Test func dashboardServerBoundaries() throws {
    for url in ["https://cpap.local","https://example.com"] {
        _ = try HMS(url)
    }
    for url in ["http://192.168.0.4:8893","http://cpap.local","http://100.85.0.1:8893","http://example.com","file:///tmp/data","http://172.32.0.1","https://example.com/ingress/token",
                "https://user:pw@example.com","https://example.com?query=1","http://192.168.0.1.example.com"] {
        #expect(throws:HMS.Failure.self) { try HMS(url) }
    }
}

@Test func dashboardSummaryAndSignalGaps() throws {
    let row: HMS.Object = ["duration_seconds":"12600.0","sleep_day":"2026-01-01","ahi":"0.29","night_state":"live"]
    var night = try #require(HMS.summary(row))
    #expect(night.minutes == 210 && night.ahi == 0.29 && night.provisional == true)
    let detail = Data(#"[{"session_start":"2026-01-01 22:30:00","session_end":"2026-01-02 02:00:00","events":[{"event_type":"Obstructive","duration_seconds":"12.0","event_timestamp":"2026-01-01 23:15:00"}]}]"#.utf8)
    let signals = Data(#"{"timestamps":["2026-01-01 22:30:00","2026-01-01 22:31:00","2026-01-01 22:32:00"],"pressure_avg":["5.0",null,"5.5"],"flow_min":[-4,-3,-2]}"#.utf8)
    try HMS.enrich(&night,detail:detail,signals:signals,vitals:nil,zone:.gmt)
    #expect(night.intervals.first?.duration == 12600)
    #expect(night.timeline?[1].kind == .obstructiveApnea)
    #expect(night.timeline?[1].seconds == 12)
    #expect(night.traces?[0].segments.count == 2)
    #expect(night.traces?[1].average == -3)
    var ungraded = row
    ungraded["index_kind"] = "ungraded"
    #expect(HMS.summary(ungraded)?.ahi == nil)
}

@Test func alertsOnlyForObservedChanges() {
    var observer = SessionChanges()
    #expect(observer.observe(true) == nil)
    #expect(observer.observe(true) == nil)
    #expect(observer.observe(false) == false)
    #expect(observer.observe(nil) == nil)
    #expect(observer.observe(true) == nil)
    #expect(observer.observe(false) == false)
    #expect(observer.observe(true) == true)
}

@Test func liveSessionAndIndependentOximetry() throws {
    let live = try HMS.liveStatus(Data(#"{"session":{"current_pressure":"8","duration_hours":2,"ahi":"1.35"},"oximetry":{"active":true,"spo2":97,"hr":50}}"#.utf8))
    #expect(live.active && live.pressure == 8 && live.hours == 2)
    #expect(live.ahi == 1.35 && live.oxygen == 97 && live.pulse == 50)
    let idle = try HMS.liveStatus(Data(#"{"oximetry":{"active":true,"hr":55}}"#.utf8))
    #expect(!idle.active && idle.pulse == 55)
    #expect(throws:HMS.Failure.self) { try HMS.liveStatus(Data(#"{"message":"unavailable"}"#.utf8)) }
}

@Test func microMinutePrecisionGroupsRowsWithoutDroppingEvents() throws {
    let t = try Date("2026-01-02T03:00:00Z", strategy: .iso8601)
    let events = [(0,1), (60,10), (75,9), (90,10), (120,10), (3600,2)].map {
        TranscendLog.Event(date: t.addingTimeInterval(Double($0.0)), type: $0.1, value: 0)
    }
    let report = try TranscendLog.archive(reply: TranscendLog.encode(events), zone: .gmt)
    let night = try #require(report.nights.first)
    let timeline = try #require(night.timeline)
    let rows = Moment.rows(timeline)
    #expect(night.ahi == 4 && night.hypopnea == 3)
    #expect(timeline.count == 6)
    #expect(rows.map(\.count) == [1, 2, 1, 1, 1])
    #expect(rows[1].event.kind == .hypopnea && rows[2].event.kind == .apnea)
    #expect(Moment.rows([Moment(kind: .apnea, time: t, seconds: 10),
                         Moment(kind: .apnea, time: t, seconds: 12)]).count == 2)
}

@Test func microReconnectUsesLatestMachineAndOnlyReviewsChanges() throws {
    let t = try Date("2026-01-02T03:00:00Z", strategy: .iso8601)
    func report(_ count: Int) throws -> Archive {
        var events = [TranscendLog.Event]()
        for i in 0..<count {
            let start = t.addingTimeInterval(Double(i) * 86400)
            events.append(.init(date: start, type: 1, value: 0))
            events.append(.init(date: start.addingTimeInterval(3600), type: 2, value: 0))
        }
        return try TranscendLog.archive(reply: TranscendLog.encode(events), zone: .gmt)
    }
    var book = MachineLibrary()
    try book.add(report(1))
    let id = try #require(book.machines.first?.id)
    #expect(MissingReports(book).latestMicro == id)
    #expect(try book.microChanges(report(1), for: id) == false)
    #expect(try book.microChanges(report(2), for: id))
    #expect(MissingReports(MachineLibrary()).latestMicro == nil)
    var other = try report(2)
    other.source = "Other"
    other.device = "Other"
    other.nights.removeFirst()
    try book.add(other)
    #expect(MissingReports(book).latestMicro == nil)
    book.selected = id
    #expect(MissingReports(book).latestMicro == nil)
    book.selected = book.machines.last?.id
    try book.add(report(3))
    #expect(MissingReports(book).latestMicro == id)
}

@Test func microSyncChecksAfterALongDisconnectOrForegroundReturn() {
    let now = Date.now
    var sync = MicroSync()
    #expect(sync.shouldRead(at: now))
    sync.finished(at: now)
    sync.lostLink(at: now.addingTimeInterval(3))
    #expect(!sync.shouldRead(at: now.addingTimeInterval(5)))
    #expect(sync.shouldRead(at: now.addingTimeInterval(65)))
    sync.finished(at: now.addingTimeInterval(100))
    #expect(!sync.shouldRead(at: now.addingTimeInterval(105), foreground: true))
    #expect(sync.shouldRead(at: now.addingTimeInterval(165), foreground: true))
    #expect(!sync.shouldRead(at: now.addingTimeInterval(200)))
    #expect(sync.shouldRead(at: now.addingTimeInterval(1000)))
}

@Test func microAutoSaveOnlyExtendsTheRememberedHistory() throws {
    let start = try Date("2026-01-02T03:00:00Z", strategy: .iso8601)
    func read(_ ranges: [(Int, Int?)]) throws -> Archive {
        var events: [TranscendLog.Event] = []
        for (from, to) in ranges {
            events.append(.init(date: start.addingTimeInterval(Double(from * 60)), type: 1, value: 0))
            if let to { events.append(.init(date: start.addingTimeInterval(Double(to * 60)), type: 2, value: 0)) }
        }
        return try TranscendLog.archive(reply: TranscendLog.encode(events), zone: .gmt)
    }
    let initial = try read([(0, 60)])
    var book = MachineLibrary()
    try book.add(initial)
    try book.add(initial, newProfile: true)
    let id = book.machines[0].id
    book.selected = book.machines[1].id
    #expect(try book.microUpdate(initial, for: id) == nil)
    #expect(try book.microUpdate(read([(0, 60), (70, nil)]), for: id) == nil)
    #expect(try book.microUpdate(read([(70, 150)]), for: id) == nil)
    let second = try read([(0, 60), (70, 90)])
    let plan = try #require(try book.microUpdate(second, for: id))
    #expect(plan.added == 0 && plan.updated == 1)
    #expect(plan.machine.archive.nights.first?.minutes == 80)
    #expect(plan.book.selected == book.selected)
    #expect(plan.book.machines[1] == book.machines[1])
    #expect(try plan.book.microUpdate(second, for: id) == nil)
    let next = try read([(1440, 1500)])
    let target = MicroSync.Target(machine: id, device: UUID())
    let pending = MicroSync.Pending(target: target, report: next, notified: false)
    let restored = try JSONDecoder().decode(MicroSync.Pending.self, from: JSONEncoder().encode(pending))
    #expect(restored.target == target && !restored.notified)
    let saved = try #require(try plan.book.microUpdate(restored.report, for: restored.target.machine))
    #expect(saved.added == 1 && saved.machine.archive.nights.count == 2)
    #expect(try saved.book.microUpdate(second, for: id) == nil)
    #expect(throws: Transfer.Problem.self) { try book.microUpdate(next, for: UUID()) }
    var incomplete = next
    incomplete.incomplete = true
    #expect(throws: Transfer.Problem.self) { try book.microUpdate(incomplete, for: id) }
    var wrongZone = next
    wrongZone.zone = "America/New_York"
    #expect(throws: Transfer.Problem.self) { try book.microUpdate(wrongZone, for: id) }
}
