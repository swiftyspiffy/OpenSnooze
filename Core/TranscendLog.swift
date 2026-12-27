import Foundation

/// Only a completed log record establishes that therapy stopped. A Bluetooth
/// connection is just an opportunity to check the log.
struct MicroSync {
    struct Target: Codable, Equatable {
        let machine: UUID
        let device: UUID
    }

    struct Pending: Codable {
        let target: Target
        let report: Archive
        let notified: Bool
    }

    // Some firmware drops an idle connection. Avoid repeated full downloads
    // on rapid reconnects, but check again after time away or a foreground wake.
    private(set) var lastRead: Date?
    private var disconnected: Date?

    mutating func finished(at now: Date) {
        lastRead = now
        disconnected = nil
    }

    mutating func lostLink(at now: Date) { disconnected = now }

    func shouldRead(at now: Date, foreground: Bool = false) -> Bool {
        guard let lastRead else { return true }
        let elapsed = now.timeIntervalSince(lastRead)
        if elapsed < 0 || elapsed >= (foreground ? 60 : 900) { return true }
        return disconnected.map { now.timeIntervalSince($0) >= 20 } ?? false
    }
}

extension MachineLibrary {
    // An automatic read may only extend the remembered history. Avoid
    // replacing a full day with the tail of a rolling log, or replaying old
    // entries just because their scores or the capture timestamp changed.
    func microUpdate(_ report: Archive, for id: UUID) throws -> ImportPlan? {
        guard !report.incomplete, !report.isSample, report.source == TranscendLog.source,
              let previous = matching(report, pairing: nil).first(where: { $0.id == id })?.archive,
              let last = previous.nights.last?.intervals.last?.end else { throw Transfer.Problem.invalid }
        var delta = report
        let saved = Dictionary(uniqueKeysWithValues: previous.nights.map { ($0.day, $0) })
        delta.nights = report.nights.filter { night in
            guard night.provisional != true, night.timeline?.last?.kind == .therapyStop,
                  let end = night.intervals.last?.end, end > last else { return false }
            guard let old = saved[night.day] else { return true }
            return !old.intervals.isEmpty && night.intervals.starts(with: old.intervals)
        }
        guard !delta.nights.isEmpty else { return nil }
        let plan = try preview(delta, target: id)
        guard plan.machine.id == id, plan.added + plan.updated > 0 else { return nil }
        return plan
    }
}

/// Decodes the Transcend Micro’s compliance event log (the R02 reply) into nights.
///
/// The reply is ASCII hex bytes separated by spaces. Every 5 bytes are one event
/// (format from sjbowden/transcend-mini-CPAP PROTOCOL.md, recovered from Somnetics'
/// TranSyncGo; verified against MySleepDash's daily log for November 2026):
/// - bytes 0–1, little-endian: year − 2000 (7 bits), month (4), day (5)
/// - bytes 2–3, little-endian: hour (5), minute (6), event type (5)
/// - byte 4: the value, scaled per type
///
/// The Micro's clock runs on UTC. A session is StartTherapy → EndTherapy; nights run
/// noon to noon in the iPhone's time zone, like the AirSense's therapy days. AHI is
/// (apneas + hypopneas) per hour of therapy, as MySleepDash computes it.
enum TranscendLog {
    static let device = "transcend_micro"
    static let source = "Transcend Micro"
    static let scoreLabel = "Micro estimate"

    // A Micro records completed therapy sessions, not mask removals. Total
    // leak includes intentional vent flow and never earns or loses points.
    struct Score: Equatable {
        let usage: Int
        let events: Int
        let sessions: Int
        var points: Int { usage + events + sessions }
        var total: Int { (points * 100 + 40) / 80 }

        init?(_ night: Night) {
            guard (1...1500).contains(night.minutes), night.provisional != true,
                  let ahi = night.ahi, ahi.isFinite, ahi >= 0,
                  let value = Trend.sessions.value(night), let count = Int(exactly: value), count > 0
            else { return nil }
            usage = AirSenseScore.usagePoints(night.minutes)
            events = AirSenseScore.eventPoints(ahi)
            sessions = AirSenseScore.countPoints(count)
        }
    }

    static func scoring(_ archive: Archive) -> Archive {
        guard archive.source == source, !archive.isSample, !archive.incomplete else { return archive }
        var result = archive
        for (i, night) in archive.nights.enumerated() {
            guard night.score == nil, night.scoreName == nil, night.usagePoints == nil,
                  night.sealPoints == nil, night.eventPoints == nil, night.maskPoints == nil,
                  night.totalLeak == true, night.pairs == nil, night.readingScope == nil,
                  let score = Score(night) else { continue }
            result.nights[i].score = score.total
            result.nights[i].scoreName = scoreLabel
            result.nights[i].usagePoints = score.usage
            result.nights[i].eventPoints = score.events
        }
        return result
    }

