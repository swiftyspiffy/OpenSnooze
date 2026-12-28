import Foundation

// Stored identifiers, report fields and diagnostic codes stay stable across languages.
// Manual catalog entries translate these labels only when presenting them.
extension RawRepresentable where RawValue == String {
    var localizedTitle: String { rawValue.localizedLabel }
}

extension String {
    var localizedLabel: String {
        Bundle.main.localizedString(forKey: self, value: self, table: "Localizable")
    }
}

/// A machine's reporting day is a calendar label. Traveling must never shift it.
struct Day: Codable, Hashable, Comparable, Sendable, Identifiable {
    let value: Date
    var id: Date { value }
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone.gmt
        return calendar
    }()

    init?(_ text: String) {
        let bits = text.prefix(10).split(separator: "-")
        guard bits.count == 3, bits[0].count == 4, bits[1].count == 2, bits[2].count == 2,
              let year = Int(bits[0]), let month = Int(bits[1]), let day = Int(bits[2]),
              (1900...2200).contains(year),
              let date = Self.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))
        else { return nil }
        let actual = Self.calendar.dateComponents([.year,.month,.day], from: date)
        guard actual.year == year, actual.month == month, actual.day == day else { return nil }
        value = date
    }

    init(local date: Date, zone: TimeZone = .current) {
        var calendar = Self.calendar
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year,.month,.day], from: date)
        value = Self.calendar.date(from: parts)!.addingTimeInterval(43_200)
    }

    func advanced(_ days: Int) -> Day {
        Day(local: value.addingTimeInterval(Double(days) * 86_400), zone: .gmt)
    }

    var iso: String { String(value.ISO8601Format().prefix(10)) }
    var label: String { formatted(.defaultDigits) }
    var short: String { formatted(nil) }
    private func formatted(_ year: Date.FormatStyle.Symbol.Year?) -> String {
        var style = Date.FormatStyle().month(.abbreviated).day()
        if let year { style = style.year(year) }
        style.timeZone = .gmt
        style.calendar = Self.calendar
        return value.formatted(style)
    }
    static func < (lhs: Day, rhs: Day) -> Bool { lhs.value < rhs.value }
}

/// Only the printed totals are kept. Daily readings come from individual chart marks.
struct TherapyPeriod: Codable, Equatable, Sendable {
    let days: Int
    let end: Day
    let minutes: Int
    let ahi: Double
    let leak: Double
    let fourHours: Int
    let sixHours: Int
}

struct Archive: Codable, Sendable, Equatable {
    var source: String
    var created: Date
    var zone: String
    var nights: [Night]
    var device: String?
    var mask: String?
    var supplies: [Supply] = []
    var awards: [Award] = []
    var streak: Int?
    var best: Int?
    var incomplete = false
    var isSample = false
    var periods: [TherapyPeriod]?
    // Pseudonymous matching across card and radio imports. No raw machine identifier.
    var prismaID: String?

    func period(ending last: Day, days: Int) -> [Night] {
        guard days > 0 else { return [] }
        let start = last.advanced(1-days)
        return nights.filter { $0.day >= start && $0.day <= last }
    }
}

struct Supply: Codable, Sendable, Equatable {
    let category: String
    let name: String
    let due: Day?
    let interval: Int?
}

/// Retain the milestone and date, never the original title, prose or badge artwork.
struct Award: Codable, Sendable, Equatable {
    enum Milestone: Codable, Sendable, Equatable {
        case started, nights(Int), other

        static func recognize(_ title: String) -> Self {
            let key = title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if key.hasPrefix("first launch") { return .started }
            if key.hasPrefix("first night") { return .nights(1) }
            let count = key.prefix(while: { $0.isNumber })
            let suffix = key.dropFirst(count.count)
            if let n = Int(count), (1...100_000).contains(n),
               suffix.hasPrefix("-night usage") || suffix == " nights" {
                return .nights(n)
            }
            return .other
        }
    }

    let milestone: Milestone
    let date: Day?

    private var caption: (String, String) {
        switch milestone {
        case .started: ("Off the starting line", "Your therapy journey is underway. Give yourself time to get comfortable.")
        case .nights(1): ("One night in the books", "You’ve got a night to look back on. That’s where a new routine begins.")
        case .nights(3): ("Finding your rhythm", "Three nights of practice. Every time you put on your mask, you’re building a habit.")
        case .nights(5): ("High five", "That’s five nights with your machine. Take a moment to enjoy your progress.")
        case .nights(7): ("Seven nights and counting", "Your nights of therapy now add up to a whole week.")
        case .nights(14): ("Twice around the week", "Fourteen nights with your mask add up to two weeks of practice.")
        case .nights(21): ("Three weeks’ worth", "You’ve made room for therapy on 21 nights. That takes dedication.")
        case .nights(let n): ("\(n) nights together", "You’ve used your machine for \(n) nights. Look how far you’ve come.")
        case .other: ("A moment to celebrate", "Your report marks a milestone on your therapy journey.")
        }
    }

