import Foundation

/// Editable values from one AirMini Dashboard. Unreadable fields stay blank.
struct AirMiniDashboard: Equatable, Sendable {
    static let source = "AirMini · Dashboard"
    static let device = "ResMed AirMini"
    var day: Day?
    var hours = "", minutes = "", events = "", maskCount = "", score = ""
    var usagePoints = "", sealPoints = "", eventPoints = "", maskPoints = ""

    struct Fragment: Sendable {
        let text: String
        let x, y, height: CGFloat
    }

    static func recognize(_ fragments: [Fragment], today: Day) -> Self? {
        // Vision may return a separate column for points. Reunite text on the
        // same baseline before interpreting any numbers.
        var rows = [[Fragment]]()
        for fragment in fragments.sorted(by: { $0.y > $1.y }) {
            if let last = rows.last?.first, abs(last.y - fragment.y) < min(last.height, fragment.height) * 0.6 {
                rows[rows.count - 1].append(fragment)
            } else { rows.append([fragment]) }
        }
        let lines = rows.map { row in
            row.sorted { $0.x < $1.x }.map(\.text).joined(separator: " ").lowercased()
        }
        guard lines.contains(where: { $0.contains("myair score") }),
              let usage = lines.first(where: { $0.contains("usage hours") }),
              lines.contains(where: { $0.contains("mask seal") || $0.contains("events per hour") }) else { return nil }
        var result = Self()
        if let time = usage.firstMatch(of: /\b(\d{1,2})\s*:\s*(\d{2})\s*usage hours/) {
            result.hours = String(time.1)
            result.minutes = String(time.2)
        }
        func points(_ row: String, _ maximum: Int) -> String {
            guard let match = row.firstMatch(of: /\b(\d{1,3})\s*\/\s*(\d{1,3})\b/),
                  Int(match.2) == maximum else { return "" }
            return String(match.1)
        }
        result.usagePoints = points(usage, 70)
        for line in lines {
            if line.contains("mask seal") { result.sealPoints = points(line, 20) }
            if line.contains("events per hour") {
                result.eventPoints = points(line, 5)
                if let match = line.firstMatch(of: /\b(\d{1,3}(?:[.,]\d+)?)\s*events per hour/) {
                    result.events = String(match.1)
                }
            }
            if line.contains("mask on/off") {
                result.maskPoints = points(line, 5)
                if let match = line.firstMatch(of: /\b(\d{1,3})\s*mask on\/off/) { result.maskCount = String(match.1) }
            }
            if line.contains("myair score") { result.score = points(line, 100) }
        }
        // The Dashboard normally omits the year. Suggest only an exact weekday
        // and date from the 30-day history, including across New Year.
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Day.calendar
        formatter.timeZone = .gmt
        formatter.dateFormat = "EEEE, MMMM d"
        for offset in 0..<30 {
            let date = today.advanced(-offset)
            let label = formatter.string(from: date.value).lowercased()
            if lines.contains(where: { $0.trimmingCharacters(in: .letters.union(.decimalDigits).inverted) == label }) {
                result.day = date
                break
            }
        }
        return result
    }

    enum Problem: LocalizedError {
        case dashboard, date, usage, values, points
        var errorDescription: String? {
            switch self {
            case .dashboard: String(localized: "Choose an English AirMini Dashboard screenshot showing usage hours and the four score rows. You can also enter the numbers yourself.")
            case .date: String(localized: "Check the date shown above the score in AirMini.")
            case .usage: String(localized: "Enter hours and minutes, up to 24 hours. Minutes must be between 0 and 59.")
            case .values: String(localized: "Check the numbers and score limits. Leave anything missing blank.")
            case .points: String(localized: "The four point values don’t add up to the score. Check them against AirMini.")
            }
        }
    }