    struct Event: Equatable, Sendable {
        let date: Date
        let type: Int
        let value: Int
    }

    enum Kind {
        static let startTherapy = 1, endTherapy = 2, supplyVoltage = 8, apnea = 9, hypopnea = 10
        static let minimumPressureUsed = 16, maximumPressureUsed = 17, maximumLeak = 21, averageLeak = 22
    }

    struct Session: Equatable, Sendable {
        var start: Date
        var end: Date
        var readings: [Event] = []
        var apneas = 0
        var hypopneas = 0
        /// Five-minute average leak samples, L/min (total leak, including the mask vent).
        var leaks: [Int] = []
        var maximumLeak: Int?
        var maximumPressure: Double?
        var minutes: Int { max(0, Int((end.timeIntervalSince(start) / 60).rounded())) }
    }

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    // MARK: Events

    /// Every valid event in the reply, in log order. Erased (all 0xFF) records and
    /// impossible dates are skipped; a malformed token ends decoding to keep records aligned.
    static func events(_ reply: Data) -> [Event] {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(reply.count / 3)
        for token in String(decoding: reply, as: UTF8.self).split(whereSeparator: { $0 == " " || $0 == "\r" || $0 == "\n" }) {
            guard token.count == 2, let byte = UInt8(token, radix: 16) else { break }
            bytes.append(byte)
        }
        var events: [Event] = []
        events.reserveCapacity(bytes.count / 5)
        var index = 0
        while index + 5 <= bytes.count {
            defer { index += 5 }
            let record = bytes[index..<index + 5]
            if record.allSatisfy({ $0 == 0xFF }) { continue }
            let first = Int(bytes[index]) | Int(bytes[index + 1]) << 8
            let second = Int(bytes[index + 2]) | Int(bytes[index + 3]) << 8
            let parts = DateComponents(year: 2000 + (first >> 9), month: (first >> 5) & 0xF, day: first & 0x1F,
                                       hour: second >> 11, minute: (second >> 5) & 0x3F)
            guard (1...12).contains(parts.month!), (1...31).contains(parts.day!), (0...23).contains(parts.hour!),
                  (0...59).contains(parts.minute!), let date = utc.date(from: parts),
                  utc.component(.day, from: date) == parts.day
            else { continue }
            events.append(Event(date: date, type: second & 0x1F, value: Int(bytes[index + 4])))
        }
        return events
    }

    /// The inverse of `events`, for tests and simulator previews.
    static func encode(_ events: [Event]) -> Data {
        var text: [String] = []
        for event in events {
            let parts = utc.dateComponents([.year, .month, .day, .hour, .minute], from: event.date)
            let first = (parts.year! - 2000) << 9 | parts.month! << 5 | parts.day!
            let second = parts.hour! << 11 | parts.minute! << 5 | (event.type & 0x1F)
            for byte in [first & 0xFF, first >> 8, second & 0xFF, second >> 8, event.value & 0xFF] {
                text.append(String(format: "%02X", byte))
            }
        }
        return Data((text.joined(separator: " ") + "\r").utf8)
    }

    // MARK: Sessions and nights

    /// StartTherapy → EndTherapy pairs. Events are time-sorted (stable); supply-voltage
    /// readings are ignored, orphan events outside a session are dropped, and a session
    /// is kept only if it ends at or after its start.
    static func sessions(_ events: [Event]) -> [Session] {
        let ordered = events.enumerated()
            .filter { $0.element.type != Kind.supplyVoltage }
            .sorted { ($0.element.date, $0.offset) < ($1.element.date, $1.offset) }
            .map(\.element)
        var sessions: [Session] = []
        var current: Session?
        for event in ordered {
            if event.type != Kind.startTherapy && event.type != Kind.endTherapy { current?.readings.append(event) }
            switch event.type {
            case Kind.startTherapy:
                current = Session(start: event.date, end: event.date)
            case Kind.endTherapy:
                if var session = current, event.date >= session.start {
                    session.end = event.date
                    sessions.append(session)
                }
                current = nil
            case Kind.apnea: current?.apneas += 1
            case Kind.hypopnea: current?.hypopneas += 1
            case Kind.averageLeak: if event.value > 0 { current?.leaks.append(event.value) }
            case Kind.maximumLeak: current?.maximumLeak = event.value
            case Kind.maximumPressureUsed: current?.maximumPressure = Double(event.value) / 10
            default: break
            }
        }
        return sessions
    }

}

