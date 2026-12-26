import Foundation
import Observation
import CryptoKit

struct Outbox: Codable {
    struct Item: Codable {
        var event: HomeEvent
        var expires: Date
        var next: Date
        var failures = 0
    }
    var revision: UUID?
    var items = [Item]()
    var delivered: Data?
    var byMachine: [String: Data]?

    mutating func supersedeSession(_ machine: String?) {
        items.removeAll { $0.event.machine_id == machine && ($0.event.event_type == .started || $0.event.event_type == .ended) }
    }

    // Only the selected measurements and reporting date identify a nightly update.
    // Keep a digest after delivery instead of retaining an extra copy of the readings.
    static func fingerprint(_ event: HomeEvent) -> Data? {
        var normalized = event
        normalized.event_id = nil
        normalized.time = ""
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(normalized) else { return nil }
        return Data(SHA256.hash(data: data))
    }

    mutating func enqueue(_ original: HomeEvent, now: Date) {
        var event = original
        event.event_id = UUID()
        if event.event_type == .night {
            let prior = event.machine_id.map { byMachine?[$0] } ?? delivered
            guard let key = Self.fingerprint(original), prior != key,
                  !items.contains(where: { Self.fingerprint($0.event) == key }) else { return }
            items.removeAll { $0.event.machine_id == event.machine_id && $0.event.date == event.date }
        } else if event.event_type == .connection {
            // Link state and therapy state are independent. Only the latest
            // observation of each can still be delivered after a network outage.
            items.removeAll { $0.event.event_type == .connection && $0.event.machine_id == event.machine_id }
        } else {
            // A late "start" must never run after an observed stop, or vice versa.
            supersedeSession(event.machine_id)
        }
        items.append(Item(event: event, expires: now.addingTimeInterval(event.event_type == .night ? 86400 : 90), next: now))
        if items.count > 64 { items.removeFirst() }
    }
}

@MainActor @Observable final class HomeSharing: Identifiable {
    typealias Send = @Sendable (HomeSettings, HomeMessage) async throws -> Void
    nonisolated let id = UUID()
    private let persist: (HomeSettings?) throws -> Void
    private let transmit: Send
    private let file: URL?
    private(set) var settings: HomeSettings?
    private(set) var problem: HomeProblem?
    private(set) var status: String?
    private(set) var busy = false
    private var box = Outbox()
    var queued: Int { box.items.count }
    @ObservationIgnored private var immediate = [HomeMessage]()
    @ObservationIgnored private var worker: Task<Void, Never>?
    @ObservationIgnored private var timer: Task<Void, Never>?
    private var lastLive: Date?
    private var observedLink: Bool?
    private var linkKey: String?
    private var lastLinkSend: Date?

    enum TestResult: Equatable {
        case sending, sent(Date), pairing(String), failed(HomeProblem)
    }

    private(set) var testResults = [HomeTest: TestResult]()
    @ObservationIgnored private var testWorker: Task<Void, Never>?
    var testing: Bool { testResults.values.contains(.sending) }

    init(load: () throws -> HomeSettings?, persist: @escaping (HomeSettings?) throws -> Void,
         file: URL? = nil, transmit: @escaping Send) {
        self.persist = persist
        self.transmit = transmit
        self.file = file
        do {
            settings = try load()
            // Keep old entries editable. Never replay their queue to a new receiver.
            if settings?.unencrypted == true {
                cancel()
                problem = .insecure
                return
            }
            _ = try settings?.destination()
            box.revision = settings?.revision
        } catch { settings = nil; problem = .storage; ActivityHistory.shared.log(.home, .storage); return }
        if let file, FileManager.default.fileExists(atPath: file.path) {
            do {
                let saved = try JSONDecoder().decode(Outbox.self, from: Data(contentsOf: file))
                if saved.revision == settings?.revision {
                    box = saved
                    // A new process must re-establish Bluetooth before claiming a link.
                    box.items.removeAll { $0.event.event_type == .connection }
                }
            } catch { problem = .storage; ActivityHistory.shared.log(.home, .storage, route: settings?.route) }
        }
    }

    @discardableResult
    func save(_ new: HomeSettings?) -> Bool {
        do {
            var new = new
            _ = try new?.destination()
            // A rename leaves the receiver, its queue and delivery history untouched.
            if var renamed = settings, let new {
                renamed.nickname = new.nickname
                if renamed == new {
                    try persist(renamed)
                    settings = renamed
                    return true
                }
            }
            if let settings, settings.address != new?.address, let machines = new?.machines {
                new?.machines = machines.map { var route = $0; route.token = UUID(); return route }
            }
            if file != nil { new?.revision = UUID() }
            try persist(new)
            let resync = new?.sendConnection == true && (settings?.sendConnection != true ||
                settings?.machines != new?.machines || settings?.address != new?.address || settings?.route != new?.route ||
                box.items.contains { $0.event.event_type == .connection })
            cancel()
            settings = new
            box.revision = new?.revision
            ActivityHistory.shared.log(.home, new == nil ? .removed : .saved, route: new?.route, destination: new?.channel)
            if resync, let observedLink { connection(observedLink, refresh: true, key: linkKey) }
            return true
        } catch {
            ActivityHistory.shared.log(.home, route: new?.route, error: error)
            problem = error as? HomeProblem ?? .storage
            return false
        }
    }

