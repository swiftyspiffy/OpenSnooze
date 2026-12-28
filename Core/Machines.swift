import Foundation

extension ScoreSnapshot {
    /// The old widget used the last row even when it was a new, empty reporting day.
    /// Preserve sharing only when the existing snapshot matches this saved report.
    func matchesSavedReport(_ archive: Archive) -> Bool {
        // Old snapshots predate display context. Match the original three fields
        // so an upgrade preserves sharing, then refresh them from the saved report.
        if let latest = ScoreSnapshot(archive: archive), day == latest.day,
           minutes == latest.minutes, score == latest.score { return true }
        guard !archive.isSample, score == nil, let previous = archive.nights.last,
              previous.day == day, previous.minutes == minutes else { return false }
        if previous.provisional == true && previous.minutes == 0 { return previous.score == nil }
        return previous.scoreName == AirSenseScore.label || previous.scoreSource == .micro
    }
}

/// The ID that links a direct read to a pairing never goes into a report.
struct MachineProfile: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var pairing: UUID?
    var archive: Archive
    // An explicit "Save as a different machine" always wins over inference.
    var keepSeparate: Bool?
    // Only random report identifiers cross devices. Bluetooth pairing IDs stay local.
    var syncAliases: [UUID]?
    var nameRevision: UInt64?
    var emblem: String?
    var tintName: String?
    var reportIDs: Set<UUID> { Set(syncAliases ?? []).union([id]) }
}

struct MachineLibrary: Codable, Equatable, Sendable {
    private(set) var machines: [MachineProfile] = []
    var selected: UUID?
    // Removing a machine locally must not erase another device or restore it on the next sync.
    private(set) var excludedReports: Set<UUID>?

    static func decode(_ data: Data) throws -> Self {
        let decoder = JSONDecoder()
        if var book = try? decoder.decode(Self.self, from: data) {
            guard !book.machines.isEmpty, Set(book.machines.map(\.id)).count == book.machines.count else { throw Transfer.Problem.invalid }
            for index in book.machines.indices {
                let archive = book.machines[index].archive
                guard !archive.isSample else { throw Transfer.Problem.invalid }
                book.machines[index].archive = try Transfer.validated(archive)
                if book.machines[index].nameRevision ?? 0 == 0 {
                    book.machines[index].name = MyAirImport.reportLabel(book.machines[index].name)
                }
            }
            return book
        }
        var book = Self()
        if let old = try? decoder.decode(AirSenseReport.self, from: data) {
            try book.add(old.archive, pairing: old.historyID)
        } else {
            try book.add(decoder.decode(Archive.self, from: data))
        }
        return book
    }

    func matching(_ archive: Archive, pairing: UUID?) -> [MachineProfile] {
        machines.filter {
            guard $0.pairing == pairing, $0.archive.source == archive.source, $0.archive.device == archive.device else { return false }
            if let key = archive.prismaID, let saved = $0.archive.prismaID {
                guard key == saved else { return false }
                // Summary-only updates carry floating day labels. Travel must not
                // change their day or create a second profile for the same unit.
                if !archive.nights.contains(where: { $0.timeline != nil }) ||
                   !$0.archive.nights.contains(where: { $0.timeline != nil }) { return true }
            }
            return $0.archive.zone == archive.zone
        }
    }

    func backupMatches(_ archive: Archive) -> [MachineProfile] {
        let exact = matching(archive, pairing: nil)
        if !exact.isEmpty { return exact }
        let related = machines.filter { $0.keepSeparate != true && Self.sameHistory($0.archive, archive) }
        return related.count == 1 ? related : []
    }

