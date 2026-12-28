import SwiftUI
import UniformTypeIdentifiers
import WidgetKit

@MainActor @Observable final class Library {
    var archive: Archive?
    var candidate: Archive?
    var fileQueue: [URL] = []
    var cardModel: AirSenseCard.Model?
    var cardURL: URL?
    var cardDrop: NSItemProvider?
    var screenshotDrop: [NSItemProvider] = []
    var connection: Connection? {
        didSet {
            if oldValue == .micro || connection == .micro { refreshMicroSync() }
        }
    }
    var incoming: Archive?
    let airSense = AirSenseReader()
    let prisma = PrismaReader()

    func prismaProfile(_ key: String) -> MachineProfile? {
        let matches = book.machines.filter { $0.archive.source == Prisma.source && $0.archive.prismaID == key }
        return matches.count == 1 ? matches.first : nil
    }

    func savePrisma(_ report: Archive) -> Bool {
        guard prisma.automatic, canCommitAutomaticImport, !report.incomplete,
              let id = report.prismaID, id == prisma.pairedID,
              let target = prismaProfile(id), let plan = try? book.preview(report,target:target.id)
        else { return false }
        guard plan.added + plan.updated > 0 else { return true }
        do {
            try commit(plan.book)
            if let latest = plan.machine.archive.nights.last, latest.day == report.nights.last?.day,
               latest.minutes > 0, latest.day >= Day(local:.now).advanced(-1), latest.day <= Day(local:.now),
               target.archive.nights.last?.day != latest.day || target.archive.nights.last?.minutes != latest.minutes {
                NotificationSettings.shared.receivedNight(plan.machine.archive, machine:target.id)
                for destination in HomeHub.shared.destinations where
                    destination.settings?.machines?.contains(where: { $0.key == target.routeKey && $0.nights }) == true {
                    destination.installed(plan.machine.archive, key:target.routeKey)
                }
            }
            return true
        } catch { return false }
    }