    var pendingNightIDs: Set<UUID> {
        Set(box.items.filter { $0.event.event_type == .night }.compactMap { $0.event.event_id })
    }

    func withdrawNights(_ ids: Set<UUID>) {
        guard !pendingNightIDs.isDisjoint(with: ids) else { return }
        box.items.removeAll { $0.event.event_type == .night && $0.event.event_id.map(ids.contains) == true }
        store()
    }

    func installed(_ archive: Archive, key: String? = nil) {
        guard let settings, settings.sendNights,
              let event = HomeEvent(archive: AirSenseSummary.nightly(archive), fields: settings.fields)?.routed(settings, key: key), !event.summary.isEmpty else { return }
        enqueue(event)
    }

    // A fresh status after foregrounding can repair a missed delivery. Refresh
    // long-running links well before Home Assistant expires the sensor at 16h.
    func connection(_ connected: Bool, refresh: Bool = false, now: Date = .now, key: String? = nil) {
        let changed = observedLink != connected || linkKey != key
        linkKey = key
        observedLink = connected
        guard settings?.sendConnection == true else {
            if changed { ActivityHistory.shared.log(.skipped, .disabled, route: settings?.route, destination: settings?.channel,
                                                     subject: connected ? .connected : .disconnected) }
            return
        }
        if !changed, let lastLinkSend {
            let age = now.timeIntervalSince(lastLinkSend)
            guard age >= (refresh ? 15 : 4 * 3600) else { return }
        }
        lastLinkSend = now
        if let settings, let event = HomeEvent(connected: connected, now: now).routed(settings, key: key) { enqueue(event) }
    }

    func session(active: Bool, key: String? = nil, end: SessionEnd? = nil) {
        guard let settings else { return }
        let subject: DeliverySubject = active ? .started : .ended
        guard let event = HomeEvent(active ? .started : .ended).routed(settings, key: key) else {
            // A filtered stop must still cancel a delayed start for this same machine.
            // An unknown or excluded machine cannot cancel another machine’s queue.
            if let key, let match = settings.machines?.first(where: { $0.key == key }) {
                let count = box.items.count
                box.supersedeSession(match.token.uuidString)
                if count != box.items.count { store() }
            }
            ActivityHistory.shared.log(.skipped, route: settings.route, destination: settings.channel, skipReason: .machine, subject: subject)
            return
        }
        let decision = settings.sessionDecision(active: active, end: end)
        let enabled = decision != .off
        if decision == .forward {
            enqueue(event)
        } else {
            ActivityHistory.shared.log(.skipped, enabled ? nil : .disabled, route: settings.route, destination: settings.channel,
                                       skipReason: enabled ? .wake : nil, subject: subject)
            box.supersedeSession(event.machine_id)
            store()
        }
    }

    func live(_ reading: LiveReadings, key: String? = nil) {
        guard settings?.sendLive == true, !busy, lastLive.map({ reading.date.timeIntervalSince($0) >= 30 }) ?? true else { return }
        guard let settings, let event = HomeEvent(live: reading).routed(settings, key: key) else { return }
        lastLive = reading.date
        send(.event(event))
    }

    func cancel() {
        timer?.cancel()
        worker?.cancel()
        testWorker?.cancel()
        lastLinkSend = nil
        testResults.removeAll()
        box = Outbox(revision: settings?.revision)
        immediate.removeAll()
        busy = false
        problem = nil
        status = nil
        store()
    }

    private func store() {
        guard let file else { return }
        do { try LocalFile.save(box, to: file) }
        catch { problem = .storage; ActivityHistory.shared.log(.home, .storage, route: settings?.route) }
    }

    private func enqueue(_ event: HomeEvent) {
        guard settings?.unencrypted == false else { return }
        let oldID = box.items.last?.event.event_id
        let replaced = event.event_type == .connection && box.items.contains { $0.event.event_type == .connection && $0.event.machine_id == event.machine_id }
        box.enqueue(event, now: .now)
        let subject = DeliverySubject(.event(event))
        if oldID == box.items.last?.event.event_id {
            ActivityHistory.shared.log(.skipped, .unchanged, route: settings?.route, destination: settings?.channel, subject: subject)
        } else {
            ActivityHistory.shared.log(.queued, replaced ? .superseded : nil, route: settings?.route, destination: settings?.channel, subject: subject)
            store()
        }
        resume()
    }