    // A pairing ID can change after forgetting a machine or restoring a backup.
    // Require matching complete, timed reports on multiple dates, with no
    // conflicting observations. Never infer identity from the model or dates.
    static func sameHistory(_ a: Archive, _ b: Archive) -> Bool {
        guard a.source == AirSenseSummary.source, b.source == a.source,
              a.device == b.device, a.zone == b.zone, a.mask == b.mask, a.supplies == b.supplies,
              a.awards == b.awards, a.streak == b.streak, a.best == b.best,
              !a.incomplete, !b.incomplete else { return false }
        let known = Dictionary(uniqueKeysWithValues: a.nights.map { ($0.day, $0) })
        var matches = 0
        for var night in b.nights {
            guard var old = known[night.day] else { continue }
            if (old.minutes == 0 && old.provisional == true && old.traces == nil && old.timeline?.isEmpty != false) ||
                (night.minutes == 0 && night.provisional == true && night.traces == nil && night.timeline?.isEmpty != false) { continue }
            if let left = old.traces, let right = night.traces, left != right { return false }
            old.traces = nil
            night.traces = nil
            let finished = old.provisional != true && night.provisional != true
            old.provisional = nil
            night.provisional = nil
            guard old == night else { return false }
            if finished, night.minutes > 0, !night.intervals.isEmpty { matches += 1 }
        }
        return matches >= 2
    }

    // Prefer the original profile ID (reminders, name, selection), but keep
    // the current Bluetooth pairing. Never run the user-facing deletion path.
    mutating func consolidate(activePairing: UUID) throws -> Bool {
        let active = machines.filter { $0.pairing == activePairing && $0.keepSeparate != true }
        guard active.count == 1, let current = active.first else { return false }
        let matches = machines.filter {
            $0.id != current.id && $0.keepSeparate != true && Self.sameHistory(current.archive, $0.archive)
        }
        guard matches.count == 1, let other = matches.first else { return false }
        let pair = machines.indices.filter { machines[$0].id == current.id || machines[$0].id == other.id }
        let first = pair[0], second = pair[1]
        let duplicate = machines[second]
        let base = duplicate.archive.device ?? duplicate.archive.source
        guard duplicate.name == base || (duplicate.name.hasPrefix(base + " ") &&
              Int(duplicate.name.dropFirst(base.count + 1)) != nil) else { return false }
        let combined = try Self.union(machines[first].archive, duplicate.archive)
        let aliases = machines[first].reportIDs.union(duplicate.reportIDs).subtracting([machines[first].id])
        machines[first].syncAliases = aliases.sorted { $0.uuidString < $1.uuidString }
        machines[first].archive = combined
        machines[first].pairing = activePairing
        if selected == duplicate.id { selected = machines[first].id }
        machines.remove(at: second)
        return true
    }

    private static func union(_ a: Archive, _ b: Archive) throws -> Archive {
        var merged = a.created > b.created ? a : b
        var days = Dictionary(uniqueKeysWithValues: a.nights.map { ($0.day, $0) })
        for var night in b.nights {
            if let prior = days[night.day] {
                if night.provisional == true && (prior.provisional != true || prior.minutes > night.minutes) {
                    var kept = prior
                    kept.traces = prior.traces ?? night.traces
                    days[night.day] = kept
                    continue
                }
                night.traces = night.traces ?? prior.traces
            }
            days[night.day] = night
        }
        merged.nights = days.values.sorted { $0.day < $1.day }
        return try Transfer.validated(merged)
    }

    @discardableResult
    mutating func add(_ archive: Archive, pairing: UUID? = nil, to target: UUID? = nil,
                      newProfile: Bool = false) throws -> ActivityDetail {
        try merge(archive, pairing: pairing, to: target, newProfile: newProfile, dashboard: false).detail
    }

    struct ImportPlan: Sendable {
        let book: MachineLibrary
        let machine: MachineProfile
        let detail: ActivityDetail
        let added: Int
        let updated: Int
        let unchanged: Int
        let replacements: [Night]
        var replacing: Night? { replacements.first }
    }

