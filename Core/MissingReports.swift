import Foundation

/// The machine filter is a browsing preference. A recovery suggestion follows
/// actual use, even when yesterday's travel report came from a different device.
struct MissingReports {
    private(set) var lastUsed: UUID?
    private(set) var latestMicro: UUID?
    private var used = Set<Day>()
    private var confirmedZero = [UUID: Set<Day>]()

    init(_ library: MachineLibrary) {
        var latest: Night?
        for machine in library.machines where !machine.archive.isSample {
            let report = AirSenseSummary.nightly(machine.archive)
            for night in report.nights where night.hasRecordedUsage {
                if night.minutes > 0 { used.insert(night.day) }
                else { confirmedZero[machine.id, default: []].insert(night.day) }
            }
            guard let night = report.nights.last(where: { $0.minutes > 0 }) else { continue }
            if let latest {
                if night.day != latest.day {
                    if night.day < latest.day { continue }
                } else if (night.readingScope == .pdfChart) != (latest.readingScope == .pdfChart) {
                    if night.readingScope == .pdfChart { continue }
                } else if let a = night.intervals.last?.end, let b = latest.intervals.last?.end, a != b {
                    if a < b { continue }
                } else if night.minutes != latest.minutes {
                    if night.minutes < latest.minutes { continue }
                } else if machine.id != library.selected { continue }
            }
            latest = night
            lastUsed = machine.id
            // Use the last real session across machines, independent of
            // the displayed report. Never reconnect based on the fallback.
            latestMicro = machine.archive.source == TranscendLog.source ? machine.id : nil
        }
        if lastUsed == nil {
            lastUsed = library.machines.first { $0.id == library.selected && !$0.archive.isSample }?.id
                ?? library.machines.first { !$0.archive.isSample }?.id
        }
    }

    // An idle home machine may send a confirmed zero while the travel machine
    // is still waiting to sync. Real use on either machine completes the day.
    func recorded(for machine: UUID?) -> Set<Day> {
        guard let machine, let zero = confirmedZero[machine] else { return used }
        return used.union(zero)
    }

    struct Route: Equatable {
        let report: UUID?
        let micro: UUID?
        let airSense: UUID?
    }

    // A radius selects a saved profile, never a model inferred from Home or
    // Travel. Without a reliable match keep the existing last-session rule.
    func route(in book: MachineLibrary, area: MachineArea?, check: MachineArea.Check?) -> Route {
        let fallback = Route(report: lastUsed, micro: latestMicro, airSense: nil)
        guard let area, area.valid(in: book) else { return fallback }
        let match = check?.area == area ? check?.machine : nil
        guard let profile = book.machines.first(where: { $0.id == (match ?? lastUsed) }),
              !profile.archive.isSample else { return fallback }
        let micro = match == nil ? latestMicro : (profile.archive.source == TranscendLog.source ? profile.id : nil)
        return Route(report: profile.id, micro: micro,
                     airSense: profile.archive.source == AirSenseSummary.source ? profile.id : nil)
    }
}

/// Saved only in the local, protected notebook. Neither current positions nor
/// the result of a distance check are part of a report.
struct MachineArea: Equatable, Codable, Sendable {
    let home: UUID
    let travel: UUID
    let latitude: Double
    let longitude: Double
    let meters: Double

    func valid(in library: MachineLibrary) -> Bool {
        home != travel && library.machines.contains { $0.id == home } &&
            library.machines.contains { $0.id == travel } &&
            (-90...90).contains(latitude) && (-180...180).contains(longitude) &&
            (100...200_000).contains(meters)
    }

    func machine(distance: Double, accuracy: Double) -> UUID? {
        guard distance.isFinite, distance >= 0, accuracy.isFinite, accuracy >= 0 else { return nil }
        if distance + accuracy <= meters { return home }
        if distance - accuracy > meters { return travel }
        return nil
    }

    // Keep only the decision for this configuration in memory. A completed
    // check with no match differs from one that hasn't finished yet.
    struct Check: Equatable {
        let area: MachineArea
        let machine: UUID?

        init(_ area: MachineArea, distance: Double? = nil, accuracy: Double? = nil) {
            self.area = area
            if let distance, let accuracy {
                machine = area.machine(distance: distance, accuracy: accuracy)
            } else { machine = nil }
        }
    }
}
