import Foundation
import CryptoKit
import Testing
@testable import TherapyCore

private let day = Day("2026-06-14")!
private let config = Data(#"{"dev":{"devid":"0x92","extwdev":"3","sn":"00000042","fwversion":"3.10"}}"#.utf8)
private let stats = Data(#"{"version":"1.0","days":[{"day":{"5":1781485200,"6":120,"16":4,"38":2,"41":2,"42":31}}]}"#.utf8)
private let bundle = Data(#"{"statistics":"{\"version\":\"1.1\",\"days\":[{\"day\":{\"5\":1781485200,\"6\":120,\"16\":80,\"42\":45,\"10\":[0]}}]}"}"#.utf8)
private let radio = try! Prisma.Device(["devid":146,"extwdev":3,"sn":42])

@Test func prismaJournalFixtures() throws {
    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Fixtures/prisma-journal-cases.json")
    let cases = try #require(Prisma.json(Data(contentsOf: file))["cases"] as? [Prisma.Object])
    #expect(cases.count == 6)
    for sample in cases {
        let input = try JSONSerialization.data(withJSONObject: sample["psstat"]!)
        let expected = try #require(sample["journalRow"] as? Prisma.Object)
        for zone in ["America/Los_Angeles","Pacific/Auckland","GMT"] {
            let report = try Transfer.read(input, zone: TimeZone(identifier: zone)!)
            let night = try #require(report.nights.first)
            #expect(report.device == expected["model"] as? String)
            #expect(night.minutes == expected["minutes"] as? Int)
            #expect(night.day.iso == expected["therapyDay"] as? String)
            #expect(night.leak == nil && night.ahi == nil && night.score == nil)
            for (column,key) in [(0,"oAHI"),(1,"cAHI"),(2,"highPressureRate"),(5,"p90_hPa"),(6,"highLeakPercent"),(7,"recoverMinutes")] {
                let value = try #require(expected[key] as? Double)
                let actual = night.metrics?.first { $0.name == Prisma.columns[column].1 }?.value
                #expect(actual == (night.minutes < 3 || value < 0 ? nil : value))
            }
            #expect(try Transfer.read(Transfer.backup(report)) == report)
            #expect(try Transfer.read(Transfer.csv(report)).nights.first?.metrics == night.metrics)
        }
    }
}

@Test func prismaInvalidMissingAndRepeated() throws {
    for raw in ["", "null", #"{"days":[]}"#, #"{"days":[{"5":true,"6":100}]}"#,
                #"{"dev":{"devid":200},"days":[{"5":1781485200,"6":1}]}"#, #"{"days":[{"5":1781485200,"6":-1}]}"#] {
        #expect(throws: Error.self) { try Prisma.decode(Data(raw.utf8),config:config) }
    }
    let raw = Data(#"{"days":[{},{"5":1781485200,"6":10},{"5":1781485200,"6":100,"41":0,"21":[0],"10":[2],"42":-1}]}"#.utf8)
    let a = try Prisma.decode(raw,config:config)
    #expect(a.incomplete && a.nights.count == 1 && a.nights[0].minutes == 100)
    #expect(a.nights[0].metrics == [Reading(name:"High-pressure events",value:0,unit:"/h")])
    #expect(throws: Error.self) { try Prisma.decode(stats,paired:radio) }
    let b = try Prisma.decode(bundle + Data([0,0]),paired:radio)
    #expect(b.nights[0].metrics == nil && b.nights[0].prisma?.radioVersion == "1.1")
    #expect(throws: Error.self) { try Prisma.decode(bundle,config:config,paired:Prisma.Device(["devid":145,"extwdev":3])) }
}

private func recording(_ time: String, relative: Bool = true) -> Data {
    var data = Data(repeating: 32, count: 1280)
    func set(_ offset: Int, _ value: String) { data.replaceSubrange(offset..<(offset+value.utf8.count), with: value.utf8) }
    set(0,"0"); set(168,"15.06.26"); set(176,time); set(184,"1280"); set(236,"-1"); set(244,"1"); set(252,"4")
    let names = ["RespFlow","Pressure","PressureMeasured","LeakFlowBreath"]
    for i in names.indices {
        func field(_ column: Int, _ value: String, _ size: Int = 8) { set(256+column*4+i*size,value) }
        field(0,names[i],16)
        field(96,["l/min","hPa","Pa","L/min"][i])
        field(104,i == 0 ? (relative ? "-32768" : "-128") : "0")
        field(112,[relative ? "32767" : "128","25.5","2550","255"][i])
        field(120,i == 0 ? "-32768" : "0"); field(128,i == 0 ? "32767" : "255")
        field(216,["5","2","1","1"][i]); field(224,i == 0 ? "#2" : "#1",32)
    }
    for _ in 0..<60 { data += [254,255,2,0,3,0,4,0,5,0,80,100,120,3] }
    return data
}

@Test func prismaSessionsZIPAndReimport() throws {
    let xml = Data(#"<Events><RespEvent RespEventID="101" EndTime="125" Duration="100"/><RespEvent RespEventID="121" EndTime="450" Duration="110"/><RespEvent RespEventID="261"/></Events>"#.utf8)
    let root = "0000000042/20260614/0002/"
    let files = ["config.pscfg":config,"statistic.psstat":stats,root+"signal_001.wmedf":recording("01.00.00"),
                 root+"event_001.xml":xml, root+"signal_002.wmedf":recording("02.00.00"),root+"event_002.xml":xml,
                 "therapy/signals/20260614/signal_000003.wmedf":recording("03.00.00"),"therapy/events/20260614/event_000003.xml":xml]
    let zone = TimeZone(identifier:"Europe/Berlin")!
    let zip = storedZip(files.map { ($0.key,$0.value) })
    let extracted = try MyAirAccount.tables(zip,prisma:day)
    let card = try PrismaCard.decode(extracted, zone:zone, through:day)
    let n = card.nights[0]
    #expect(n.minutes == 120 && n.day == day && n.intervals.count == 3)
    #expect(n.airflow?.first?.hz == 5 && n.airflow?.first?.value(0) == -2 && n.airflow?.first?.relative == true)
    #expect(n.timeline?[1].time.timeIntervalSince(n.intervals[0].start) == 2.5)
    #expect(n.timeline?[1].seconds == 10)
    #expect(n.metrics?.last?.value == 60 && n.ahi == nil)
    #expect(n.traces?.map(\.average) == [3,12,9])
    let wireless = try Prisma.decode(bundle,paired:radio,zone:zone)
    for pair in [[card,wireless],[wireless,card]] {
        var book = MachineLibrary()
        for report in pair { try book.add(report) }
        let merged = try #require(book.machines.first?.archive)
        #expect(book.machines.count == 1 && merged.nights.count == 1)
        #expect(merged.nights.first?.airflow == n.airflow && merged.nights.first?.metrics == n.metrics)
        #expect(try book.preview(wireless).unchanged == 1)
        #expect(try NearbyReport.merge(pair[0],pair[1]).nights == merged.nights)
        #expect(try Transfer.read(Transfer.backup(merged)) == merged)
    }
    var incomplete = files
    incomplete[root+"event_001.xml"] = nil
    let partial = try PrismaCard.decode(incomplete, zone:zone, through:day)
    #expect(partial.nights[0].metrics?.contains { $0.name == "Recorded event index" } == false)
}

@Test func prismaRejectsMalformedRecordings() throws {
    let data = recording("01.00.00",relative:false)
    let file = try PrismaRecording(data,zone:.gmt)
    #expect(file.flow?.relative == false)
    for offset in [0,168,252,1153] {
        var corrupt = data
        corrupt[offset] = 120
        #expect(throws: Error.self) { try PrismaRecording(corrupt,zone:.gmt) }
    }
    #expect(throws: Error.self) { try PrismaRecording(data.dropLast(),zone:.gmt) }
    for text in ["<Events>",#"<RespEvent RespEventID="101" EndTime="1" Duration="100"/>"#, "<!DOCTYPE events><events/>"] {
        #expect(throws: Error.self) { var copy = file; try copy.readEvents(Data(text.utf8)) }
    }
}

private func bytes(_ body: Data) -> Data {
    let packet = PrismaSession.word(UInt32(body.count+12)) + Data([1,0,0,0]) + body
    return packet + PrismaSession.word(PrismaSession.crc(packet))
}
private func message(_ id: UInt32, _ name: String, _ text: String = "") -> Data {
    bytes(Data("|\(text.utf8.count)|2.8|\(id)|\(name)|\(text)|".utf8))
}

private func drain(_ link: inout PrismaSession) throws -> [String] {
    try link.acceptCredits(Data([40]))
    var wire = Data(), names = [String]()
    while let chunk = link.packet(limit:20) { wire += chunk }
    while !wire.isEmpty {
        let n = wire.prefix(4).reduce(0) { ($0 << 8) + Int($1) }
        let packet = Data(wire.prefix(n))
        let size = Int(packet[7])
        let body = packet[8..<(n-4-size)]
        let name = String(decoding:body.split(separator:124,maxSplits:4)[3],as:UTF8.self)
        #expect(PrismaSession.Request(rawValue:name) != nil)
        if name.hasSuffix("_get") {
            let sig = try P256.Signing.ECDSASignature(derRepresentation:packet[(n-size-4)..<(n-4)])
            #expect(link.key.publicKey.isValidSignature(sig,for:body))
        } else { #expect(size == 0) }
        names.append(name)
        wire.removeFirst(n)
    }
    return names
}

@Test func prismaPairLiveStopAndIncrementalRead() throws {
    #expect(PrismaSession.crc(Data("123456789".utf8)) == 0xcbf43926)
    var link = PrismaSession(key:.init(),since:day)
    #expect(link.grant() == Data([40]))
    let greeting = message(1,"app_passkey_get","true")
    for byte in greeting { try link.receive(Data([byte])) }
    #expect(link.phase == .code && link.packet(limit:20) == nil)
    #expect(throws: Error.self) { try link.confirm("123") }
    try link.confirm("0123")
    #expect(try drain(&link) == ["ack","app_passkey_set"])
    try link.receive(message(0,"ack") + message(2,"ack"))
    #expect(try drain(&link) == ["app_public_key_set","device_ident_get"])
    try link.receive(message(4,"device_ident_set","DT,146;EDT,3;DSN,00000042"))
    #expect(try drain(&link) == ["ack","lockstate_get","therapy_get"])
    try link.receive(message(6,"lockstate_set","locked") + message(8,"therapy_set","therapy"))
    try link.receive(message(5,"onlinevalues_set","ML,2;BF,14;P,1212;LFM,23"))
    #expect(link.live.pressure == 12.12 && link.live.leak == 23 && link.live.mask == 2 && link.live.frequency == 14)
    try link.receive(message(10,"statistic_durations_set","120,123456"))
    #expect(link.today == 120 && link.lifetime == 123456)
    try link.receive(message(7,"therapy_set","idle"))
    #expect(link.download == nil)
    try link.receive(message(9,"lockstate_set","unlocked"))
    #expect(link.download == 12)
    #expect(try drain(&link).filter { $0 == "sd2cloud_get" }.count == 1)
    try link.receive(message(12,"nack"))
    #expect(link.download == 14)
    try link.receive(bytes(Data("|\(bundle.count)|2.8|14|sd2cloud_set|".utf8) + bundle.prefix(40)))
    try link.receive(message(11,"therapy_set","idle"))
    #expect(link.report == nil)
    try link.receive(bytes(bundle.dropFirst(40) + Data([124])))
    #expect(link.report?.nights.first?.day == day && link.download == nil)
}

@Test func prismaReconnectAndCorruption() throws {
    let key = P256.Signing.PrivateKey()
    var link = PrismaSession(key:key,expectedID:radio.id)
    #expect(throws: Error.self) { try link.receive(message(1,"app_passkey_get","true")) }
    link = PrismaSession(key:key,expectedID:radio.id)
    try link.receive(message(1,"app_passkey_get","false")+message(0,"ack"))
    try link.receive(message(2,"device_ident_set","DT,146;EDT,3;DSN,42"))
    try link.receive(message(4,"lockstate_set","unlocked")+message(6,"therapy_set","idle"))
    #expect(link.download == 8)
    var bad = message(8,"sd2cloud_set","invalid")
    bad[12] ^= 1
    #expect(throws: Error.self) { try link.receive(bad) }
    #expect(link.report == nil)
    #expect(throws: Error.self) { try link.receive(bytes(Data("orphan".utf8))) }
    #expect(throws: Error.self) { try link.receive(Data([255,255,255,255])) }
}

@Test func prismaDisjointCardCopiesAndSurfaces() throws {
    func part(_ time: String) throws -> Archive {
        var file = recording(time)
        file[0] = 49
        let files = ["config.pscfg":config, "42/20260614/0002/signal_001.wmedf":file,
                     "42/20260614/0002/event_001.xml":Data(#"<Events><RespEvent RespEventID="112" EndTime="301" Duration="100"/></Events>"#.utf8)]
        return try PrismaCard.decode(files,zone:.gmt,through:day)
    }
    let a = try part("01.00.00"), b = try part("02.00.00")
    var book = MachineLibrary()
    try book.add(a)
    try book.add(b)
    let merged = try #require(book.current)
    #expect(merged.nights.count == 1 && merged.nights[0].minutes == 2)
    #expect(merged.nights[0].intervals.count == 2 && merged.nights[0].airflow?.count == 2)
    #expect(merged.nights[0].metrics?.last?.value == 60)
    #expect(try book.preview(a).unchanged == 1)
    #expect(PersonalSnapshot(merged)?.latest.minutes == 2)
    let event = try #require(HomeEvent(archive:merged,fields:Set(HomeMetric.allCases)))
    #expect(event.usage_minutes == 2 && event.ahi == nil && event.leak_l_min == nil && event.score == nil)
    #expect(book.machines.first?.modelType == "prisma")
    #expect(merged.latestForAlert?.minutes == 2)
    let rich = try Prisma.decode(stats,config:config,zone:.gmt)
    try book.add(rich)
    #expect(book.current?.nights[0].minutes == 120 && book.current?.nights[0].airflow?.count == 2)
    let stranger = try Prisma.Device(["devid":146,"extwdev":3,"sn":43])
    try book.add(Prisma.decode(bundle,paired:stranger,zone:.gmt))
    #expect(book.machines.count == 2)
}

@Test func prismaFolderAndSingleFile() throws {
    let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
    defer { try? FileManager.default.removeItem(at:dir) }
    let file = dir.appending(path:"statistic.psstat")
    var json = try Prisma.json(stats)
    json["dev"] = try Prisma.json(config)["dev"]
    let input = try JSONSerialization.data(withJSONObject:json)
    try input.write(to:file)
    let zipped = storedZip([("copy/statistic.psstat",input)])
    let reference = try PrismaCard.read(file,zone:.gmt,through:day)
    #expect(try PrismaCard.read(dir,zone:.gmt,through:day).nights == reference.nights)
    #expect(try Transfer.read(zipped,zone:.gmt).nights == reference.nights)
    var corrupt = zipped
    corrupt[60] ^= 1
    #expect(throws: Error.self) { try Transfer.read(corrupt) }
    var invalid = reference
    invalid.nights[0].score = 100
    #expect(throws: Error.self) { try Transfer.validated(invalid) }
    let fallback = Data(#"{"statistics":{"days":[{"5":1781485200,"47":864}]}}"#.utf8)
    #expect(throws: Error.self) { try Prisma.decode(fallback,paired:radio) }
}

@Test func prismaInterruptedDownloadAndWrongDevice() throws {
    let key = P256.Signing.PrivateKey()
    func reconnect() throws -> PrismaSession {
        var link = PrismaSession(key:key,expectedID:radio.id,since:day)
        try link.receive(message(3,"app_passkey_get","false")+message(0,"ack"))
        return link
    }
    var first = try reconnect()
    #expect(throws: Error.self) { try first.receive(message(2,"device_ident_set","DT,146;EDT,3;DSN,43")) }
    var second = try reconnect()
    let start = message(2,"device_ident_set","DT,146;EDT,3;DSN,42") + message(4,"lockstate_set","unlocked") + message(6,"therapy_set","idle")
    try second.receive(start)
    try second.receive(bytes(Data("|200|2.8|8|sd2cloud_set|partial".utf8)))
    #expect(second.report == nil)
    var third = try reconnect()
    try third.receive(start)
    try third.acceptCredits(Data([60]))
    var sent = Data()
    while let chunk = third.packet(limit:20) { sent += chunk }
    #expect(sent.range(of:Data("|sd2cloud_get|20260613|".utf8)) != nil)
    try third.receive(message(8,"sd2cloud_set",String(decoding:bundle,as:UTF8.self)))
    #expect(third.takeReport()?.nights.first?.minutes == 120)
    #expect(third.takeReport() == nil)
    var wrong = PrismaSession(key:key)
    try wrong.receive(message(1,"app_passkey_get","true"))
    try wrong.confirm("5678")
    #expect(throws: Error.self) { try wrong.receive(message(0,"nack")) }
}

@Test func prismaMatchingAndUpdatedUsageAcrossTimeZones() throws {
    for (id,label) in [(145,"SOFT"),(273,"SOFT"),(146,"SMART"),(274,"SMART")] {
        for (variant,suffix) in [(0,""),(2," plus"),(3," max")] {
            let model = try Prisma.Device(["devid":id,"extwdev":variant])
            #expect(model.name == "prisma " + label + suffix)
            #expect(model.wireless == (variant != 0))
        }
    }
    let folder = ["statistic.psstat":stats, "config.pscfg":config,
                  "42/20260614/0001/signal_001.wmedf":recording("01.00.00")]
    let local = try PrismaCard.decode(folder,zone:.gmt,through:day)
    let increment = Data(#"{"statistics":{"days":[{"5":1781485200,"6":160}]}}"#.utf8)
    let visitor = try Prisma.decode(increment,paired:radio,zone:TimeZone(identifier:"Pacific/Auckland")!)
    var book = MachineLibrary()
    try book.add(local)
    let plan = try book.preview(visitor)
    #expect(plan.updated == 1 && plan.book.machines.count == 1)
    let result = try #require(plan.machine.archive.nights.first)
    #expect(result.minutes == 160 && result.prisma?.cardMinutes == 120)
    #expect(result.metrics == local.nights.first?.metrics)
    #expect(result.day == day && result.airflow == local.nights.first?.airflow)
    #expect(plan.machine.archive.zone == local.zone)
    #expect(try plan.book.preview(visitor).unchanged == 1)
}

@Test func prismaStatisticsBoundaries() throws {
    let input = Data(#"{"days":[{"day":"{\"5\":1781485200,\"6\":60,\"16\":0,\"38\":0,\"41\":1,\"42\":0,\"cfg\":\"{\\\"cfg\\\":{\\\"6\\\":2,\\\"9\\\":500,\\\"10\\\":1400}}\"}"}]}"#.utf8)
    let report = try Prisma.decode(input,config:config)
    let n = report.nights[0]
    #expect(ReportColumn.obstructive.value(n) == 0 && ReportColumn.central.value(n) == 0)
    #expect(ReportColumn.p90.value(n) == nil && ReportColumn.highLeak.value(n) == nil)
    #expect(Trend.reading("Minimum setting","hPa").value(n) == 5)
    #expect(Trend.reading("Maximum setting","hPa").value(n) == 14)
    #expect(Trend.reading("High-pressure events","/h").value(n) == 1)
    #expect(ReportColumn.recover.value(n) == 0)
    let unsupported = Data(#"{"dev":{"devid":146},"days":[{"5":1781485200,"6":60,"17":5,"38":7,"41":8}]}"#.utf8)
    #expect(try Prisma.decode(unsupported).nights[0].metrics == nil)
}

@Test func prismaTypedEventTimeline() throws {
    var sample = try PrismaRecording(recording("04.15.30"),zone:.gmt)
    let ids = [101,102,111,112,121,131,151,161,171,181,330,1,141,231,1230]
    let rows = ids.enumerated().map { i,id in
        "<RespEvent RespEventID=\"\(id)\" EndTime=\"\(20+i*10)\" Duration=\"10\"/>"
    }
    try sample.readEvents(Data(("<Events>" + rows.joined() + "</Events>").utf8))
    let events = try #require(sample.events)
    #expect(events.map(\.kind) == [.obstructiveApnea,.centralApnea,.hypopnea,.hypopnea,.rera,.snore,.flowLimit,.largeLeak,.periodic,.csr,.largeLeak])
    #expect(events.allSatisfy { $0.seconds == 1 })
    #expect(events[0].time.timeIntervalSince(sample.span.start) == 1)
}

@Test func prismaOutboundReadOnlyAndCreditBudget() throws {
    let operations = Set(PrismaSession.Request.allCases.map(\.rawValue))
    #expect(operations == ["ack","app_passkey_set","app_public_key_set","device_ident_get","therapy_get",
                           "lockstate_get","statistic_durations_get","sd2cloud_get"])
    var link = PrismaSession(key:.init())
    #expect(link.grant() == Data([40]))
    for i: UInt32 in 0..<20 { try link.receive(message(i*2+1,"notice","x")) }
    #expect(link.grant() == Data([40]))
    #expect(link.packet(limit:20) == nil)
    try link.acceptCredits(Data([1]))
    #expect(link.packet(limit:20)?.count == 20)
    #expect(link.packet(limit:20) == nil)
    #expect(throws: Error.self) { try link.acceptCredits(Data([1,1])) }
}
