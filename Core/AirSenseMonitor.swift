import Foundation

/// Saved with the pairing only while the user wants to keep listening.
/// A dropped link isn't a therapy stop. Only a continuous subscription can
/// resume the live edge detector, but a missed stop can still justify a read.
struct AirSenseMonitor: Codable, Equatable {
    private(set) var automatic = false
    private(set) var active: Bool?
    private(set) var observed: Date?
    private(set) var pending: Pending?
    private(set) var lastEnd: Date?
    var filter: SessionFilter?
    var lastCheck: Date?
    var lastSync: Date?

    func needsRecovery(now: Date, requested: Bool = false) -> Bool {
        guard automatic, active == false, filter?.pending == nil,
              pending == nil || pending?.expired == true ||
                now.timeIntervalSince(pending?.latest ?? now) > 86400 else { return false }
        return requested || (lastCheck.map { now.timeIntervalSince($0) > 900 } ?? true)
    }

    mutating func recovered(_ archive: Archive, now: Date) {
        lastCheck = now
        pending = nil
        if let end = archive.nights.compactMap({ $0.intervals.last?.end }).max(), end <= now.addingTimeInterval(120) {
            lastEnd = max(lastEnd ?? end, end)
        }
    }

    struct Pending: Codable, Equatable {
        let earliest: Date
        let latest: Date
        // Nil on older requests and on normal automatic saves.
        var summaryOnly: Bool?
        var session: SessionEnd?
        var attempts = 0
        var next: Date
        var expired: Bool { attempts >= Self.delays.count }
        private static let delays: [TimeInterval] = [4, 12, 60, 120, 300, 600, 1200, 1800]

        mutating func begin(at now: Date) {
            next = now.addingTimeInterval(Self.delays[attempts])
            attempts += 1
        }
    }

    mutating func setAutomatic(_ enabled: Bool) {
        if !enabled || !automatic { pending = nil }
        automatic = enabled
    }

    mutating func requestSummary(for session: SessionEnd, now: Date) {
        guard !automatic, active == false else { return }
        pending = Pending(earliest: session.stop.addingTimeInterval(-120), latest: session.stop.addingTimeInterval(120),
                          summaryOnly: true, session: session, next: now)
    }

    mutating func cancelPendingRead() { pending = nil }

    func canResumeEvents(now: Date) -> Bool {
        observed.map { (0...24 * 3600).contains(now.timeIntervalSince($0)) } ?? false
    }

    /// A normal reconnect establishes a new baseline. On an uninterrupted
    /// restored link allow the waking transition to reach the live automations.
    @discardableResult
    mutating func observe(_ value: Bool?, continuous: Bool, now: Date) -> Bool? {
        let changed = active != nil && value != nil && active != value
        let recent = canResumeEvents(now: now)
        if value == true { pending = nil }
        if automatic, changed, value == false, continuous || recent, let observed {
            // Machine intervals have minute precision. On a reconnect the
            // stop could have happened anywhere since the last active reading.
            let since = continuous ? max(observed, now.addingTimeInterval(-180)) : observed
            pending = Pending(earliest: since.addingTimeInterval(-90),
                              latest: now.addingTimeInterval(120),
                              session: continuous ? filter?.ending(at: now) : nil, next: now)
        }
        if active != value || !recent || (value == true && now.timeIntervalSince(observed ?? now) >= 300) {
            observed = now
        }
        active = value
        return continuous && changed ? value : nil
    }

    mutating func beginRead(now: Date) -> Pending? {
        guard active == false, var request = pending, automatic || request.summaryOnly == true, !request.expired,
              now >= request.next, now.timeIntervalSince(request.latest) <= 24 * 3600 else { return nil }
        request.begin(at: now)
        pending = request
        return request
    }

    /// Keep the reason for a retry visible in diagnostics without logging
    /// machine timestamps or readings. Never substitute an older night's data.
    func reasonToWait(_ archive: Archive, for request: Pending) -> ActivityDetail? {
        guard automatic || request.summaryOnly == true, pending == request, active == false else { return .superseded }
        guard archive.source == AirSenseSummary.source, !archive.isSample else { return .invalidReport }
        guard !archive.incomplete else { return .partial }
        guard let night = archive.latestForAlert, night.minutes > 0 else { return .noHistory }
        guard let end = night.intervals.last?.end, night.timeline?.last?.kind == .maskOff else { return .pending }
        guard end >= request.earliest else { return .mismatch }
        if end > request.latest {
            guard let session = request.session, archive.created >= session.stop,
                  let joined = AirSenseSummary.nightly(archive).latestForAlert,
                  AirSenseSummary.confirmsClockLead(joined, during: session) else { return .mismatch }
        }
        guard lastEnd.map({ end > $0 }) ?? true else { return .unchanged }
        return nil
    }

    mutating func accept(_ archive: Archive, for request: Pending) -> Bool {
        guard reasonToWait(archive, for: request) == nil,
              let end = archive.latestForAlert?.intervals.last?.end else { return false }
        if request.summaryOnly != true { lastEnd = end }
        pending = nil
        return true
    }
}

/// Local-only provenance keeps different machines and user imports separate.
/// Never included in exports, messages, or the widget.
struct AirSenseReport: Codable, Equatable {
    let historyID: UUID
    let archive: Archive

    func merging(into previous: AirSenseReport?) throws -> AirSenseReport? {
        guard archive.source == AirSenseSummary.source, !archive.isSample, !archive.incomplete else { return nil }
        guard let previous else { return self }
        guard historyID == previous.historyID, previous.archive.source == archive.source,
              previous.archive.zone == archive.zone, !previous.archive.isSample else { return nil }
        var byDay = Dictionary(uniqueKeysWithValues: previous.archive.nights.map { ($0.day, $0) })
        for night in archive.nights {
            if let old = byDay[night.day] {
                if old.minutes > night.minutes || previous.archive.created > archive.created { continue }
                if old.provisional != true && night.provisional == true { continue }
            }
            byDay[night.day] = night
        }
        var merged = archive
        merged.created = max(archive.created, previous.archive.created)
        merged.nights = byDay.values.sorted { $0.day < $1.day }
        return AirSenseReport(historyID: historyID, archive: try Transfer.validated(merged))
    }
}