    // Review and commit use the same merge result. No save, alert or delivery during preview.
    func preview(_ report: Archive, pairing: UUID? = nil, target: UUID? = nil,
                 newProfile: Bool = false, dashboard: Bool = false, reviewedBatch: Bool = false) throws -> ImportPlan {
        guard !dashboard || (AirMiniDashboard.canExtend(report) && (1...(reviewedBatch ? 30 : 1)).contains(report.nights.count)) else {
            throw Transfer.Problem.invalid
        }
        if !newProfile {
            let matches = pairing == nil ? backupMatches(report) : matching(report, pairing: pairing)
            if let target {
                guard matches.contains(where: { $0.id == target }) else { throw Transfer.Problem.invalid }
            } else if matches.count > 1 { throw Transfer.Problem.invalid }
        }
        var next = self
        let result = try next.merge(report, pairing: pairing, to: target, newProfile: newProfile, dashboard: dashboard)
        guard let machine = next.machines.first(where: { $0.id == result.id }) else { throw Transfer.Problem.invalid }
        let before = machines.first { $0.id == result.id }?.archive.nights ?? []
        let old = Dictionary(uniqueKeysWithValues: before.map { ($0.day, $0) })
        let days = Set(report.nights.map(\.day))
        var added = 0, updated = 0
        for night in machine.archive.nights where days.contains(night.day) {
            if let prior = old[night.day] {
                if prior != night { updated += 1 }
            } else { added += 1 }
        }
        return ImportPlan(book: next, machine: machine, detail: result.detail, added: added, updated: updated,
                          unchanged: days.count - added - updated,
                          replacements: dashboard || report.source == TravelPAP.source ? machine.archive.nights.compactMap { row in
                              guard days.contains(row.day), let prior = old[row.day], row != prior else { return nil }
                              return dashboard || row.minutes < prior.minutes ? prior : nil
                          } : [])
    }

    private mutating func merge(_ archive: Archive, pairing: UUID?, to target: UUID?,
                                newProfile: Bool, dashboard: Bool) throws -> (detail: ActivityDetail, id: UUID) {
        guard !archive.isSample else { throw Transfer.Problem.invalid }
        let archive = try Transfer.validated(archive)
        let choices = matching(archive, pairing: pairing)
        let match = target.flatMap { id in choices.first { $0.id == id } } ?? (choices.count == 1 ? choices.first : nil)
        if !newProfile, let match, let index = machines.firstIndex(where: { $0.id == match.id }) {
            let previous = match.archive
            var merged = dashboard || previous.created > archive.created ? previous : archive
            if dashboard { merged.created = archive.created }
            var byDay = Dictionary(uniqueKeysWithValues: previous.nights.map { ($0.day, $0) })
            for var night in archive.nights {
                if let old = byDay[night.day] {
                    if dashboard {
                        night.dashboardEdit = old.dashboardEdit
                        if night != old {
                            night.dashboardEdit = archive.created
                            byDay[night.day] = night
                        }
                        continue
                    }
                    if AirMiniDashboard.canExtend(archive), old.dashboardEdit != night.dashboardEdit {
                        if (night.dashboardEdit ?? .distantPast) > (old.dashboardEdit ?? .distantPast) {
                            byDay[night.day] = night
                        }
                        continue
                    }
                    if archive.source == Prisma.source {
                        byDay[night.day] = archive.created >= previous.created ? Prisma.merge(old, night) : Prisma.merge(night, old)
                        continue
                    }
                    if old.airflow != nil && night.airflow == nil { continue }
                    if old.readingScope == .pdfChart && night.readingScope == .pdfChart {
                        if night.ahi == nil && old.minutes == night.minutes { night.ahi = old.ahi }
                        if old.minutes == night.minutes && old.ahi == nil && night.ahi != nil {
                            byDay[night.day] = night
                            continue
                        }
                    }
                    if archive.source == TravelPAP.source {
                        // A later download can correct a completed day, including its length.
                        // Shorter replacements are listed for confirmation in import review.
                        if archive.created >= previous.created {
                            byDay[night.day] = night.retainingTravelDetails(from: old)
                        }
                        continue
                    }
                    if archive.source == DreamStationLog.source, archive.created >= previous.created {
                        night = DreamStationLog.merging(night, with: old)
                    }
                    guard old.minutes <= night.minutes, old.provisional == true || night.provisional != true,
                          archive.created >= previous.created || night.minutes > old.minutes else { continue }
                    if archive.source == AirMiniLog.bluetoothSource {
                        night.retainAirMiniChannels(from: old)
                    }
                    if pairing != nil, archive.source == AirSenseSummary.source, old.traces != nil {
                        night.retainSamples(from: old)
                    }
                    if old.minutes == night.minutes, old.provisional == night.provisional,
                       (old.traces != nil && night.traces == nil || old.timeline != nil && night.timeline == nil) { continue }
                }
                byDay[night.day] = night
            }
            merged.nights = byDay.values.sorted { $0.day < $1.day }
            if archive.source == Prisma.source {
                merged.prismaID = archive.prismaID ?? previous.prismaID
                merged.zone = archive.nights.contains(where: { $0.timeline != nil }) ? archive.zone : previous.zone
            }
            if archive.airSenseCard != nil || archive.source == Prisma.source { _ = try Transfer.backup(merged) }
            machines[index].archive = try Transfer.validated(merged)
            return (.matched, match.id)
        } else {
            let candidates = machines.indices.filter {
                !newProfile && choices.isEmpty && machines[$0].keepSeparate != true &&
                machines[$0].pairing != pairing && Self.sameHistory(machines[$0].archive, archive)
            }
            if candidates.count == 1, let index = candidates.first {
                let reason: ActivityDetail = pairing == nil ? .matched : machines[index].pairing == nil ? .legacy : .newPairing
                machines[index].archive = try Self.union(machines[index].archive, archive)
                if let pairing { machines[index].pairing = pairing }
                return (reason, machines[index].id)
            }
            let label = (archive.device ?? archive.source).trimmingCharacters(in: .whitespacesAndNewlines)
            let base = label.isEmpty ? "Machine" : String(label.prefix(60))
            var name = base
            var suffix = 2
            while machines.contains(where: { $0.name == name }) {
                name = "\(base) \(suffix)"
                suffix += 1
            }
            let sameSource = machines.filter { $0.archive.source == archive.source && $0.archive.device == archive.device }
            let profile = MachineProfile(name: name, pairing: pairing, archive: archive, keepSeparate: newProfile ? true : nil)
            machines.append(profile)
            let detail: ActivityDetail
            if newProfile { detail = .separate }
            else if candidates.count > 1 || choices.count > 1 { detail = .ambiguous }
            else if sameSource.isEmpty { detail = .newMachine }
            else { detail = sameSource.contains { $0.archive.zone == archive.zone } ? .mismatch : .zone }
            return (detail, profile.id)
        }
    }