    // Tests use the real transport, but must never flush pending updates, alter
    // deduplication, or replace the status of an automatic delivery.
    func sendTest(_ test: HomeTest) {
        guard let settings, !testing else { return }
        guard !settings.unencrypted else { testResults[test] = .failed(.insecure); return }
        testResults[test] = .sending
        testWorker = Task {
            guard !Task.isCancelled else { return }
            do {
                let message = HomeMessage.event(HomeEvent(simulating: test))
                ActivityHistory.shared.log(.simulation, .requested, route: settings.route, destination: settings.channel, subject: .init(message))
                try await transmit(settings, message)
                guard !Task.isCancelled else { return }
                ActivityHistory.shared.log(.simulation, .succeeded, route: settings.route, destination: settings.channel, subject: .init(message))
                testResults[test] = .sent(.now)
            } catch let code as HomePairingCode where test == .check && settings.route == .assistant {
                guard !Task.isCancelled else { return }
                testResults[test] = .pairing(code.digits)
            } catch {
                guard !Task.isCancelled else { return }
                ActivityHistory.shared.log(.simulation, route: settings.route, destination: settings.channel,
                                           subject: .init(.event(.init(simulating: test))), error: error)
                testResults[test] = .failed(error as? HomeProblem ?? .delivery)
            }
        }
    }

    // A manual send, snapshot or discovery change runs only on request.
    func send(_ message: HomeMessage) {
        guard settings?.unencrypted == false else { problem = .insecure; return }
        immediate.append(message)
        resume()
    }

    func resume(force: Bool = false) {
        guard let settings, !busy, !settings.unencrypted else { return }
        timer?.cancel()
        if force { for i in box.items.indices { box.items[i].next = .now } }
        prune()
        guard !immediate.isEmpty || box.items.contains(where: { $0.next <= .now }) else { schedule(); return }
        busy = true
        problem = nil
        status = nil
        worker = Task {
            while !Task.isCancelled {
                prune()
                let next: HomeMessage
                var id: UUID?
                if !immediate.isEmpty { next = immediate.removeFirst() }
                else if let item = box.items.first(where: { $0.next <= .now }) {
                    id = item.event.event_id
                    next = .event(item.event)
                } else { break }
                let subject = DeliverySubject(next)
                let start = ContinuousClock.now
                // High-rate live deliveries can otherwise crowd out the setup
                // and retry sequence. Always retain failures and recovery.
                if subject != .live {
                    DeveloperLog.shared.log(.queue, .pending, count: box.items.count + immediate.count)
                }
                if subject != .live { ActivityHistory.shared.log(.sending, route: settings.route, destination: settings.channel, subject: subject) }
                do {
                    try await transmit(settings, next)
                    if subject != .live || problem != nil {
                        DeveloperLog.shared.log(.send, .succeeded, since: start)
                    }
                    guard !Task.isCancelled else { return }
                    if let id { box.items.removeAll { $0.event.event_id == id } }
                    if subject != .live { ActivityHistory.shared.log(.sent, route: settings.route, destination: settings.channel, subject: subject) }
                    switch next {
                    case .event(let event):
                        if event.event_type == .night, id != nil {
                            if let machine = event.machine_id {
                                if box.byMachine == nil { box.byMachine = [:] }
                                box.byMachine?[machine] = Outbox.fingerprint(event)
                            } else { box.delivered = Outbox.fingerprint(event) }
                            // Don't let a failed older night replace a newer dashboard later.
                            box.items.removeAll { $0.event.machine_id == event.machine_id && ($0.event.date ?? "9999") < (event.date ?? "") }
                        }
                        status = event.event_type == .test ? String(localized: "Test sent. Check the receiving app.")
                            : String(localized: "Sent at ") + Date.now.formatted(date: .omitted, time: .shortened)
                    case .addSensors: status = String(localized: "Setup sent. Check MQTT in Home Assistant.")
                    case .removeSensors: status = String(localized: "Removal sent. Check Home Assistant.")
                    }
                } catch {
                    DeveloperLog.shared.log(.send, .failure(error), since: start)
                    guard !Task.isCancelled else { return }
                    status = nil
                    problem = error as? HomeProblem ?? .delivery
                    if let id, let i = box.items.firstIndex(where: { $0.event.event_id == id }), problem == .delivery {
                        let delay = min(3600, 5 << min(box.items[i].failures, 10))
                        box.items[i].next = Date.now.addingTimeInterval(Double(delay))
                        box.items[i].failures += 1
                        ActivityHistory.shared.log(.retry, route: settings.route, destination: settings.channel, subject: subject, error: error, delay: delay)
                    } else {
                        if let id { box.items.removeAll { $0.event.event_id == id } }
                        ActivityHistory.shared.log(.failed, route: settings.route, destination: settings.channel, subject: subject, error: error)
                    }
                }
                if id != nil { store() }
            }
            busy = false
            schedule()
        }
    }

    private func prune() {
        let now = Date.now
        let expired = box.items.filter { $0.expires <= now }
        guard !expired.isEmpty else { return }
        for item in expired {
            ActivityHistory.shared.log(.expired, route: settings?.route, destination: settings?.channel, subject: .init(.event(item.event)))
            if item.event.event_type == .connection { lastLinkSend = nil }
        }
        box.items.removeAll { $0.expires <= now }
        store()
    }

    private func schedule() {
        guard let date = box.items.map({ min($0.next, $0.expires) }).min() else { return }
        timer = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(max(0, date.timeIntervalSinceNow))) } catch { return }
            self?.resume()
        }
    }
}
