import Foundation

struct SessionFilter: Codable, Equatable {
    private(set) var reported: Bool?
    private(set) var since: Date?
    private(set) var due: Date?
    private(set) var pending: Bool?
    private(set) var stoppedAt: Date?

    // Attribute a confirmed stop to the original observation, before the break allowance.
    func ending(at now: Date) -> SessionEnd {
        SessionEnd(start: since, stop: stoppedAt ?? now)
    }

    static let reconnectGrace: TimeInterval = 120

    static func isBriefDrop(_ interruptedAt: Date, now: Date) -> Bool {
        (0..<reconnectGrace).contains(now.timeIntervalSince(interruptedAt))
    }

    /// A brief radio interruption may preserve the display clock. It never
    /// preserves a pending automation or generates a new session edge.
    mutating func reset(_ active: Bool?, at now: Date, interruptedAt: Date? = nil) {
        var start = now
        if active == true, reported == true, pending == nil, let since, let interruptedAt,
           since <= interruptedAt, Self.isBriefDrop(interruptedAt, now: now) {
            start = since
        }
        self = SessionFilter()
        reported = active
        if active == true { since = start }
    }

    /// A baseline is evidence of current state only. Reversals inside a
    /// confirmation window cancel the pending change without emitting a pair.
    mutating func observe(_ active: Bool?, at now: Date, minimum: Int, grace: Int) -> Bool? {
        guard let active, let reported else { reset(active, at: now); return nil }
        if active == reported {
            if !active { since = nil }
            stoppedAt = nil
            pending = nil
            due = nil
            return nil
        }
        if pending != active {
            stoppedAt = active ? nil : now
            pending = active
            due = now.addingTimeInterval(TimeInterval(active ? minimum : grace))
            if active { since = now }
        }
        guard let due, now >= due else { return nil }
        self.reported = active
        self.due = nil
        pending = nil
        if !active { since = nil }
        // Don't run a routine hours after a suspended confirmation timer.
        return now.timeIntervalSince(due) <= 90 ? active : nil
    }
}

struct SessionEnd: Codable, Equatable, Sendable {
    let start: Date?
    let stop: Date
}

struct WakeWindow: Codable, Equatable, Sendable {
    var from = 6 * 60
    var until = 13 * 60
    var minimumMinutes = 180

    func matches(_ end: SessionEnd?, calendar: Calendar = .current) -> Bool {
        guard let end, let start = end.start,
              end.stop.timeIntervalSince(start) >= Double(minimumMinutes) * 60 else { return false }
        let minute = calendar.component(.hour, from: end.stop) * 60 + calendar.component(.minute, from: end.stop)
        return from < until ? (from..<until).contains(minute) : minute >= from || minute < until
    }
}