    mutating func customize(_ id: UUID, name: String, emblem: String, tint: String) {
        guard let index = machines.firstIndex(where: { $0.id == id }) else { return }
        rename(id, to: name)
        machines[index].emblem = emblem
        machines[index].tintName = tint
    }

    mutating func rename(_ id: UUID, to name: String) {
        let cleaned = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        guard !cleaned.isEmpty, let i = machines.firstIndex(where: { $0.id == id }) else { return }
        guard machines[i].name != cleaned else { return }
        machines[i].name = cleaned
        machines[i].nameRevision = (machines[i].nameRevision ?? 0) + 1
    }

    mutating func remove(_ id: UUID) {
        if let profile = machines.first(where: { $0.id == id }) {
            excludedReports = (excludedReports ?? []).union(profile.reportIDs)
        }
        machines.removeAll { $0.id == id }
        if selected == id { selected = nil }
    }

    // Preserve local selection and pairing even when the other device supplies more nights.
    mutating func mergeNearby(_ remote: NearbyReport, archive: Archive) throws {
        let ids = Set(remote.ids)
        let name = remote.revision == 0 ? MyAirImport.reportLabel(remote.name) : remote.name
        if let excludedReports, !excludedReports.isDisjoint(with: ids) { return }
        var matches = machines.indices.filter { !machines[$0].reportIDs.isDisjoint(with: ids) }
        if matches.isEmpty && !remote.separate {
            let related = machines.indices.filter { i in
                let local = machines[i]
                guard local.keepSeparate != true, local.archive.source == archive.source,
                      local.archive.device == archive.device, local.archive.zone == archive.zone else { return false }
                if let id = archive.prismaID, let localID = local.archive.prismaID { return id == localID }
                return local.archive.nights == archive.nights || Self.sameHistory(local.archive, archive)
            }
            if related.count == 1 { matches = related }
        }
        guard matches.count <= 1, let first = remote.ids.first else { throw NearbyFailure.conflict }
        guard let i = matches.first else {
            machines.append(MachineProfile(id: first, name: name, archive: archive,
                                           keepSeparate: remote.separate ? true : nil,
                                           syncAliases: remote.ids.count == 1 ? nil : Array(remote.ids.dropFirst()),
                                           nameRevision: remote.revision == 0 ? nil : remote.revision))
            return
        }
        var local = machines[i]
        local.archive = try NearbyReport.merge(local.archive, archive)
        let aliases = local.reportIDs.union(ids).subtracting([local.id])
        local.syncAliases = aliases.isEmpty ? nil : aliases.sorted { $0.uuidString < $1.uuidString }
        if remote.separate { local.keepSeparate = true }
        if (remote.revision, name) > (local.nameRevision ?? 0, local.name) {
            local.name = name
            local.nameRevision = remote.revision == 0 ? nil : remote.revision
        }
        machines[i] = local
    }