    var localizedCaption: (String, String) {
        if case .nights(let count) = milestone, ![1, 3, 5, 7, 14, 21].contains(count) {
            return (String(localized: "\(count) nights together"),
                    String(localized: "You’ve used your machine for \(count) nights. Look how far you’ve come."))
        }
        return (name.localizedLabel, detail.localizedLabel)
    }

    var name: String { caption.0 }
    var detail: String { caption.1 }

    init(milestone: Milestone, date: Day?) {
        self.milestone = milestone
        self.date = date
    }

    private enum CodingKeys: CodingKey { case milestone, date, name, detail }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        date = try fields.decodeIfPresent(Day.self, forKey: .date)
        // Older saved reports only contain a display name and free-form prose.
        milestone = try fields.decodeIfPresent(Milestone.self, forKey: .milestone)
            ?? .recognize(fields.decode(String.self, forKey: .name))
        if case .nights(let n) = milestone, !(1...100_000).contains(n) {
            throw DecodingError.dataCorruptedError(forKey: .milestone, in: fields, debugDescription: "Invalid milestone count")
        }
    }

    func encode(to encoder: Encoder) throws {
        var fields = encoder.container(keyedBy: CodingKeys.self)
        try fields.encode(milestone, forKey: .milestone)
        try fields.encodeIfPresent(date, forKey: .date)
        // Older versions of OpenSnooze read these two keys during nearby sync.
        try fields.encode(name, forKey: .name)
        try fields.encode(detail, forKey: .detail)
    }
}

enum ScoreSource: String, Codable, Sendable {
    case estimated, micro, dashboard, mini, myAir, imported, lightTrip

    var label: String {
        switch self {
        case .estimated: String(localized: "OpenSnooze estimate")
        case .micro: String(localized: "Micro estimate")
        case .dashboard: String(localized: "CpapDash index")
        case .mini: String(localized: "AirMini score")
        case .myAir: String(localized: "myAir score")
        case .lightTrip: String(localized: "LightTrip score")
        case .imported: String(localized: "Imported score")
        }
    }
}

struct Night: Codable, Identifiable, Sendable, Equatable {
    let day: Day
    var id: Day { day }
    let minutes: Int
    var score: Int?
    var usagePoints: Int?
    var sealPoints: Int?
    var eventPoints: Int?
    var maskPoints: Int?
    var ahi: Double?
    var apnea: Double?
    var hypopnea: Double?
    var leak: Double?
    var pairs: Int?
    var timeline: [Moment]?
    var traces: [Trace]?
    var metrics: [Reading]?
    var scoreName: String?
    // Never copy a free-form report field into the widget group or Watch.
    var scoreSource: ScoreSource {
        switch scoreName {
        case "Estimated score": .estimated
        case "LightTrip score": .lightTrip
        case "Micro estimate": .micro
        case "CpapDash index": .dashboard
        case "AirMini score": .mini
        case nil, "myAir score": .myAir
        default: .imported
        }
    }
    var provisional: Bool?
    var totalLeak: Bool?
    // Parallel to intervals in raw DS2 reports. Session sequence numbers
    // identify stored records, never a Bluetooth peripheral or a cursor.
    struct DreamStationPeriod: Codable, Equatable, Sendable {
        struct Counts: Codable, Equatable, Sendable {
            let obstructive, clear, main, alternate: UInt16
        }
        let session: UInt32
        var counts: Counts?
        var details = false
    }
    var dreamStationPeriods: [DreamStationPeriod]?
    // Original integer precision for LightTrip aggregates. Only group counts and
    // pressure weights have established uses. No device IDs or packet bodies.
    struct TravelDay: Codable, Sendable, Equatable {
        let record: UInt32
        let pressure2, p95Pressure2, highLeakMinutes: Int?
        let ahi10, ai10, cai10, leak10, p95Leak10: Int?
        let oxygenMinutes, pulse, oxygen: Int?
        var runMinutes: Int?
        var pressureRows, apneaRows, hypopneaRows, snoreRows, leakRows, centralRows: Int?
    }
    var travelPAP: TravelDay?
    struct PrismaDay: Codable, Sendable, Equatable {
        var firmware: String?
        var cardVersion: String?
        var radioVersion: String?
        var card: Bool
        var radio: Bool
        var recordedOnly = false
        var cardMinutes: Int?
    }
    var prisma: PrismaDay?
    var state: String?
    var origin: String?
    var originZone: String?
    // Only populated on the display copy. Raw machine days stay intact for re-import.
    struct NoonAdjustment: Codable, Sendable, Equatable {
        var start: Date?
        var end: Date?
        var weightedRates = false
        var gap: DateInterval?
    }
    var noonAdjustment: NoonAdjustment?
    enum ReadingScope: String, Codable, Sendable {
        case weightedNoon = "noon_weighted_rates"
        case machineDay = "noon_machine_day"
        case pdfChart = "pdf_chart"
    }
    // Only a confirmed AirMini Dashboard edit can supersede a longer reading.
    var dashboardEdit: Date?
    var importedScope: ReadingScope?
    var ambiguousUsage: Bool?
    var airflow: [FlowRecording]?
    var readingScope: ReadingScope? {
        guard let noonAdjustment else { return importedScope }
        return noonAdjustment.weightedRates ? .weightedNoon : .machineDay
    }
    // A newly opened reporting day may precede the first session.
    var hasRecordedUsage: Bool { minutes > 0 || provisional != true }

