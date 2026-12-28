import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

enum HomeProblem: Error, LocalizedError {
    case duplicate, address, webhook, broker, insecure, storage, delivery, rejected, unconfirmed

    var errorDescription: String? {
        switch self {
        case .duplicate: String(localized: "This webhook is already connected.")
        case .address: String(localized: "Enter a complete address. Leave out usernames, passwords and fragments.")
        case .webhook: String(localized: "Copy the full webhook address from Home Assistant, including /api/webhook/ and its secret ID.")
        case .broker: String(localized: "Enter mqtts:// followed by your broker’s name and port. Keep the username and password in their own fields.")
        case .insecure: String(localized: "Sharing is paused. Use an HTTPS webhook or an MQTTS broker to protect your information, even at home.")
        case .storage: String(localized: "Couldn’t access this connection in Keychain. Unlock this device and try again.")
        case .delivery: String(localized: "Couldn’t send. Check your network, address and access settings.")
        case .rejected: String(localized: "The server didn’t accept the message. Check the address and allow JSON POST requests.")
        case .unconfirmed: String(localized: "Home Assistant replied without confirming delivery. Check the phone’s Update time in Home Assistant or your automation’s trace before sending again.")
        }
    }
}

// A pairing challenge is only valid for an explicit Home Assistant connection
// check. Never include the short-lived code in diagnostic logs or the outbox.
struct HomePairingCode: Error {
    let digits: String

    init?(route: HomeRoute, event: HomeEvent, status: Int, header: String?) {
        guard route == .assistant, event.event_type == .test, event.simulated == true,
              status == 202, let header, header.utf8.count == 6,
              header.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
        digits = header
    }
}

enum HomeRoute: String, Codable, CaseIterable, Identifiable, Sendable {
    case assistant = "Home Assistant", mqtt = "MQTT", webhook = "Other webhook"
    var id: Self { self }

    func responseProblem(status: Int, mimeType: String?) -> HomeProblem? {
        if [408, 429].contains(status) || status >= 500 { return .delivery }
        guard (200...299).contains(status), mimeType != "text/html" else { return .rejected }
        // Home Assistant also returns 200 for unknown or blocked webhooks.
        // Only the integration's 204 receipt confirms acceptance. Never replay
        // ambiguous replies since a direct automation may have already run.
        if self == .assistant && status != 204 { return .unconfirmed }
        return nil
    }
}

enum HomeMetric: String, CaseIterable, Identifiable, Codable, Sendable {
    case usage = "Usage time", ahi = "AHI", leak = "Leak", score = "Score", mask = "Mask on/off"
    var id: Self { self }
}

// The local key never enters a payload. Each receiver gets its own random identifier.
struct MachineRoute: Codable, Equatable, Sendable {
    let key: String
    let type: String
    var token = UUID()
    var nights = true
    var sessions = true
    var readings = true
    // Older destinations shared a single switch for each pair. Preserve that
    // choice until someone explicitly changes the corresponding event.
    var starts: Bool?
    var stops: Bool?
    var connections: Bool?
    var live: Bool?
    var allowStart: Bool { get { starts ?? sessions } set { starts = newValue } }
    var allowEnd: Bool { get { stops ?? sessions } set { stops = newValue } }
    var allowConnections: Bool { get { connections ?? readings } set { connections = newValue } }
    var allowLive: Bool { get { live ?? readings } set { live = newValue } }
}

extension MachineProfile {
    var routeKey: String { (pairing ?? id).uuidString }
    var modelType: String {
        if let model = archive.lunaModel { return model.modelType }
        return switch archive.source {
        case AirSenseSummary.source: "airsense_11"
        case AirSenseCard.Model.ten.source: AirSenseCard.Model.ten.modelType
        case HMS.source: "hms_cpap"
        case TranscendLog.source: TranscendLog.device
        case DreamStationLog.source: DreamStationLog.model
        case Prisma.source: Prisma.modelType
        case TravelPAP.source: TravelPAP.modelType
        default: archive.source.hasPrefix("AirMini") ? "airmini" : "other"
        }
    }
}

struct HomeSettings: Codable, Equatable, Sendable {
    var route: HomeRoute = .assistant
    var address = ""
    var username = ""
    var password = ""
    var fields: Set<HomeMetric> = [.usage, .ahi, .leak]
    var sendNights = false
    var sendStart = false
    var sendEnd = false
    var sendLive: Bool?
    var sendConnection: Bool?
    var machines: [MachineRoute]?
    var wakeWindow: WakeWindow?
    var revision: UUID?
    var nickname: String?
    var label: String { nickname.flatMap { $0.isEmpty ? nil : $0 } ?? route.localizedTitle }
    // Separate publishers on the same broker without disclosing any device identifier.
    private(set) var channel = String(UUID().uuidString.prefix(12)).lowercased().replacingOccurrences(of: "-", with: "")
    var baseTopic: String { "opensnooze/" + channel }
    var discoveryTopic: String { "homeassistant/device/opensnooze_\(channel)/config" }