    func microChanges(_ archive: Archive, for id: UUID) throws -> Bool {
        guard archive.source == TranscendLog.source, !archive.incomplete else { throw Transfer.Problem.invalid }
        let plan = try preview(archive, target: id)
        return plan.added > 0 || plan.updated > 0
    }

    var current: Archive? { report(joinNoon: true) }

    // Keep the original unprefixed reminder IDs for the first machine.
    var reminderScope: String {
        guard let id = selected, id != machines.first?.id else { return "" }
        return id.uuidString + "-"
    }

    // Resolve a one-off view without changing the selection published to Watch and widgets.
    func viewing(_ machine: UUID?) -> Self? {
        var copy = self
        if let machine {
            let matches = machines.filter { $0.reportIDs.contains(machine) || $0.pairing == machine }
            guard matches.count == 1 else { return nil }
            copy.selected = matches[0].id
        } else { copy.selected = nil }
        return copy
    }

    // Build 29 could publish the imported row even after Bluetooth had moved
    // the noon interval. Match that snapshot once so an upgrade keeps the opt-in.
    func matchesLegacyWidget(_ widget: ScoreSnapshot) -> Bool {
        if report(joinNoon: false).map(widget.matchesSavedReport) == true { return true }
        guard selected == nil, machines.count > 1 else { return false }
        return report(joinNoon: true, reconcileImports: false).map(widget.matchesSavedReport) == true
    }

