import Foundation
import Testing
@testable import TherapyCore

private let summary = """
Sleep therapy report
Patient: OMIT-ME
Dec 2, 2025 – Dec 31, 2025 (within 30 days)
Average usage 6 hours 0 minutes 29/30 (97%) Leak 95th % 8.4 L/min 29/30 (97%)
Average AHI 1.5 events per hour
Usage hours
Events per hour (AHI)
Oct 3, 2025 - Dec 31, 2025 (within 90 days)
Average usage 6 hours 0 minutes 89/90 (99%) Leak 95th % 7 L/min 89/90 (99%)
Average AHI 1.45 events per hour
Jan 1, 2025 - Dec 31, 2025 (within 365 days)
Average usage 6 hours 0 minutes 364/365 (99%) Leak 95th % 7.5 L/min 364/365 (99%)
Average AHI 1.6 events per hour
"""

private func chart(_ days: Int, events: Bool = false) -> MyAirPDF.Chart {
    let ticks: [Double] = events ? [1, 2, 4, 10, 20, 40].map { 65 * log1p($0) / log(101) }
                                : (0...6).map { Double($0) * 10.84 }
    let height = events ? 65 * log1p(1.5) / log(101) : 32.5
    let marks = (0..<days).map { day in
        let x = (19 + (Double(day) + 0.5) * 522 / Double(days)).rounded()
        return MyAirPDF.Mark(x: x, height: day == days - 2 ? nil : height)
    }
    return MyAirPDF.Chart(ticks: ticks, marks: marks)
}

private var charts: [MyAirPDF.Chart] { [chart(30), chart(30, events: true), chart(90), chart(365)] }

@Test func myAirPDFPreservesDailyEstimatesAndPrintedSummaries() throws {
    let periods = try MyAirPDF.summaries(summary)
    #expect(periods.map(\.days) == [30, 90, 365])
    #expect(periods.map(\.leak) == [8.4, 7, 7.5])
    #expect(periods.map(\.ahi) == [1.5, 1.45, 1.6])
    let report = try MyAirPDF.makeArchive(periods, charts: charts, zone: .gmt)
    #expect(report.nights.count == 364)
    #expect(report.nights.first?.day.iso == "2025-01-01")
    #expect(report.nights.last?.day.iso == "2025-12-31")
    #expect(report.nights.dropLast().last?.day.iso == "2025-12-29")
    #expect(report.nights.allSatisfy { $0.minutes == 360 && $0.score == nil && $0.leak == nil && $0.readingScope == .pdfChart })
    #expect(report.nights.compactMap(\.ahi).count == 29)
    #expect(report.nights.first { $0.ahi != nil }?.day.iso == "2025-12-02")
    #expect(report.nights.last?.ahi == 1.5)
    #expect(HomeEvent(archive: report, fields: [.usage]) == nil)
    let backup = try Transfer.backup(report)
    #expect(!String(decoding: backup, as: UTF8.self).contains("OMIT-ME"))
    #expect(try Transfer.read(backup) == report)
    let csv = try Transfer.read(Transfer.csv(report))
    #expect(csv.nights.last?.readingScope == .pdfChart)
    #expect(csv.nights.first?.ahi == nil)
    #expect(csv.nights.last?.ahi == 1.5)
}

@Test func myAirPDFRejectsInconsistentChartsAndUnsupportedLayouts() throws {
    #expect(throws: MyAirPDF.Problem.self) { try MyAirPDF.summaries("Sleep therapy report") }
    #expect(throws: MyAirPDF.Problem.self) { try MyAirPDF.summaries(summary.replacingOccurrences(of: "Oct 3", with: "Oct 8")) }
    let periods = try MyAirPDF.summaries(summary)
    var missing = charts
    missing[0].marks.removeLast()
    #expect(throws: MyAirPDF.Problem.self) { try MyAirPDF.makeArchive(periods, charts: missing, zone: .gmt) }
    var mismatch = charts
    mismatch[2].marks.swapAt(88, 89)
    mismatch[2].marks[88] = .init(x: mismatch[2].marks[88].x, height: nil)
    #expect(throws: MyAirPDF.Problem.self) { try MyAirPDF.makeArchive(periods, charts: mismatch, zone: .gmt) }
    var scale = charts
    scale[1].ticks[0] += 1
    #expect(throws: MyAirPDF.Problem.self) { try MyAirPDF.makeArchive(periods, charts: scale, zone: .gmt) }
    let wrong = try MyAirPDF.summaries(summary.replacingOccurrences(of: "1.5 events", with: "2.5 events"))
    #expect(throws: MyAirPDF.Problem.self) { try MyAirPDF.makeArchive(wrong, charts: charts, zone: .gmt) }
}

@Test func myAirPDFOverlapsKeepKnownRatesAndPreferMachineData() throws {
    var pdf = try MyAirPDF.makeArchive(MyAirPDF.summaries(summary), charts: charts, zone: .gmt)
    var library = MachineLibrary()
    try library.add(pdf)
    pdf.nights[pdf.nights.count - 1].ahi = nil
    try library.add(pdf)
    #expect(library.current?.nights.last?.ahi == 1.5)
    let day = try #require(pdf.nights.last?.day)
    try library.add(Archive(source: "Machine", created: day.value, zone: pdf.zone, nights: [Night(day: day, minutes: 355, ahi: 1)]))
    #expect(library.current?.nights.last?.minutes == 355)
    #expect(library.current?.nights.last?.ahi == 1)
    #expect(library.current?.nights.last?.readingScope == nil)
}