    func validateUnique(in others: [HomeSettings]) throws {
        let url = try destination()
        guard route == .mqtt || !others.contains(where: {
            $0.channel != channel && $0.route != .mqtt && (try? $0.destination()) == url
        }) else { throw HomeProblem.duplicate }
    }

    /// Accept a single Home Assistant webhook, never general links or encoded path separators.
    static func pairingAddress(from code: String) -> String? {
        let address = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard address.utf8.count <= 2048,
              let url = try? HomeSettings(route: .assistant, address: address).destination(),
              let token = url.path(percentEncoded: true).split(separator: "/").last,
              token.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") })
        else { return nil }
        return address
    }

    func destination() throws -> URL {
        let input = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: input, encodingInvalidCharacters: false),
              !input.contains("\\"), let scheme = url.scheme?.lowercased(),
              let host = url.host?.lowercased(), !host.isEmpty, !host.contains("%"),
              url.user == nil, url.password == nil, url.fragment == nil,
              (1...65535).contains(url.port ?? 1) else { throw HomeProblem.address }
        if route == .mqtt {
            guard ["mqtt", "mqtts"].contains(scheme), url.query == nil,
                  url.path.isEmpty || url.path == "/",
                  !username.isEmpty || password.isEmpty,
                  !username.contains("\0"), username.utf8.count <= 1024,
                  password.utf8.count <= 4096 else { throw HomeProblem.broker }
        } else {
            guard ["http", "https"].contains(scheme) else { throw HomeProblem.address }
            if route == .assistant {
                let path = url.path(percentEncoded: true)
                let prefix = host == "hooks.nabu.casa" && scheme == "https" ? "/" : "/api/webhook/"
                let token = path.dropFirst(prefix.count)
                guard path.hasPrefix(prefix), !token.isEmpty, token != ".", token != "..",
                      !token.contains("/"), url.query == nil else { throw HomeProblem.webhook }
            }
        }
        guard scheme == "mqtts" || scheme == "https" else { throw HomeProblem.insecure }
        return url
    }

    mutating func disableSharing() {
        sendNights = false
        sendStart = false
        sendEnd = false
        sendLive = false
        sendConnection = false
        revision = UUID()
    }

    var unencrypted: Bool {
        let scheme = URLComponents(string: address.trimmingCharacters(in: .whitespacesAndNewlines))?.scheme?.lowercased()
        return scheme == "http" || scheme == "mqtt"
    }
}

// Only these fields can leave the device. A session event never inherits a saved night.
struct HomeEvent: Codable, Equatable, Sendable {
    enum Kind: String, CaseIterable, Codable, Sendable {
        case connection, live, test, night = "night_saved", started = "session_started", ended = "session_ended"
    }

    private(set) var version = 1
    let event_type: Kind
    var time: String
    var event_id: UUID?
    private(set) var machine_id: String?
    private(set) var machine_type: String?

    func routed(_ settings: HomeSettings, key: String?) -> Self? {
        guard let machines = settings.machines else { return self }
        guard let key, let route = machines.first(where: { $0.key == key }) else { return nil }
        switch event_type {
        case .night: guard route.nights else { return nil }
        case .started: guard route.allowStart else { return nil }
        case .ended: guard route.allowEnd else { return nil }
        case .connection: guard route.allowConnections else { return nil }
        case .live: guard route.allowLive else { return nil }
        case .test: return self
        }
        var result = self
        result.machine_id = route.token.uuidString
        result.machine_type = route.type
        return result
    }
    private(set) var simulated: Bool?
    private(set) var connected: Bool?
    private(set) var pressure_cm_h2o: Double?
    private(set) var live_leak_l_min: Double?
    private(set) var respiratory_rate: Double?
    private(set) var tidal_volume_ml: Double?
    private(set) var minute_ventilation_l_min: Double?

    init(connected: Bool, now: Date = .now) {
        self.init(.connection, now: now)
        self.connected = connected
    }