extension TranscendLog {
    enum Problem: LocalizedError {
        case invalid, empty
        var errorDescription: String? {
            switch self {
            case .invalid: String(localized: "The Micro log was incomplete. Keep the device nearby and retry.")
            case .empty: String(localized: "No completed sessions were found on the Micro.")
            }
        }
    }
    static func request(argument: String = "") throws -> Data {
        guard argument.utf8.count <= 24, argument.unicodeScalars.allSatisfy({ $0.isASCII && CharacterSet.alphanumerics.contains($0) })
        else { throw Problem.invalid }
        return Data("R02\(argument)\r\n".utf8)
    }

    static func archive(from file: [String: Any], zone: TimeZone) throws -> Archive {
        let exchanges = file["exchanges"] as? [[String: Any]] ?? []
        let data = exchanges.compactMap { row -> Data? in
            guard (row["command"] as? String)?.hasPrefix("R02") == true, row["outcome"] as? String == "complete",
                  let encoded = row["base64"] as? String else { return nil }
            return Data(base64Encoded: encoded)
        }.max { $0.count < $1.count }
        guard let data else { throw Problem.invalid }
        let stamp = (file["capturedAt"] as? String).flatMap { try? Date($0, strategy: .iso8601) }
        return try archive(reply:data, zone:zone, captured:stamp ?? .now)
    }

    static func archive(reply: Data, zone: TimeZone, captured: Date = .now) throws -> Archive {
        guard reply.count <= 1_000_000, let string = String(data:reply,encoding:.ascii),
              string.last?.isWhitespace == true else { throw Problem.invalid }
        let tokens = string.split(whereSeparator:\.isWhitespace)
        guard tokens.count.isMultiple(of:5), tokens.allSatisfy({ $0.count == 2 && UInt8($0,radix:16) != nil })
        else { throw Problem.invalid }
        var cal = Day.calendar
        cal.timeZone = zone
        let complete = sessions(events(reply)).filter { $0.minutes > 0 && $0.minutes <= 1500 }
        let grouped = Dictionary(grouping:complete) { session in
            Day(local:session.start,zone:zone).advanced(cal.component(.hour,from:session.start) < 12 ? -1 : 0)
        }
        var nights: [Night] = []
        for day in grouped.keys.sorted() {
            let list = grouped[day] ?? []
            let minutes = list.reduce(0) { $0 + $1.minutes }
            guard minutes > 0 && minutes <= 1500 else { continue }
            let a = list.reduce(0) { $0 + $1.apneas }
            let h = list.reduce(0) { $0 + $1.hypopneas }
            func rate(_ n: Int) -> Double { (Double(n * 6000) / Double(minutes)).rounded() / 100 }
            let leaks = list.flatMap(\.leaks).sorted()
            let p95 = leaks.isEmpty ? nil : Double(leaks[Int(ceil(Double(leaks.count)*0.95))-1])
            var timeline: [Moment] = []
            var trace = Trace(name:"Total leak",unit:"L/min",points:[])
            for session in list {
                timeline.append(.init(kind:.therapyStart,time:session.start))
                for event in session.readings {
                    switch event.type {
                    case Kind.apnea: timeline.append(.init(kind:.apnea,time:event.date))
                    case Kind.hypopnea: timeline.append(.init(kind:.hypopnea,time:event.date))
                    case Kind.averageLeak where event.value > 0: trace.points.append(.init(time:event.date,value:Double(event.value)))
                    default: break
                    }
                }
                timeline.append(.init(kind:.therapyStop,time:session.end))
            }
            var stats = [Reading(name:"Sessions",value:Double(list.count),unit:"")]
            if let pressure = list.compactMap(\.maximumPressure).max() {
                stats.append(Reading(name:"Maximum pressure",value:pressure,unit:"cmH₂O"))
            }
            if let maxLeak = (list.compactMap(\.maximumLeak) + leaks).max() {
                stats.append(Reading(name:"Peak total leak",value:Double(maxLeak),unit:"L/min"))
            }
            nights.append(Night(day:day,minutes:minutes,ahi:rate(a+h),apnea:rate(a),hypopnea:rate(h),
                                leak:p95,timeline:timeline,traces:trace.points.isEmpty ? nil : [trace],metrics:stats,totalLeak:true))
        }
        guard !nights.isEmpty else { throw Problem.empty }
        return scoring(Archive(source: source, created: captured, zone: zone.identifier, nights: nights, device: source))
    }
}