    var usageLabel: String {
        guard hasRecordedUsage else { return "—" }
        return (readingScope == .pdfChart ? String(localized: "Est. ") : "") + Measure.usage.format(Double(minutes))
    }

    static func mixedScores(_ nights: [Night]) -> Bool {
        Set(nights.compactMap { $0.score == nil ? nil : $0.scoreSource }).count > 1
    }
    static func mixedLeakTypes(_ nights: [Night]) -> Bool {
        Set(nights.filter { $0.leak != nil }.map { $0.totalLeak == true }).count > 1
    }
    var leakLabel: String { totalLeak == true ? String(localized: "Total leak") : String(localized: "Leak") }

    // One mask use on the timeline, but never count time missing from both reports.
    func recordedParts(of span: DateInterval) -> [DateInterval] {
        guard let gap = noonAdjustment?.gap, gap.duration > 0,
              span.start < gap.start, gap.end < span.end else { return [span] }
        return [DateInterval(start: span.start, end: gap.start), DateInterval(start: gap.end, end: span.end)]
    }

    var recordedIntervals: [DateInterval] { intervals.flatMap(recordedParts) }

    // An incomplete final session stays open. Disconnects and estimated durations
    // are never treated as mask-off events.
    var intervals: [DateInterval] {
        var spans = [DateInterval]()
        var start: Date?
        for moment in timeline ?? [] {
            switch moment.kind {
            case .therapyStart, .maskOn:
                if start == nil { start = moment.time }
            case .maskOff, .therapyStop, .powerOff:
                if let start, start < moment.time {
                    spans.append(DateInterval(start: start, end: moment.time))
                }
                start = nil
            default: break
            }
        }
        return spans
    }
}

struct Moment: Codable, Sendable, Hashable {
    enum Kind: String, Codable, CaseIterable, Sendable {
        case therapyStart, therapyStop, maskOn, maskOff, powerOff
        case obstructiveApnea, centralApnea, apnea, hypopnea, rera
        case clearAirway, csr, flowLimit, periodic, largeLeak, snore, desaturation, other
        case alternateHypopnea, variableBreathing
        var breathing: Bool {
            switch self {
            case .therapyStart, .therapyStop, .maskOn, .maskOff, .powerOff: false
            default: true
            }
        }
        var title: String {
            switch self {
            case .therapyStart: String(localized: "Therapy started")
            case .therapyStop: String(localized: "Therapy stopped")
            case .maskOn: String(localized: "Mask on")
            case .maskOff: String(localized: "Mask off")
            case .powerOff: String(localized: "Power off")
            case .obstructiveApnea: String(localized: "Obstructive apnea")
            case .centralApnea: String(localized: "Central apnea")
            case .apnea: String(localized: "Unclassified apnea")
            case .hypopnea: String(localized: "Hypopnea")
            case .rera: "RERA"
            case .clearAirway: String(localized: "Clear airway")
            case .csr: String(localized: "Cheyne–Stokes respiration")
            case .flowLimit: String(localized: "Flow limitation")
            case .periodic: String(localized: "Periodic breathing")
            case .alternateHypopnea: String(localized: "Alternate hypopnea")
            case .variableBreathing: String(localized: "Variable breathing")
            case .largeLeak: String(localized: "Large leak")
            case .snore: String(localized: "Vibratory snore")
            case .desaturation: String(localized: "Oxygen drop")
            case .other: String(localized: "Other event")
            }
        }
    }
    let kind: Kind
    let time: Date
    var seconds: Int?
    var endOnly = false

    // Micro timestamps have minute precision. Keep every event in the source
    // timeline and rates, grouping only identical rows for display.
    struct Row {
        let event: Moment
        var count = 1
        var title: String { count == 1 ? event.kind.title : event.kind.title + " × " + count.formatted() }
    }

