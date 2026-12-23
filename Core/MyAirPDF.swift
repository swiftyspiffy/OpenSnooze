import Foundation
#if canImport(PDFKit)
import PDFKit
#endif

/// The English, single-page sleep therapy report. Never retain the page, its
/// text, the identity block or the machine's serial number.
enum MyAirPDF {
    static let source = "myAir PDF"
    enum Problem: LocalizedError {
        case format, chart
        var errorDescription: String? {
            switch self {
            case .format: String(localized: "Choose the original English Sleep therapy report PDF from the myAir website. Scans, locked files and other layouts aren’t supported.")
            case .chart: String(localized: "We couldn’t match the daily charts to this report’s totals. Nothing was added. Try a new PDF from myAir.")
            }
        }
    }

    static func read(_ file: Data, zone: TimeZone) throws -> Archive {
        guard file.count <= MyAirImport.byteLimit else { throw MyAirImport.Problem.tooLarge }
        #if canImport(PDFKit)
        guard let document = PDFDocument(data: file), document.pageCount == 1, !document.isLocked,
              let page = document.page(at: 0), let ref = page.pageRef, let text = page.string else { throw Problem.format }
        let periods = try summaries(text)
        let charts = try ChartMarks.read(ref)
        return try makeArchive(periods, charts: charts, zone: zone)
        #else
        throw Problem.format
        #endif
    }