    func report(joinNoon: Bool, reconcileImports: Bool = true,
                sources: ((Day, [String]) -> Void)? = nil) -> Archive? {
        func view(_ machine: MachineProfile) -> Archive {
            joinNoon ? AirSenseSummary.nightly(machine.archive) : machine.archive
        }
        if let profile = machines.first(where: { $0.id == selected }) { return view(profile) }
        guard machines.count > 1 else { return machines.first.map(view) }
        var days = [Day: [(MachineProfile, Night)]]()
        var carries = [Day: [AirSenseSummary.NoonCarry]]()
        // Establish confirmed Bluetooth splits first, independent of import order.
        let reports = machines.map { machine in
            guard joinNoon && reconcileImports else { return view(machine) }
            return AirSenseSummary.nightly(machine.archive) { carry in
                carries[carry.day, default: []].append(carry)
            }
        }
        for (machine, archive) in zip(machines, reports) {
            let isMyAir = [MyAirAccount.source, MyAirImport.source, MyAirPDF.source].contains(archive.source)
            for (index, raw) in archive.nights.enumerated() {
                var night = raw
                if isMyAir, index > 0, let candidates = carries[raw.day],
                   archive.nights[index - 1].day == raw.day.advanced(-1), raw.timeline?.isEmpty != false {
                    let previous = archive.nights[index - 1].minutes
                    let matches = candidates.filter {
                        $0.previousMinutes == previous && (raw.minutes == $0.moved || raw.minutes == $0.dayMinutes ||
                            (raw.minutes > $0.moved && (raw.pairs ?? 0) > 1))
                    }
                    if let carry = matches.first, matches.allSatisfy({ $0 == carry }) {
                        // Bluetooth already includes the moved minutes and any later timed use.
                        if raw.minutes <= carry.dayMinutes { continue }
                        // A newer ZIP can also contain another session. Keep its remaining
                        // use, but never assign the full day's score to that session.
                        night = Night(day: raw.day, minutes: raw.minutes - carry.moved,
                                      ahi: raw.ahi, leak: raw.leak, pairs: raw.pairs.map { max(1, $0 - 1) },
                                      importedScope: .machineDay)
                    }
                }
                days[night.day, default: []].append((machine, night))
            }
        }
        let combined = days.keys.sorted().compactMap { day -> Night? in
            guard var entries = days[day] else { return nil }
            // Prefer measured reports to chart estimates even when a PDF bar is longer.
            if entries.contains(where: { $0.1.readingScope != .pdfChart && $0.1.minutes > 0 }) {
                entries.removeAll { $0.1.readingScope == .pdfChart }
            }
            // Add SD detail only when every interval matches one compatible
            // summary. AirSense 11 Bluetooth cannot describe an AirSense 10 night.
            let cards = entries.filter { $0.0.archive.airSenseCard != nil && $0.1.airflow != nil }
            for card in cards {
                let intervals = card.1.recordedIntervals
                guard !intervals.isEmpty, cards.count(where: { $0.1.recordedIntervals == intervals }) == 1 else { continue }
                let matches = entries.indices.filter { i in
                    let (machine, night) = entries[i]
                    let compatible = machine.archive.source == HMS.source ||
                        (card.0.archive.airSenseCard == .eleven && machine.archive.source == AirSenseSummary.source)
                    return compatible && night.minutes == card.1.minutes && night.recordedIntervals == intervals
                }
                if matches.count == 1, let i = matches.first {
                    var detailed = entries[i].1
                    detailed.airflow = card.1.airflow
                    if card.1.ahi != nil, detailed.noonAdjustment == nil { detailed.timeline = card.1.timeline }
                    let signals = detailed.traces ?? []
                    let names = Set(signals.map(\.name))
                    let extra = (card.1.traces ?? []).filter { !names.contains($0.name) }
                    if !extra.isEmpty { detailed.traces = signals + extra }
                    entries[i].1 = detailed
                    entries.removeAll { $0.0.id == card.0.id }
                }
            }
            let used = entries.filter { $0.1.minutes > 0 }
            // If the same night was imported twice, never double the usage.
            // A blank partial day must not hide another machine’s confirmed zero.
            guard let (profile, main) = entries.max(by: { left, right in
                if left.1.hasRecordedUsage != right.1.hasRecordedUsage { return right.1.hasRecordedUsage }
                return left.1.minutes < right.1.minutes
            }) else { return nil }
            sources?(day, used.isEmpty ? [profile.name] : used.map { $0.0.name })
            var result = main
            result.origin = profile.name
            result.originZone = profile.archive.zone
            guard used.count > 1 else { return result }
            let minutes = used.reduce(0) { $0 + $1.1.minutes }
            let spans = used.flatMap { $0.1.intervals }.sorted { $0.start < $1.start }
            guard minutes <= 1500, used.allSatisfy({ _, n in
                !n.intervals.isEmpty && abs(n.recordedIntervals.reduce(0) { $0 + $1.duration } / 60 - Double(n.minutes)) <= 1
            }), zip(spans, spans.dropFirst()).allSatisfy({ $0.end <= $1.start }) else {
                result.ambiguousUsage = true
                result.origin = profile.name + " · longest report"
                return result
            }
            // Only combine disjoint, timed sessions. Scores and percentile
            // leaks cannot be inferred from two daily statistics.
            let ahi = used.allSatisfy { $0.1.ahi != nil } ?
                used.reduce(0.0) { $0 + Double($1.1.minutes) * ($1.1.ahi ?? 0) } / Double(minutes) : nil
            let events = used.flatMap { $0.1.timeline ?? [] }.sorted { $0.time < $1.time }
            return Night(day: day, minutes: minutes, ahi: ahi, timeline: events,
                         provisional: used.contains { $0.1.provisional == true },
                         origin: used.map { $0.0.name }.joined(separator: " + "), originZone: profile.archive.zone,
                         noonAdjustment: used.compactMap { $0.1.noonAdjustment }.first { $0.end != nil },
                         airflow: used.compactMap { $0.1.airflow }.first)
        }
        return Archive(source: "All machines", created: machines.map(\.archive.created).max() ?? .now,
                       zone: TimeZone.current.identifier, nights: combined,
                       incomplete: machines.contains { $0.archive.incomplete })
    }
}