    init(live: LiveReadings) {
        self.init(.live, now: live.date)
        pressure_cm_h2o = live.pressure
        live_leak_l_min = live.leak
        respiratory_rate = live.rate
        tidal_volume_ml = live.tidal
        minute_ventilation_l_min = live.ventilation
    }
    private(set) var date: String?
    private(set) var partial: Bool?
    private(set) var usage_minutes: Int?
    private(set) var ahi: Double?
    private(set) var leak_l_min: Double?
    private(set) var total_leak_l_min: Double?
    private(set) var score: Int?
    private(set) var score_source: ScoreSource?
    private(set) var reading_scope: Night.ReadingScope?
    private(set) var mask_count: Int?

    init(_ kind: Kind, now: Date = .now) {
        event_type = kind
        time = now.ISO8601Format()
    }

    init?(archive: Archive?, fields: Set<HomeMetric>, now: Date = .now) {
        guard let archive, archive.source != MyAirAccount.source, let night = archive.latestForAlert, night.readingScope != .pdfChart, !fields.isEmpty else { return nil }
        self.init(.night, now: now)
        date = night.day.iso
        partial = night.provisional == true || archive.incomplete
        if fields.contains(.usage) { usage_minutes = night.minutes }
        if fields.contains(.ahi) { ahi = night.ahi }
        if fields.contains(.leak) {
            if night.totalLeak == true { total_leak_l_min = night.leak }
            else { leak_l_min = night.leak }
        }
        if fields.contains(.score), let points = night.score {
            score = points
            score_source = night.scoreSource
        }
        if ahi != nil || leak_l_min != nil || score != nil { reading_scope = night.readingScope }
        if fields.contains(.mask) { mask_count = night.pairs }
    }

    var summary: [String] {
        var lines = [String]()
        if let usage_minutes { lines.append(String(localized: "Usage \(Measure.usage.format(Double(usage_minutes)))")) }
        if let ahi { lines.append("AHI " + ahi.formatted()) }
        if let leak_l_min { lines.append(String(localized: "Leak \(leak_l_min.formatted()) L/min")) }
        if let total_leak_l_min { lines.append(String(localized: "Total leak \(total_leak_l_min.formatted()) L/min")) }
        if let score { lines.append("\(score_source?.label ?? String(localized: "Score")) \(score)") }
        if let reading_scope {
            lines.append(reading_scope == .weightedNoon ? String(localized: "Noon split · rates combined, leak from first report") : String(localized: "Noon split · rates and leak from machine day"))
        }
        if let mask_count { lines.append(String(localized: "Mask on/off \(mask_count)")) }
        return lines
    }

    func request(to settings: HomeSettings) throws -> URLRequest {
        try Self.webhook(settings, id: event_id, message: self)
    }

    fileprivate static func webhook(_ settings: HomeSettings, id: UUID?, message: some Encodable) throws -> URLRequest {
        guard settings.route != .mqtt else { throw HomeProblem.address }
        var request = URLRequest(url: try settings.destination(), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let id { request.setValue(id.uuidString, forHTTPHeaderField: "Idempotency-Key") }
        request.httpBody = try JSONEncoder().encode(message)
        return request
    }

    fileprivate static func deliver(_ request: URLRequest) async throws -> HTTPURLResponse {
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.urlCache = nil
        config.timeoutIntervalForResource = 15
        let client = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { client.invalidateAndCancel() }
        try Task.checkCancellation()
        #if canImport(FoundationNetworking)
        let (_, response) = try await client.data(for: request)
        #else
        let (_, response) = try await client.bytes(for: request)
        #endif
        guard let http = response as? HTTPURLResponse else { throw HomeProblem.delivery }
        return http
    }

    func post(to settings: HomeSettings) async throws {
        let http = try await Self.deliver(request(to: settings))
        if http.mimeType != "text/html",
           let code = HomePairingCode(route: settings.route, event: self, status: http.statusCode,
                                      header: http.value(forHTTPHeaderField: "X-OpenSnooze-Pairing-Code")) {
            throw code
        }
        let problem = settings.route.responseProblem(status: http.statusCode, mimeType: http.mimeType)
        if event_type != .live || problem != nil {
            let detail: ActivityDetail? = http.mimeType == "text/html" ? .html : problem == .unconfirmed ? .unconfirmed : nil
            await ActivityHistory.shared.log(.response, detail,
                                             route: settings.route, destination: settings.channel, subject: .init(.event(self)), http: http.statusCode)
        }
        if let problem { throw problem }
    }
}

// A separate, one-shot envelope. Never put a replay into the automatic outbox.
struct SessionHistory: Encodable, Sendable {
    struct Interval: Encodable, Sendable {
        let start: String
        let end: String
    }

    let version = 1
    let event_type = "session_history"
    let source = "machine"
    let event_id = UUID()
    let historical = true
    let replay_live: Bool
    let sessions: [Interval]
    let machine_id: String?
    let machine_type: String?
    let time: String