    static func summaries(_ text: String) throws -> [TherapyPeriod] {
        guard text.utf8.count <= 64_000 else { throw Problem.format }
        let flat = text.filter { !$0.isWhitespace }.replacingOccurrences(of: "–", with: "-")
        guard flat.contains("Sleeptherapyreport"), flat.contains("Eventsperhour(AHI)") else { throw Problem.format }
        func matches(_ pattern: String, in input: String) throws -> [[String]] {
            let re = try NSRegularExpression(pattern: pattern)
            let input = input as NSString
            return re.matches(in: input as String, range: NSRange(location: 0, length: input.length)).map { match in
                (1..<match.numberOfRanges).map { input.substring(with: match.range(at: $0)) }
            }
        }
        let dates = try matches(#"([A-Za-z]{3}\d{1,2},\d{4})-([A-Za-z]{3}\d{1,2},\d{4})\(within(\d{2,3})days\)"#, in: flat)
        let usage = try matches(#"(\d{1,2})hours?(\d{1,2})minutes?"#, in: flat)
        let leaks = try matches(#"(\d{1,3}(?:\.\d{1,2})?)L/min"#, in: flat)
        let rates = try matches(#"(?<![\d.])(\d{1,3}(?:\.\d{1,2})?)\s*events per hour\b"#, in: text)
        let counts = try matches(#"(\d{1,3})/(30|90|365)\("#, in: flat)
        guard dates.count == 3, usage.count == 3, rates.count == 3, leaks.count == 3, counts.count == 6 else { throw Problem.format }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Day.calendar
        formatter.timeZone = .gmt
        formatter.dateFormat = "MMMd,yyyy"
        let periods = try [30, 90, 365].enumerated().map { i, days in
            guard Int(dates[i][2]) == days, let start = formatter.date(from: dates[i][0]),
                  let end = formatter.date(from: dates[i][1]),
                  Day(local: start, zone: .gmt).advanced(days - 1) == Day(local: end, zone: .gmt),
                  let h = Int(usage[i][0]), let m = Int(usage[i][1]), m < 60, h <= 24,
                  let ahi = Double(rates[i][0]), let leak = Double(leaks[i][0]),
                  Int(counts[i*2][1]) == days, Int(counts[i*2+1][1]) == days,
                  let four = Int(counts[i*2][0]), let six = Int(counts[i*2+1][0]), six <= four, four <= days
            else { throw Problem.format }
            return TherapyPeriod(days: days, end: Day(local: end, zone: .gmt), minutes: h*60+m,
                                 ahi: ahi, leak: leak, fourHours: four, sixHours: six)
        }
        guard periods.allSatisfy({ $0.end == periods[0].end }) else { throw Problem.format }
        return periods
    }

    /// Local chart coordinates, before the PDF's page translations and vertical flip.
    /// A dot takes up a date slot even when the day has no reading.
    struct Mark {
        let x: Double
        let height: Double?
    }
    struct Chart {
        var ticks = [Double]()
        var marks = [Mark]()

        func values(days: Int, events: Bool) throws -> [Double?] {
            // Verify all scale ticks and all date positions before interpreting a bar.
            let reference: [Double] = events ? [1, 2, 4, 10, 20, 40].map { 65 * log1p($0) / log(101) }
                                             : (0...6).map { Double($0) * 10.84 }
            guard ticks.count == reference.count, zip(ticks.sorted(), reference).allSatisfy({ abs($0 - $1) < 0.06 }),
                  marks.count == days else { throw Problem.chart }
            return try marks.sorted { $0.x < $1.x }.enumerated().map { index, mark in
                let expected = 19 + (Double(index) + 0.5) * 522 / Double(days)
                guard abs(mark.x - expected) <= 0.51 else { throw Problem.chart }
                guard let height = mark.height else { return nil }
                guard (0...65).contains(height) else { throw Problem.chart }
                // The usage axis is linear from 0 to 12 hours. The AHI axis is
                // logarithmic from 0 to 100. Reject heights off the report's precision grid.
                let value = events ? expm1(height * log(101) / 65) : height * 720 / 65
                let rounded = events ? (value * 10).rounded() / 10 : value.rounded()
                guard abs(rounded - value) <= (events ? 0.04 : 0.01) else { throw Problem.chart }
                return rounded
            }
        }
    }

    static func makeArchive(_ periods: [TherapyPeriod], charts: [Chart], zone: TimeZone) throws -> Archive {
        guard charts.count == 4, periods.map(\.days) == [30,90,365], let last = periods.last else { throw Problem.chart }
        let rates = try charts[1].values(days: 30, events: true)
        let available = rates.compactMap { $0 }
        guard !available.isEmpty,
              abs(available.reduce(0,+) / Double(available.count) - periods[0].ahi) <= 0.006 else { throw Problem.chart }
        var minutes = [Double?]()
        for (period, chart) in zip(periods, [charts[0], charts[2], charts[3]]) {
            let values = try chart.values(days: period.days, events: false)
            let used = values.compactMap { $0 }.filter { $0 > 0 }
            guard values.suffix(minutes.count).elementsEqual(minutes), !used.isEmpty,
                  used.filter({ $0 >= 240 }).count == period.fourHours,
                  used.filter({ $0 >= 360 }).count == period.sixHours,
                  abs(used.reduce(0,+) / Double(used.count) - Double(period.minutes)) <= 1 else { throw Problem.chart }
            minutes = values
        }
        var nights = [Night]()
        for (index, value) in minutes.enumerated() {
            let offset = minutes.count - 1 - index
            let ahi = offset < rates.count ? rates[rates.count - 1 - offset] : nil
            guard let value, value > 0 else {
                guard ahi == nil || ahi == 0 else { throw Problem.chart }
                continue
            }
            nights.append(Night(day: last.end.advanced(-offset), minutes: Int(value), ahi: ahi, importedScope: .pdfChart))
        }
        return try Transfer.validated(Archive(source: source, created: last.end.value, zone: zone.identifier,
                                              nights: nights, periods: periods))
    }

    #if canImport(PDFKit)
    /// Inspect vector paths only. Ignore text, images, links and document actions.
    private final class ChartMarks {
        var charts = Array(repeating: Chart(), count: 4)
        var start: CGPoint?
        var firstCurve: CGPoint?
        var curves = 0
        var invalid = false
        static let baselines: [Double] = [110, 175, 265, 355]

        static func read(_ page: CGPDFPage) throws -> [Chart] {
            guard let table = CGPDFOperatorTableCreate() else { throw Problem.chart }
            defer { CGPDFOperatorTableRelease(table) }
            CGPDFOperatorTableSetCallback(table, "m") { scan, info in
                let reader = ChartMarks.instance(info)
                reader.start = ChartMarks.point(scan)
                reader.curves = 0
                reader.firstCurve = nil
            }
            CGPDFOperatorTableSetCallback(table, "l") { scan, info in
                let reader = ChartMarks.instance(info)
                if let a = reader.start, let b = ChartMarks.point(scan) { reader.line(a, b) }
                reader.start = nil
            }
            CGPDFOperatorTableSetCallback(table, "c") { scan, info in
                let reader = ChartMarks.instance(info)
                if reader.curves == 0 { reader.firstCurve = ChartMarks.point(scan) }
                reader.curves += 1
            }
            CGPDFOperatorTableSetCallback(table, "f") { _, info in
                let reader = ChartMarks.instance(info)
                if let start = reader.start, let curve = reader.firstCurve, reader.curves == 4,
                   abs(start.x - curve.x - 1.5) < 0.01, abs(curve.y - start.y - 1.5) < 0.01 {
                    reader.add(x: curve.x, baseline: start.y, height: nil)
                }
                reader.start = nil
            }
            let stream = CGPDFContentStreamCreateWithPage(page)
            defer { CGPDFContentStreamRelease(stream) }
            let reader = ChartMarks()
            let scanner = CGPDFScannerCreate(stream, table, Unmanaged.passUnretained(reader).toOpaque())
            defer { CGPDFScannerRelease(scanner) }
            guard CGPDFScannerScan(scanner), !reader.invalid else { throw Problem.chart }
            return reader.charts
        }

        static func instance(_ info: UnsafeMutableRawPointer?) -> ChartMarks {
            Unmanaged<ChartMarks>.fromOpaque(info!).takeUnretainedValue()
        }

        static func point(_ scanner: CGPDFScannerRef) -> CGPoint? {
            var x: CGFloat = 0, y: CGFloat = 0
            guard CGPDFScannerPopNumber(scanner, &y), CGPDFScannerPopNumber(scanner, &x),
                  x.isFinite, y.isFinite else { return nil }
            return CGPoint(x: x, y: y)
        }

        func line(_ a: CGPoint, _ b: CGPoint) {
            if a.x == 9 && b.x == 15 && a.y == b.y,
               let i = Self.baselines.firstIndex(where: { (0...65.1).contains($0 - a.y) }) {
                if charts[i].ticks.count >= 7 { invalid = true; return }
                charts[i].ticks.append(Self.baselines[i] - a.y)
            } else if a.x == b.x {
                add(x: a.x, baseline: a.y, height: a.y - b.y)
            }
        }

        func add(x: Double, baseline: Double, height: Double?) {
            guard let i = Self.baselines.firstIndex(of: baseline), (19...541).contains(x) else { return }
            if charts[i].marks.count >= 365 { invalid = true; return }
            charts[i].marks.append(Mark(x: x, height: height))
        }
    }
    #endif
}
