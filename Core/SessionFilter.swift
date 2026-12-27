import Foundation

enum SessionTiming {
    static let graceKey = "session.grace"
    static let defaultGrace = 5 * 60
    static var minimum: Int { UserDefaults.standard.integer(forKey: "session.minimum") }
    static var grace: Int { grace(in: .standard) }

    static func grace(in defaults: UserDefaults) -> Int {
        defaults.object(forKey: graceKey) as? Int ?? defaultGrace
    }
}

struct SessionClock: Equatable, Sendable {
    let since: Date
    var breakTime: TimeInterval = 0
    var pausedAt: Date?

    // Keep the detected start for display and session identity. Only the timer shifts.
    var timerStart: Date { since.addingTimeInterval(breakTime) }
    func elapsed(at now: Date) -> TimeInterval? {
        let seconds = (pausedAt ?? now).timeIntervalSince(timerStart)
        return seconds >= 0 ? seconds : nil
    }
}

struct SessionFilter: Codable, Equatable {
    private(set) var reported: Bool?
    private(set) var since: Date?
    private(set) var due: Date?
    private(set) var pending: Bool?
    private(set) var stoppedAt: Date?
    // Optional for monitoring snapshots saved before the timer excluded breaks.
    private var breakTime: TimeInterval?
    private var resumedAt: Date?

    var clock: SessionClock? {
        since.map { SessionClock(since: $0, breakTime: breakTime ?? 0, pausedAt: stoppedAt) }
    }

    // Attribute a confirmed stop to the original observation, before the break allowance.
    func ending(at now: Date) -> SessionEnd {
        SessionEnd(start: since, stop: stoppedAt ?? now, breakTime: breakTime, resumedAt: resumedAt)
    }

    static let reconnectGrace: TimeInterval = 120

    static func isBriefDrop(_ interruptedAt: Date, now: Date) -> Bool {
        (0..<reconnectGrace).contains(now.timeIntervalSince(interruptedAt))
    }

    /// A brief radio interruption may preserve the display clock. It never
    /// preserves a pending automation or generates a new session edge.
    mutating func reset(_ active: Bool?, at now: Date, interruptedAt: Date? = nil) {
        if active == true, reported == true, pending == nil, let since, let interruptedAt,
           since <= interruptedAt, Self.isBriefDrop(interruptedAt, now: now) {
            return
        }
        self = SessionFilter()
        reported = active
        if active == true { since = now }
    }

    /// A baseline is evidence of current state only. Reversals inside a
    /// confirmation window cancel the pending change without emitting a pair.
    mutating func observe(_ active: Bool?, at now: Date, minimum: Int, grace: Int) -> Bool? {
        guard let active, let reported else { reset(active, at: now); return nil }
        if active == reported {
            if active, let stoppedAt, let due {
                // A suspended confirmation may have missed an entire stop.
                // Establish a fresh baseline without firing stale routines.
                guard now >= stoppedAt, now < due else {
                    reset(true, at: now)
                    return nil
                }
                breakTime = (breakTime ?? 0) + now.timeIntervalSince(stoppedAt)
                resumedAt = now
            }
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
        if !active {
            since = nil
            breakTime = nil
            resumedAt = nil
        }
        // Don't run a routine hours after a suspended confirmation timer.
        return now.timeIntervalSince(due) <= 90 ? active : nil
    }
}

struct SessionEnd: Codable, Equatable, Sendable {
    let start: Date?
    let stop: Date
    var breakTime: TimeInterval?
    var resumedAt: Date?

    var duration: TimeInterval? {
        start.flatMap { SessionClock(since: $0, breakTime: breakTime ?? 0).elapsed(at: stop) }
    }
}

struct WakeWindow: Codable, Equatable, Sendable {
    var from = 6 * 60
    var until = 13 * 60
    var minimumMinutes = 180

    func matches(_ end: SessionEnd?, calendar: Calendar = .current) -> Bool {
        guard let end, let duration = end.duration,
              duration >= Double(minimumMinutes) * 60 else { return false }
        let minute = calendar.component(.hour, from: end.stop) * 60 + calendar.component(.minute, from: end.stop)
        return from < until ? (from..<until).contains(minute) : minute >= from || minute < until
    }
}