    func report(addingTo current: Archive?, zone: TimeZone = .current, now: Date = .now) throws -> Archive {
        guard let day, day <= Day(local: now, zone: zone) else { throw Problem.date }
        guard let h = Int(hours), let m = Int(minutes), (0...24).contains(h), (0...59).contains(m),
              (1...1440).contains(h * 60 + m) else { throw Problem.usage }
        func integer(_ field: String, _ max: Int) throws -> Int? {
            guard !field.isEmpty else { return nil }
            guard let value = Int(field), (0...max).contains(value) else { throw Problem.values }
            return value
        }
        let rate = Double(events.replacingOccurrences(of: ",", with: "."))
        guard events.isEmpty || (0...240).contains(rate ?? -1) else { throw Problem.values }
        let night = try Night(day: day, minutes: h * 60 + m, score: integer(score, 100),
                              usagePoints: integer(usagePoints, 70), sealPoints: integer(sealPoints, 20),
                              eventPoints: integer(eventPoints, 5), maskPoints: integer(maskPoints, 5),
                              ahi: rate, pairs: integer(maskCount, 1440), scoreName: "AirMini score")
        if let total = night.score, let usage = night.usagePoints, let seal = night.sealPoints,
           let event = night.eventPoints, let mask = night.maskPoints, total != usage + seal + event + mask {
            throw Problem.points
        }
        var report = Archive(source: Self.source, created: now, zone: zone.identifier, nights: [], device: Self.device)
        if let current, Self.canExtend(current) {
            report = current
            report.created = now
            report.nights.removeAll { $0.day == day }
        }
        report.nights.append(night)
        report.nights.sort { $0.day < $1.day }
        return try Transfer.validated(report)
    }

    static func canExtend(_ archive: Archive) -> Bool {
        !archive.isSample && archive.source == source && archive.device == device
    }
}

#if canImport(Vision)
import Vision
import ImageIO

extension AirMiniDashboard {
    /// Decode at a bounded resolution. Neither the photo nor raw OCR is stored.
    static func readScreenshot(_ data: Data, today: Day) throws -> Self {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                       kCGImageSourceThumbnailMaxPixelSize: 2600,
                       kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary
        guard data.count <= 24 * 1024 * 1024,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options)
        else { throw Problem.dashboard }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])
        let words = (request.results ?? []).compactMap { result -> Fragment? in
            guard let match = result.topCandidates(1).first else { return nil }
            let box = result.boundingBox
            return Fragment(text: match.string, x: box.minX, y: box.midY, height: box.height)
        }
        guard let draft = recognize(words, today: today) else { throw Problem.dashboard }
        return draft
    }
}
#endif

extension AirMiniDashboard {
    /// Feedback logs may contain serials, connection times and RPC diagnostics.
    /// Accept only explicit daily usage, never the timestamps of log messages.
    static func usageRows(_ data: Data, today: Day, excluding: Set<Day>) throws -> [Self] {
        guard data.count <= 8 * 1024 * 1024, let text = String(data: data, encoding: .utf8) else {
            throw Transfer.Problem.invalid
        }
        var rows = [Day: Int]()
        for line in text.split(whereSeparator: \.isNewline) where line.utf8.count <= 256 {
            let cleaned = line.trimmingCharacters(in: .whitespaces).lowercased()
            guard let fields = cleaned.wholeMatch(of: /(?:date\s*[:=]\s*)?(\d{4}-\d{2}-\d{2})[\s,;|]+(?:usage(?: hours| time)?|hours used|therapy time)\s*[:=,;|]?\s*(.+)/),
                  let day = Day(String(fields.1)), day >= Day("2008-01-01")!, day <= today,
                  !excluding.contains(day) else { continue }
            let duration = fields.2
            let value: Int
            if let parts = duration.wholeMatch(of: /(\d{1,2})(?::(?=\d{2})| *h(?:ours?)? *)(\d{1,2})(?: *m(?:in(?:utes?)?)?)?/),
               let hours = Int(parts.1), let minutes = Int(parts.2), minutes < 60 {
                value = hours * 60 + minutes
            } else if let hours = duration.wholeMatch(of: /(\d{1,2}(?:\.\d{1,4})?) *h(?:ours?)?/),
                      let number = Double(hours.1) {
                value = Int((number * 60).rounded())
            } else if let minutes = duration.wholeMatch(of: /(\d{1,4}) *min(?:utes?)?/), let number = Int(minutes.1) {
                value = number
            } else { continue }
            guard (1...1440).contains(value) else { continue }
            if let previous = rows[day], previous != value { throw Transfer.Problem.invalid }
            rows[day] = value
            guard rows.count <= 30 else { throw Transfer.Problem.invalid }
        }
        guard !rows.isEmpty else { throw Transfer.Problem.invalid }
        return rows.sorted { $0.key < $1.key }.map { day, value in
            Self(day: day, hours: String(value / 60), minutes: String(value % 60))
        }
    }
}