    static func rows(_ events: [Moment]) -> [Row] {
        var positions = [Moment: Int]()
        var rows = [Row]()
        for event in events {
            if let index = positions[event] {
                rows[index].count += 1
            } else {
                positions[event] = rows.count
                rows.append(Row(event: event))
            }
        }
        return rows
    }
}

enum Measure: String, CaseIterable, Identifiable, Sendable {
    case usage = "Usage", score = "Score", leak = "Leak", events = "Events", mask = "Mask on/off"
    var id: Self { self }
    var unit: String {
        switch self {
        case .usage: String(localized: "min")
        case .score: String(localized: "points")
        case .leak: "L/min"
        case .events: String(localized: "per hour")
        case .mask: String(localized: "times")
        }
    }
    func value(_ night: Night) -> Double? {
        switch self {
        case .usage: night.hasRecordedUsage ? Double(night.minutes) : nil
        case .score: night.score.map(Double.init)
        case .events: night.ahi
        case .mask: night.pairs.map(Double.init)
        case .leak: night.leak
        }
    }
    func average(_ nights: [Night]) -> Double? {
        if self == .score, Night.mixedScores(nights) { return nil }
        if self == .leak, Night.mixedLeakTypes(nights) { return nil }
        let valid = nights.compactMap(value)
        return valid.isEmpty ? nil : valid.reduce(0,+) / Double(valid.count)
    }
    func format(_ number: Double?, showUnit: Bool = true) -> String {
        guard let number else { return "—" }
        if self == .usage {
            let m = Int(number.rounded())
            return String(localized: "\(m / 60)h \(m % 60)m")
        }
        let formatted = number.formatted(.number.precision(.fractionLength(0...1)))
        return showUnit && self != .score && self != .mask ? "\(formatted) \(unit)" : formatted
    }
}

struct Reading: Codable, Equatable, Sendable {
    let name: String
    let value: Double
    let unit: String
}

struct Trace: Codable, Equatable, Sendable, Identifiable {
    struct Point: Codable, Equatable, Sendable {
        var time: Date
        var value: Double
    }
    let name: String
    let unit: String
    var points: [Point]
    var sampleSeconds: Int?
    var id: String { name }
    var average: Double? {
        guard !points.isEmpty else { return nil }
        return points.reduce(0.0) { $0 + $1.value } / Double(points.count)
    }
}

extension Trace {
    // The Micro records every five minutes. HMS minute series should never bridge long gaps.
    var segments: [[Point]] {
        let limit = gapLimit
        var groups: [[Point]] = []
        for point in points {
            if let previous = groups.last?.last, point.time.timeIntervalSince(previous.time) <= limit {
                groups[groups.count - 1].append(point)
            } else {
                groups.append([point])
            }
        }
        return groups
    }
}

extension Trace {
    var gapLimit: TimeInterval { sampleSeconds == 120 ? 180 : name == "Total leak" ? 450 : 100 }

    /// Values in another channel may have different timestamps. Match the nearest
    /// sample only within half a valid interval, never across a break in therapy.
    func sample(at time: Date) -> Point? {
        var lower = 0
        var upper = points.count
        while lower < upper {
            let i = lower + (upper - lower) / 2
            if points[i].time < time { lower = i + 1 } else { upper = i }
        }
        let closest = points[max(0, lower - 1)..<min(points.count, lower + 1)].min {
            abs($0.time.timeIntervalSince(time)) < abs($1.time.timeIntervalSince(time))
        }
        guard let closest, abs(closest.time.timeIntervalSince(time)) <= gapLimit / 2 else { return nil }
        return closest
    }
}

/// Signed, little-endian EDF samples. Keep full resolution without generating
/// hundreds of thousands of dates or chart marks per night.
struct FlowRecording: Codable, Equatable, Sendable {
    let start: Date
    let hz: Int
    let gain: Double
    let offset: Double
    let samples: Data
    var relative: Bool?
    var unit: String { relative == true ? String(localized: "Relative") : "L/min" }

    var count: Int { samples.count / 2 }
    var end: Date { start.addingTimeInterval(Double(count) / Double(hz)) }
    var valid: Bool {
        (1...100).contains(hz) && !samples.isEmpty && samples.count.isMultiple(of: 2)
            && count <= hz * 90000 && gain.isFinite && abs(gain) < 1000 && gain != 0
            && abs(offset) < 100000 && (-2208988800...7321190400).contains(start.timeIntervalSince1970)
    }
    func value(_ index: Int) -> Double {
        let i = samples.startIndex + index * 2
        let raw = Int16(bitPattern: UInt16(samples[i]) | (UInt16(samples[i+1]) << 8))
        return Double(raw) * gain + offset
    }
}