    static func intervals(_ night: Night, now: Date = .now) -> [DateInterval] {
        guard night.minutes > 0, night.readingScope != .pdfChart,
              let lastChange = night.timeline?.last(where: { !$0.kind.breathing }),
              [.therapyStop, .maskOff, .powerOff].contains(lastChange.kind) else { return [] }
        let spans = night.intervals
        guard let first = spans.first, let last = spans.last, spans.count <= 32,
              last.end <= now, last.end.timeIntervalSince(first.start) <= 36 * 3600,
              zip(spans, spans.dropFirst()).allSatisfy({ $0.end <= $1.start }) else { return [] }
        return spans
    }

    static func route(_ profile: MachineProfile, _ settings: HomeSettings) -> HomeEvent? {
        let key = profile.archive.source == HMS.source ? "hms-live" : profile.routeKey
        guard settings.route == .assistant, !profile.archive.isSample, profile.archive.source != MyAirAccount.source,
              HomeEvent(.ended).routed(settings, key: key) != nil else { return nil }
        return HomeEvent(.started).routed(settings, key: key)
    }

    static func liveBlock(_ profile: MachineProfile, _ night: Night, _ settings: HomeSettings,
                          minimum: Int, grace: Int) -> String? {
        guard settings.sendStart && settings.sendEnd else {
            return String(localized: "Turn on Session started and Session ended for this destination to run routines.")
        }
        let preview = RoutineReplay(machine: profile, night: night, settings: settings, minimum: minimum, grace: grace)
        guard let start = preview.steps.first, let stop = preview.steps.last, start.active, !stop.active else {
            return String(localized: "This night doesn’t have a complete session that meets your start delay.")
        }
        for step in [start, stop] where step.decision != .forward {
            return step.decision.message + String(localized: ". You can still save the times to your calendar.")
        }
        return nil
    }

    init?(profile: MachineProfile, night: Night, settings: HomeSettings, live: Bool,
          minimum: Int, grace: Int, now: Date = .now) {
        guard let route = Self.route(profile, settings),
              !live || Self.liveBlock(profile, night, settings, minimum: minimum, grace: grace) == nil else { return nil }
        let spans = Self.intervals(night, now: now)
        guard !spans.isEmpty else { return nil }
        sessions = spans.map { Interval(start: $0.start.ISO8601Format(), end: $0.end.ISO8601Format()) }
        machine_id = route.machine_id
        machine_type = route.machine_type
        replay_live = live
        time = now.ISO8601Format()
    }

    func request(to settings: HomeSettings) throws -> URLRequest {
        guard settings.route == .assistant else { throw HomeProblem.address }
        return try HomeEvent.webhook(settings, id: event_id, message: self)
    }

    enum Receipt: Equatable {
        case saved, replayed, alreadyRequested, disabled, conflict, unsupported, unconfirmed, changed

        var message: String {
            switch self {
            case .saved: String(localized: "Saved to Therapy history. Open Calendar in Home Assistant to see the times.")
            case .replayed: String(localized: "Home Assistant received the start and end. Check your automation traces to see which routines ran.")
            case .alreadyRequested: String(localized: "This session was already requested. No routines ran again. Check the original automation traces.")
            case .changed: String(localized: "Nothing was sent. Your night or connection changed. Check your selection and try again.")
            case .disabled: String(localized: "In Home Assistant, open Settings → Devices & services → OpenSnooze. Tap the gear next to your device and enable Allow live replay.")
            case .conflict: String(localized: "Home Assistant detected active therapy or a machine conflict. Check your machine before trying again.")
            case .unsupported: String(localized: "Check that the OpenSnooze integration is version 0.4.0 or later and the session times are in the past.")
            case .unconfirmed: String(localized: "Delivery couldn’t be confirmed. Check Calendar and your automation traces before trying again.")
            }
        }
    }

    func receipt(status: Int) -> Receipt {
        switch status {
        case 204: replay_live ? .replayed : .saved
        case 208: .alreadyRequested
        case 403 where replay_live: .disabled
        case 409: .conflict
        case 400: .unsupported
        default: .unconfirmed
        }
    }

    func send(to settings: HomeSettings) async -> Receipt {
        guard let http = try? await HomeEvent.deliver(request(to: settings)), http.mimeType != "text/html" else {
            return .unconfirmed
        }
        return receipt(status: http.statusCode)
    }
}

enum HomeMessage: Sendable {
    case event(HomeEvent)
    case addSensors
    case removeSensors

    struct Publication {
        let topic: String
        let body: Data
        let retain: Bool
    }