    let micro = MicroReader()
    let microMonitor = MicroReader()
    var reconnectMicro = UserDefaults.standard.object(forKey: "micro.reconnect") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(reconnectMicro, forKey: "micro.reconnect")
            if !reconnectMicro { syncMicro = false }
        }
    }
    var syncMicro = UserDefaults.standard.bool(forKey: "micro.sync") {
        didSet {
            UserDefaults.standard.set(syncMicro, forKey: "micro.sync")
            if syncMicro { micro.stop() }
            else {
                do { try discardPendingMicro() }
                catch { ActivityHistory.shared.log(.micro, .failure(error), issue: .remove) }
            }
            refreshMicroSync()
        }
    }
    var microReview: UUID?
    var travelReview: TravelPAPReader.Checkpoint?
    private(set) var travelDevices = UserDefaults.standard.dictionary(forKey: "travelpap.devices") as? [String: Data] ?? [:] {
        didSet { UserDefaults.standard.set(travelDevices, forKey: "travelpap.devices") }
    }

    func travelPAP(_ device: UUID) -> (machine: MachineProfile, record: UInt32)? {
        for profile in book.machines where profile.archive.source == TravelPAP.source {
            if let data = travelDevices[profile.id.uuidString],
               let saved = try? JSONDecoder().decode(TravelPAPReader.Checkpoint.self, from: data),
               saved.device == device {
                let present = profile.archive.nights.contains { $0.travelPAP?.record == saved.maximum }
                return (profile, present ? saved.maximum : 0)
            }
        }
        return nil
    }

    var dreamStationReview: DreamStationReader.Checkpoint?
    private(set) var dreamStationDevices = UserDefaults.standard.dictionary(forKey: "dreamstation.devices") as? [String: Data] ?? [:] {
        didSet { UserDefaults.standard.set(dreamStationDevices, forKey: "dreamstation.devices") }
    }

    func dreamStation(_ device: UUID) -> (machine: UUID, checkpoint: DreamStationReader.Checkpoint)? {
        for profile in book.machines where profile.archive.source == DreamStationLog.source && profile.archive.zone == TimeZone.current.identifier {
            if let data = dreamStationDevices[profile.id.uuidString],
               let checkpoint = try? JSONDecoder().decode(DreamStationReader.Checkpoint.self, from: data),
               checkpoint.device == device { return (profile.id, checkpoint) }
        }
        return nil
    }

    var findMachine: UUID?
    // Core Bluetooth identifiers are local to this installation. Never put
    // them in MachineProfile, exports, nearby transfers or diagnostic logs.
    private(set) var microDevices = UserDefaults.standard.dictionary(forKey: "micro.devices") as? [String: String] ?? [:] {
        didSet { UserDefaults.standard.set(microDevices, forKey: "micro.devices") }
    }
    var nightMicro: UUID? {
        guard archive?.isSample == false else { return nil }
        // An in-flight read can continue through a refresh of the same
        // radius. A changed result will cancel it through MicroReconnect.
        if choosingMachine && !(micro.busy && machineCheck?.area == machineArea) { return nil }
        return machineRoute.micro
    }
    func microDevice(for machine: UUID) -> UUID? {
        microDevices[machine.uuidString].flatMap(UUID.init(uuidString:))
    }

    private var microTarget: MicroSync.Target? {
        guard reconnectMicro, syncMicro else { return nil }
        // The report can be protected during a Core Bluetooth relaunch.
        // Restore only the last known local binding until we can recheck it.
        let machine: UUID?
        if !UIApplication.shared.isProtectedDataAvailable && (archive == nil || notebook.unavailable) {
            machine = UserDefaults.standard.string(forKey: "micro.lastMachine").flatMap(UUID.init(uuidString:))
        } else if choosingMachine {
            // Never start a connection from yesterday's report while an
            // enabled radius is still being resolved.
            machine = microMonitor.monitored?.machine
        } else {
            machine = nightMicro
        }
        guard let machine, let device = microDevice(for: machine) else { return nil }
        return .init(machine: machine, device: device)
    }

    func refreshMicroSync() {
        let target = microTarget
        if !choosingMachine || !syncMicro {
            UserDefaults.standard.set(target?.machine.uuidString, forKey: "micro.lastMachine")
        }
        // Release the single Bluetooth link for manual setup and review.
        microMonitor.monitor(connection == .micro || microReview != nil ? nil : target, library: self)
    }

    // In-memory only. A successful link is not proof that a report was saved.
    struct MicroCheck {
        enum Result { case unchanged, staged, saved, failed }
        let machine: UUID
        let date = Date.now
        let result: Result
    }
    var microCheck: MicroCheck?
    private var pendingMicro: URL { file.deletingLastPathComponent().appending(path: "Micro-pending.json") }
    private var stagedMicro: (target: MicroSync.Target, end: Date)?

    private var canCommitAutomaticImport: Bool {
        UIApplication.shared.isProtectedDataAvailable && archive != nil && archive?.isSample != true &&
        candidate == nil && incoming == nil && !reading && !picking
    }

    private func saveMicro(_ plan: MachineLibrary.ImportPlan, report: Archive, notify: Bool) throws {
        try commit(plan.book)
        microCheck = MicroCheck(machine: plan.machine.id, result: .saved)
        ActivityHistory.shared.log(.micro, .saved)
        if notify { NotificationSettings.shared.receivedNight(report, machine: plan.machine.id) }
        receipt = Receipt(message: String(localized: "Report saved"))
    }

    func receivedMicro(_ report: Archive, from target: MicroSync.Target) {
        guard target == microTarget, target == microMonitor.monitored,
              let end = report.nights.last?.intervals.last?.end else { return }
        do {
            if archive != nil {
                guard let plan = try book.microUpdate(report, for: target.machine) else {
                    microCheck = MicroCheck(machine: target.machine, result: .unchanged)
                    ActivityHistory.shared.log(.micro, .unchanged)
                    return
                }
                if canCommitAutomaticImport {
                    try saveMicro(plan, report: report, notify: true)
                    return
                }
            }
            if let stagedMicro, stagedMicro.target == target, end <= stagedMicro.end { return }
            // Like AirSense, accept the read while locked without reducing
            // protection on the user's library. The log is cumulative.
            let notify = archive != nil && !UIApplication.shared.isProtectedDataAvailable
            let pending = MicroSync.Pending(target: target, report: report, notified: notify)
            try prepareDirectory()
            try JSONEncoder().encode(pending).write(to: pendingMicro, options: LocalFile.options(.completeFileProtectionUnlessOpen))
            stagedMicro = (target, end)
            microCheck = MicroCheck(machine: target.machine, result: .staged)
            ActivityHistory.shared.log(.micro, .staged)
            if notify { NotificationSettings.shared.receivedNight(report, machine: target.machine) }
        } catch {
            microCheck = MicroCheck(machine: target.machine, result: .failed)
            ActivityHistory.shared.log(.micro, .failure(error), issue: .save)
        }
    }

    private func discardPendingMicro() throws {
        if FileManager.default.fileExists(atPath: pendingMicro.path) {
            try FileManager.default.removeItem(at: pendingMicro)
        }
        stagedMicro = nil
    }

    private func collectMicro() {
        guard canCommitAutomaticImport, FileManager.default.fileExists(atPath: pendingMicro.path) else { return }
        do {
            let pending = try JSONDecoder().decode(MicroSync.Pending.self, from: Data(contentsOf: pendingMicro))
            // A protected read may have finished before crossing the radius.
            // Save it to its original binding even if a different machine is
            // now preferred, and never redirect it to the new machine.
            if syncMicro, reconnectMicro, microDevice(for: pending.target.machine) == pending.target.device,
               let plan = try book.microUpdate(pending.report, for: pending.target.machine) {
                try saveMicro(plan, report: pending.report, notify: !pending.notified)
            } else {
                microCheck = MicroCheck(machine: pending.target.machine, result: .unchanged)
                ActivityHistory.shared.log(.micro, .superseded)
            }
            try discardPendingMicro()
        } catch {
            if let stagedMicro { microCheck = MicroCheck(machine: stagedMicro.target.machine, result: .failed) }
            ActivityHistory.shared.log(.micro, .failure(error), issue: .save)
        }
    }

    let notebook: NotebookStore
    let nearby: NearbySync
    var showingNearby = false
    var walkthrough: GuideExample?
    var airSenseReview: AirSenseReport?
    private(set) var book = MachineLibrary() {
        didSet {
            if let paired = prisma.pairedID, oldValue.machines.contains(where: { $0.archive.prismaID == paired }),
               !book.machines.contains(where: { $0.archive.prismaID == paired }) {
                prisma.automatic = false
                prisma.stop()
            }
            missing = MissingReports(book)
            updateLunaReminder(loading: oldValue.machines.isEmpty)
        }
    }
    private(set) var missing = MissingReports(MachineLibrary())
    let machineLocation = MachineLocation()
    private var lastLunaReminder: LunaReminder?
    private func updateLunaReminder(loading: Bool = false) {
        let active = lunaReminder
        let removed = !book.machines.contains { $0.archive.lunaModel != nil && !$0.archive.isSample }
        guard loading || active != lastLunaReminder || removed else { return }
        lastLunaReminder = active
        NotificationSettings.shared.refreshLuna(active, removed: removed, loading: loading)
    }
    var machineCheck: MachineArea.Check? { didSet { updateLunaReminder() } }
    var dashboardEntry = false
    var importTarget: UUID?
    var makeNew = false
    var newPairing: UUID? { airSenseReview?.archive == candidate ? airSenseReview?.historyID : nil }
    var matches: [MachineProfile] {
        guard let candidate else { return [] }
        if let newPairing { return book.matching(candidate, pairing: newPairing) }
        let choices = book.backupMatches(candidate)
        if candidate.source == TravelPAP.source, let travelReview {
            if let saved = travelPAP(travelReview.device) {
                return choices.filter { $0.id == saved.machine.id }
            }
            return choices.filter { travelDevices[$0.id.uuidString] == nil }
        }
        if candidate.source == DreamStationLog.source, let dreamStationReview {
            if let saved = dreamStation(dreamStationReview.device) {
                return choices.filter { $0.id == saved.machine }
            }
            // A new peripheral cannot take over another machine's cursors.
            if choices.contains(where: { dreamStationDevices[$0.id.uuidString] != nil }) { return [] }
        }
        return choices
    }
    var importKey: String? {
        if let newPairing { return newPairing.uuidString }
        guard !makeNew else { return nil }
        let choices = matches
        return (choices.first { $0.id == importTarget } ?? (choices.count == 1 ? choices.first : nil))?.routeKey
    }

    var selectedKey: String? {
        if book.machines.count == 1 { return book.machines.first?.routeKey }
        return book.machines.first { $0.id == book.selected }?.routeKey
    }

    var watchShared = UserDefaults.standard.bool(forKey: "night.watch")
    var detailedWidgets = UserDefaults.standard.bool(forKey: "night.widgets")
    var revision = UUID()
    struct Receipt {
        let date = Date()
        let message: String
        var imported: ReportDestination?
    }
    private(set) var receipt: Receipt?
    // Value snapshots share unchanged arrays. No second medical record is written to disk.
    struct UndoImport {
        let previous: MachineLibrary
        let dreamStationDevices: [String: Data]
        let travelDevices: [String: Data]
        let source: String
        let count: Int
        let queued: Set<UUID>
    }
    private(set) var undoImport: UndoImport?
    @ObservationIgnored var celebratedDays = Set<Day>()
    let support = AppSupport(details: .current)
    let whatsNew = WhatsNew(version: AppDetails.current.version)
    struct Problem {
        let message: String
        let context: ReportContext
    }
    private(set) var problem: Problem?

    func failed(_ screen: AppScreen, _ issue: AppIssue, _ message: String) {
        problem = Problem(message: message, context: .init(screen: screen, issue: issue))
        ActivityHistory.shared.log(.error, issue: issue)
        support.encountered(issue)
    }

    func dismissProblem() { problem = nil }

    var reading = false
    var picking = false
    private(set) var saved = false {
        didSet {
            if !saved {
                UserDefaults.standard.removeObject(forKey: "workspace.lastDay")
                UserDefaults.standard.removeObject(forKey: "workspace.lastTab")
            }
        }
    }
    private(set) var widgetShared = false
    private let file: URL

    private func stagedReports() throws -> [URL] {
        let directory = file.deletingLastPathComponent()
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent == "AirSense.json" ||
                ($0.lastPathComponent.hasPrefix("AirSense-") && $0.pathExtension == "json") }
    }

    init(directory: URL = .applicationSupportDirectory) {
        file = directory.appending(path: "Therapy", directoryHint: .isDirectory).appending(path: "report.json")
        notebook = NotebookStore(directory: file.deletingLastPathComponent())
        nearby = NearbySync(directory: file.deletingLastPathComponent())
        prisma.library = self
        airSense.library = self
        nearby.library = self
    }

    private func loadReport() throws {
        let load = DeveloperLog.shared.begin(.load)
        do {
            book = try MachineLibrary.decode(Data(contentsOf: file))
            DeveloperLog.shared.finish(load, .restored, count: book.machines.count)
        } catch {
            DeveloperLog.shared.finish(load, .failure(error), issue: .open)
            throw error
        }
        ActivityHistory.shared.log(.library, .restored)
        if let pairing = airSense.historyID {
            var repaired = book
            do {
                if try repaired.consolidate(activePairing: pairing) {
                    try JSONEncoder().encode(repaired).write(to: file, options: nearby.reportOptions)
                    book = repaired
                    ActivityHistory.shared.log(.history, .duplicate)
                }
            } catch { ActivityHistory.shared.log(.history, .failed, issue: .save) }
        }
        archive = book.current
        try restoreSurfaces()
    }

    // A locked sync can update reports, but widget files still use Complete
    // protection. Reconcile them and the Watch on the next unlock.
    private static let pendingSurfaces = "nearby.refreshOnUnlock"
    private var needsSurfaceRestore = false

    private func restoreSurfaces() throws {
        guard UIApplication.shared.isProtectedDataAvailable else {
            needsSurfaceRestore = true
            revision = UUID()
            return
        }
        needsSurfaceRestore = false
        let pending = UserDefaults.standard.bool(forKey: Self.pendingSurfaces)
        if let record = archive, let published = ScoreStorage.shared?.load() {
            if pending || published.matchesSavedReport(record) || book.matchesLegacyWidget(published) { widgetShared = true }
            else { try revokeWidget() }
        }
        refreshSurfaces()
        if pending, let archive {
            NotificationSettings.shared.refreshCalendar(archive, machine: book.selected)
            refreshMissing()
            UserDefaults.standard.removeObject(forKey: Self.pendingSurfaces)
        }
    }

    func shareWatch(_ on: Bool) {
        if watchShared && !on { UserDefaults.standard.set(true, forKey: "watch.sent") }
        DeveloperLog.shared.log(.watch, on ? .enabled : .disabled)
        watchShared = on
        UserDefaults.standard.set(on, forKey: "night.watch")
        WatchBridge.shared.update(on ? PersonalSnapshot(archive) : nil)
    }

    func shareDetails(_ on: Bool) {
        do {
            guard let storage = ScoreStorage.shared else { throw CocoaError(.fileWriteNoPermission) }
            try storage.details(on ? PersonalSnapshot(archive) : nil)
            detailedWidgets = on
            UserDefaults.standard.set(on, forKey: "night.widgets")
            WidgetCenter.shared.reloadAllTimelines()
            ActivityHistory.shared.log(.widget, on ? .enabled : .disabled)
        } catch { failed(.library, .widget, String(localized: "Unlock this device to update the detailed widgets.")) }
    }

    private func refreshSurfaces() {
        let start = ContinuousClock.now
        defer { DeveloperLog.shared.log(.surfaces, .requested, since: start) }
        revision = UUID()
        if widgetShared { shareWidget(true) }
        if detailedWidgets { shareDetails(true) }
        WatchBridge.shared.update(watchShared ? PersonalSnapshot(archive) : nil)
    }

    var reminderScope: String {
        guard let id = book.selected, id != book.machines.first?.id else { return "" }
        return id.uuidString + "-"
    }

    private func commit(_ next: MachineLibrary, fromPeer: Bool = false) throws {
        let operation = DeveloperLog.shared.begin(.write, count: next.machines.count)
        guard (!saved || !book.machines.isEmpty), let current = next.current else {
            DeveloperLog.shared.finish(operation, .invalidReport, issue: .save)
            throw Transfer.Problem.invalid
        }
        do {
            try prepareDirectory()
            try JSONEncoder().encode(next).write(to: file, options: nearby.reportOptions)
            DeveloperLog.shared.finish(operation, .saved)
        } catch {
            DeveloperLog.shared.finish(operation, .failure(error), issue: .save)
            throw error
        }
        if DeveloperLog.shared.isRecording() {
            DeveloperLog.shared.log(.project, .ready, count: current.nights.filter { $0.noonAdjustment?.end != nil }.count, operation: operation)
        }
        if book.machines.contains(where: { previous in
            next.machines.first { $0.id == previous.id }?.archive.supplies != previous.archive.supplies
        }) { NotificationSettings.shared.removeReplacementDates() }
        if book.machines != next.machines { undoImport = nil }
        if !travelDevices.isEmpty {
            let retained = Set(next.machines.map { $0.id.uuidString })
            travelDevices = travelDevices.filter { retained.contains($0.key) }
        }
        if !dreamStationDevices.isEmpty {
            let retained = Set(next.machines.map { $0.id.uuidString })
            dreamStationDevices = dreamStationDevices.filter { retained.contains($0.key) }
        }
        if !microDevices.isEmpty {
            let retained = Set(next.machines.map { $0.id.uuidString })
            microDevices = microDevices.filter { retained.contains($0.key) }
        }
        book = next
        archive = current
        saved = true
        ActivityHistory.shared.log(.library, .saved)
        if UIApplication.shared.isProtectedDataAvailable {
            refreshSurfaces()
            NotificationSettings.shared.refreshCalendar(current, machine: next.selected)
            refreshMissing()
        } else {
            revision = UUID()
            UserDefaults.standard.set(true, forKey: Self.pendingSurfaces)
        }
        if !fromPeer { nearby.localReportChanged() }
        refreshMicroSync()
    }

    var canSyncNearby: Bool {
        !reading && !picking && candidate == nil && incoming == nil && archive?.isSample != true &&
        nearby.canReadReports &&
        (!book.machines.isEmpty || (!saved && !FileManager.default.fileExists(atPath: file.path)))
    }

    func installNearby(_ merged: MachineLibrary, basedOn revision: UUID) throws {
        // Reread the latest local snapshot on retry if an import or edit won the race.
        guard canSyncNearby, self.revision == revision else { throw NearbyFailure.busy }
        guard merged != book else { return }
        try commit(merged, fromPeer: true)
        ActivityHistory.shared.log(.history, .saved)
        // No HomeHub delivery, session events, import notices or review requests for replicas.
    }

    func change(_ edit: (inout MachineLibrary) -> Void) {
        var next = book
        edit(&next)
        guard next != book else { return }
        if next.machines.isEmpty { clear(); return }
        do {
            if next.machines.count < book.machines.count {
                HomeHub.shared.cancel()
                if book.machines.contains(where: { old in
                    old.pairing != nil && !next.machines.contains { $0.id == old.id }
                }) { airSense.setAutomatic(false); airSense.recordGraph = false }
            }
            let removed = Set(book.machines.map(\.id)).subtracting(next.machines.map(\.id))
            try commit(next)
            if !removed.isEmpty { notebook.update { $0.removeMachines(removed) } }
        } catch { failed(.library, .save, String(localized: "Couldn’t update the saved machines.")) }
    }

    /// Backfill gaps and finalized partials without replaying session transitions.
    func recover(_ result: AirSenseReport) throws -> Bool {
        guard !reading, candidate == nil, incoming == nil, archive?.isSample != true,
              !result.archive.incomplete, result.archive.source == AirSenseSummary.source else {
            ActivityHistory.shared.log(.sync, .deferred)
            return false
        }
        let old = book.matching(result.archive, pairing: result.historyID).first?.archive
        var next = book
        let decision = try next.add(result.archive, pairing: result.historyID)
        ActivityHistory.shared.log(.history, decision)
        guard let merged = next.matching(result.archive, pairing: result.historyID).first?.archive,
              merged.nights != old?.nights else { return false }
        try commit(next)
        if let latest = merged.latestForAlert, latest == result.archive.latestForAlert,
           latest != old?.latestForAlert, let end = latest.intervals.last?.end,
           (0...86400).contains(Date.now.timeIntervalSince(end)) {
            HomeHub.shared.installed(result.archive, key: result.historyID.uuidString)
            NotificationSettings.shared.receivedNight(result.archive, pairing: result.historyID)
        }
        support.didSaveImport(isSample: false)
        receipt = Receipt(message: String(localized: "You’re all caught up!"))
        return true
    }

    private func prepareDirectory() throws {
        try LocalFile.prepare(file.deletingLastPathComponent())
    }

    /// Migrate existing files too. A failed migration must not leave a
    /// partially opted-in library behind.
    func changeReportProtection(allowLocked: Bool, extra: [URL]) throws {
        let manager = FileManager.default
        let staged = try stagedReports()
        var changed: [(URL, FileProtectionType)] = []
        do {
            for url in [file] + extra + staged where manager.fileExists(atPath: url.path) {
                let original = try manager.attributesOfItem(atPath: url.path)[.protectionKey] as? FileProtectionType
                let standard: FileProtectionType = staged.contains(url) ? .completeUnlessOpen : .complete
                let target: FileProtectionType = allowLocked ? .completeUntilFirstUserAuthentication : standard
                try manager.setAttributes([.protectionKey: target], ofItemAtPath: url.path)
                changed.append((url, original ?? standard))
            }
        } catch {
            for (url, protection) in changed.reversed() {
                try? manager.setAttributes([.protectionKey: protection], ofItemAtPath: url.path)
            }
            throw error
        }
    }

    // Without explicit locked sync, a newly staged file can only be reopened after unlock.
    func stage(_ result: AirSenseReport) throws {
        try prepareDirectory()
        let url = file.deletingLastPathComponent().appending(path: "AirSense-\(UUID().uuidString).json")
        let protection: Data.WritingOptions = nearby.useLockedStorage
            ? .completeFileProtectionUntilFirstUserAuthentication : .completeFileProtectionUnlessOpen
        try JSONEncoder().encode(result).write(to: url, options: LocalFile.options(protection))
    }

    func collectNights() {
        defer {
            refreshMicroSync()
            collectMicro()
            prisma.resume()
        }
        if notebook.unavailable && UIApplication.shared.isProtectedDataAvailable { notebook.load() }
        guard nearby.canReadReports else {
            ActivityHistory.shared.log(.library, .locked)
            return
        }
        if archive != nil && UIApplication.shared.isProtectedDataAvailable &&
           (needsSurfaceRestore || UserDefaults.standard.bool(forKey: Self.pendingSurfaces)) {
            do { try restoreSurfaces() }
            catch { ActivityHistory.shared.log(.widget, .failed) }
        }
        if archive == nil, FileManager.default.fileExists(atPath: file.path) {
            saved = true
            do { try loadReport() }
            catch {
                failed(.library, .open, String(localized: "The saved report could not be opened. Try reopening the app or restoring a backup."))
                return
            }
        }
        guard candidate == nil, incoming == nil, !reading, archive?.isSample != true else { return }
        do {
            let files = try stagedReports()
            guard !files.isEmpty else { return }
            let results = try files.map { try JSONDecoder().decode(AirSenseReport.self, from: Data(contentsOf: $0)) }
            var next = book
            for result in results.sorted(by: { $0.archive.created < $1.archive.created }) {
                guard !result.archive.incomplete, result.archive.source == AirSenseSummary.source else {
                    throw Transfer.Problem.invalid
                }
                let decision = try next.add(result.archive, pairing: result.historyID)
                ActivityHistory.shared.log(.history, decision)
            }
            try commit(next)
            support.didSaveImport(isSample: false)
            for url in files { try FileManager.default.removeItem(at: url) }
            receipt = Receipt(message: String(localized: "You’re all caught up!"))
        } catch {
            failed(.library, .save, String(localized: "Couldn’t add the new AirSense night. Check your device’s free space and reopen OpenSnooze."))
        }
    }

    func read(_ url: URL) async {
        await read {
            try await Task.detached(priority: .userInitiated) {
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                return try Transfer.read(contentsOf: url)
            }.value
        }
    }

    func read(_ item: NSItemProvider, type: UTType) async {
        await read {
            try await withCheckedThrowingContinuation { continuation in
                // The provider's temporary file is only valid inside the callback.
                item.loadInPlaceFileRepresentation(forTypeIdentifier: type.identifier) { url, _, error in
                    guard let url else {
                        continuation.resume(throwing: error ?? Transfer.Problem.invalid)
                        return
                    }
                    continuation.resume(with: Result { try Transfer.read(contentsOf: url) })
                }
            }
        }
    }

    private func read(_ load: () async throws -> Archive) async {
        guard !reading, candidate == nil else { return }
        let operation = DeveloperLog.shared.begin(.file)
        ActivityHistory.shared.log(.file, .requested)
        reading = true
        defer { reading = false }
        do {
            candidate = try await load()
            ActivityHistory.shared.log(.file, .ready)
            DeveloperLog.shared.finish(operation, .ready, count: candidate?.nights.count)
        } catch {
            DeveloperLog.shared.finish(operation, .failure(error), issue: .file(error))
            failed(.files, .file(error), (error as? LocalizedError)?.errorDescription ??
                   String(localized: "Cannot open that file. Download it in Files and try again."))
        }
    }

    func didConnectMachine() {
        support.didConnectMachine(isSample: archive?.isSample == true)
    }

    func install(_ plan: MachineLibrary.ImportPlan, revision reviewed: UUID, shareWithHome: Bool) -> Bool {
        let operation = DeveloperLog.shared.begin(.install)
        guard reviewed == revision, let record = candidate, !record.isSample, !record.nights.isEmpty else {
            DeveloperLog.shared.finish(operation, .superseded)
            return false
        }
        do {
            let key = importKey
            let previous = book
            let priorTravel = travelDevices
            let priorDevices = dreamStationDevices
            let next = plan.book
            if let travelReview, record.source == TravelPAP.source {
                travelDevices = try travelReview.saving(
                    to: plan.machine.id, replacing: travelPAP(travelReview.device)?.machine.id,
                    in: priorTravel
                ) { try commit(next) }
            } else if let dreamStationReview, record.source == DreamStationLog.source {
                dreamStationDevices = try dreamStationReview.saving(
                    to: plan.machine.id, replacing: dreamStation(dreamStationReview.device)?.machine,
                    in: priorDevices
                ) { try commit(next) }
            } else { try commit(next) }
            if let microReview, record.source == TranscendLog.source {
                microDevices[plan.machine.id.uuidString] = microReview.uuidString
            }
            ActivityHistory.shared.log(.history, plan.detail)
            ActivityHistory.shared.log(newPairing == nil ? .imported : .synced)
            support.didSaveImport(isSample: false)
            receipt = Receipt(message: record.incomplete ? String(localized: "Available nights saved") :
                                newPairing == nil ? String(localized: "Report saved") : String(localized: "You’re all caught up!"))
            if let day = (AirSenseSummary.nightly(record).latestForAlert ?? record.nights.last)?.day {
                receipt?.imported = .night(day, machine: plan.machine.id)
            }
            if record.source != MyAirAccount.source, record.nights.last?.readingScope != .pdfChart,
               record.airSenseCard == nil, record.lunaModel == nil, record.source != TravelPAP.source, record.source != Prisma.source, !(dashboardEntry && record.nights.count > 1) {
                NotificationSettings.shared.receivedNight(record, pairing: newPairing, machine: plan.machine.id)
            }
            let destinations = HomeHub.shared.destinations
            let prior = Set(destinations.flatMap { $0.pendingNightIDs })
            if shareWithHome { HomeHub.shared.installed(record, key: key) }
            undoImport = nil
            if next.machines != previous.machines || priorDevices != dreamStationDevices || priorTravel != travelDevices {
                undoImport = UndoImport(previous: previous, dreamStationDevices: priorDevices, travelDevices: priorTravel,
                                        source: record.device ?? record.source, count: record.nights.count,
                                        queued: Set(destinations.flatMap { $0.pendingNightIDs }).subtracting(prior))
            }
        } catch {
            DeveloperLog.shared.finish(operation, .failure(error), issue: .save)
            ActivityHistory.shared.log(.error, issue: .save)
            support.encountered(.save)
            return false
        }
        DeveloperLog.shared.finish(operation, .saved, count: plan.added + plan.updated)
        candidate = nil
        return true
    }

    func undoLastImport() {
        guard let undo = undoImport, !reading, candidate == nil, incoming == nil,
              UIApplication.shared.isProtectedDataAvailable else { return }
        let operation = DeveloperLog.shared.begin(.undo)
        let removed = Set(book.machines.map { $0.id }).subtracting(undo.previous.machines.map { $0.id })
        do {
            if undo.previous.machines.isEmpty {
                // First import. Keep the pairing, journal and all unrelated settings.
                if detailedWidgets { try ScoreStorage.shared?.details(nil) }
                try revokeWidget()
                try FileManager.default.removeItem(at: file)
                archive = nil
                support.cancelPendingReview()
                book = undo.previous
                microDevices = [:]
                refreshMicroSync()
                saved = false
                revision = UUID()
                WatchBridge.shared.update(nil)
                NotificationSettings.shared.removeReplacementDates()
            } else {
                try commit(undo.previous)
            }
            if !removed.isEmpty { notebook.update { $0.removeMachines(removed) } }
            dreamStationDevices = undo.dreamStationDevices
            travelDevices = undo.travelDevices
            for home in HomeHub.shared.destinations { home.withdrawNights(undo.queued) }
            NotificationSettings.shared.withdrewImport()
            if let archive {
                NotificationSettings.shared.refreshCalendar(archive, machine: book.selected)
                refreshMissing()
            }
            undoImport = nil
            receipt = Receipt(message: String(localized: "Import undone"))
            DeveloperLog.shared.finish(operation, .succeeded)
        } catch {
            DeveloperLog.shared.finish(operation, .failure(error), issue: .save)
            failed(.library, .save, String(localized: "Couldn’t undo the import. Your saved report is still here."))
        }
    }

    func clear(stopSharing: Bool = false) {
        guard nearby.setLockedEnabled(false) else {
            failed(.library, .remove, String(localized: "Couldn’t turn off locked sync. Unlock this device and try again."))
            return
        }
        do {
            if stopSharing {
                try HomeHub.shared.stopSharing()
                try airSense.stopAndDisableMonitoring()
                airSense.liveEnabled = false
            }
            airSense.recordGraph = false
            if airSense.automatic { airSense.setAutomatic(false) }
            guard !airSense.automatic else { throw AirSenseError.storage }
            try prisma.forget()
            try notebook.clear()
            try discardPendingMicro()
            for url in try stagedReports() { try FileManager.default.removeItem(at: url) }
            if saved {
                if detailedWidgets { try ScoreStorage.shared?.details(nil) }
                try revokeWidget()
                try FileManager.default.removeItem(at: file)
            }
            if nearby.enabled { nearby.setEnabled(false) }
            UserDefaults.standard.removeObject(forKey: Self.pendingSurfaces)
            NotificationSettings.shared.pending = nil
            NotificationSettings.shared.removeReportAndReminders()
            HomeHub.shared.cancel()
            ActivityHistory.shared.clear()
            DeveloperLog.shared.clear()
            #if OVERNIGHT_TEST
            BedsideBattery.shared.clear()
            #endif
            shareWatch(false)
            detailedWidgets = false
            UserDefaults.standard.set(false, forKey: "night.widgets")
            UserDefaults.standard.set(false, forKey: "night.shortcuts")
            saved = false
            support.cancelPendingReview()
            celebratedDays.removeAll()
            receipt = nil
            undoImport = nil
            book = MachineLibrary()
            syncMicro = false
            micro.stop()
            microDevices = [:]
            travelDevices = [:]
            travelReview = nil
            dreamStationDevices = [:]
            dreamStationReview = nil
            microReview = nil
            airSenseReview = nil
            archive = nil
            candidate = nil
        } catch {
            failed(.library, .remove, String(localized: "The report could not be removed. Unlock this device and try again."))
        }
    }

    func shareWidget(_ enabled: Bool) {
        guard saved, let archive, let snapshot = ScoreSnapshot(archive: archive) else { return }
        do {
            if enabled {
                guard let store = ScoreStorage.shared else {
                    failed(.library, .widget, String(localized: "The widget needs an app signed with the shared App Group."))
                    return
                }
                try store.save(snapshot)
                widgetShared = true
                ActivityHistory.shared.log(.widget, .saved)
                WidgetCenter.shared.reloadAllTimelines()
            } else {
                try revokeWidget()
            }
        } catch {
            failed(.library, .widget, String(localized: "Unable to change widget sharing. Unlock your device and try again."))
        }
    }

    private func revokeWidget() throws {
        if let store = ScoreStorage.shared { try store.remove() }
        else if widgetShared { throw CocoaError(.fileWriteNoPermission) }
        widgetShared = false
        WidgetCenter.shared.reloadAllTimelines()
    }
}