    func publication(for settings: HomeSettings) throws -> Publication {
        switch self {
        case .event(let event):
            let suffix = switch event.event_type {
            case .connection: "connection"
            case .live: "live"
            case .test: "test"
            case .night: "night"
            case .started, .ended: "session"
            }
            return Publication(topic: settings.baseTopic + "/" + suffix,
                               body: try JSONEncoder().encode(event), retain: false)
        case .addSensors:
            return Publication(topic: settings.discoveryTopic, body: try discovery(settings), retain: true)
        case .removeSensors:
            return Publication(topic: settings.discoveryTopic, body: Data(), retain: true)
        }
    }

    // A single retained device description. No measurements, addresses or credentials.
    private func discovery(_ settings: HomeSettings) throws -> Data {
        let id = "opensnooze_" + settings.channel
        var components = [String: [String: Any]]()
        let sensors: [(String, String, String?)] = [
            ("date", "Report date", nil), ("partial", "Partial report", nil),
            ("usage_minutes", "Usage", "min"), ("ahi", "AHI", "events/h"),
            ("leak_l_min", "Leak", "L/min"), ("total_leak_l_min", "Total leak", "L/min"),
            ("score", "Score", "points"), ("mask_count", "Mask on/off", "times")
        ]
        for (key, name, unit) in sensors {
            var sensor: [String: Any] = [
                "platform": "sensor", "name": name, "unique_id": id + "_" + key,
                "state_topic": settings.baseTopic + "/night",
                "value_template": "{{ value_json.get('\(key)') }}", "expire_after": 172800
            ]
            if let unit { sensor["unit_of_measurement"] = unit }
            components[key] = sensor
        }
        if settings.sendLive == true {
            for (key, name, unit) in [("pressure_cm_h2o", "Mask pressure", "cmH₂O"),
                                      ("live_leak_l_min", "Live leak", "L/min"),
                                      ("respiratory_rate", "Respiratory rate", "breaths/min"),
                                      ("tidal_volume_ml", "Tidal volume", "mL"),
                                      ("minute_ventilation_l_min", "Minute ventilation", "L/min")] {
                components[key] = ["platform": "sensor", "name": name, "unique_id": id + "_" + key,
                                   "state_topic": settings.baseTopic + "/live", "unit_of_measurement": unit,
                                   "value_template": "{{ value_json.get('\(key)') }}", "expire_after": 100]
            }
        }
        if settings.sendConnection == true {
            components["connected"] = ["platform": "binary_sensor", "name": "Connected", "unique_id": id + "_connected",
                                       "state_topic": settings.baseTopic + "/connection", "device_class": "connectivity",
                                       "value_template": "{{ 'ON' if value_json.connected else 'OFF' }}"]
        }
        components["session"] = [
            "platform": "event", "name": "Session", "unique_id": id + "_session",
            "state_topic": settings.baseTopic + "/session",
            "event_types": [HomeEvent.Kind.started.rawValue, HomeEvent.Kind.ended.rawValue]
        ]
        return try JSONSerialization.data(withJSONObject: [
            "device": ["identifiers": [id], "name": "OpenSnooze", "manufacturer": "OpenSnooze"],
            "origin": ["name": "OpenSnooze"], "components": components
        ])
    }
}

/// Explicit, one-time examples. Never take a saved night, machine or settings as input.
enum HomeTest: String, CaseIterable, Identifiable, Sendable {
    case check = "Connection check"
    case connected = "Machine connected"
    case started = "Session started"
    case live = "Live readings"
    case ended = "Session ended"
    case disconnected = "Machine disconnected"
    case partial = "Night in progress"
    case night = "Completed night"
    case totalLeak = "Night with total leak"

    var id: Self { self }
}

extension HomeEvent {
    init(simulating test: HomeTest, now: Date = .now) {
        switch test {
        case .check: self.init(.test, now: now)
        case .connected, .disconnected: self.init(connected: test == .connected, now: now)
        case .started, .ended: self.init(test == .started ? .started : .ended, now: now)
        case .live:
            self.init(.live, now: now)
            pressure_cm_h2o = 9.2
            live_leak_l_min = 6
            respiratory_rate = 15
            tidal_volume_ml = 480
            minute_ventilation_l_min = 7.2
        case .night, .partial, .totalLeak:
            self.init(.night, now: now)
            date = Day(local: now).advanced(-1).iso
            partial = test == .partial
            usage_minutes = test == .partial ? 120 : 408
            ahi = 2.1
            mask_count = 2
            if test == .totalLeak {
                total_leak_l_min = 32
            } else {
                leak_l_min = 12
                score = test == .partial ? 50 : 98
            }
        }
        simulated = true
        event_id = UUID()
    }
}
