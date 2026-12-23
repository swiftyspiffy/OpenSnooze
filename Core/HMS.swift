import Foundation
import CoreFoundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// CpapDash (HMS-CPAP). Only contact a user-supplied endpoint. No pairing or machine commands.
struct HMS: Sendable {
    static let source = "HMS-CPAP"

    enum Failure: LocalizedError {
        case address, response, empty, tooLarge
        var errorDescription: String? {
            switch self {
            case .address: String(localized: "Use the direct HTTPS address for your server, even on a home network. Remove any credentials, query or ingress token.")
            case .response: String(localized: "CpapDash did not return the expected data. Check the server address and network access.")
            case .empty: String(localized: "No PAP nights found. Add some data to HMS-CPAP first.")
            case .tooLarge: String(localized: "The server response is too large. Try a shorter date range.")
            }
        }
    }

    let base: URL
    let zone: TimeZone
    private let session: URLSession

    init(_ address: String, zone: TimeZone = .current) throws {
        guard let url = URL(string: address.trimmingCharacters(in: .whitespacesAndNewlines)),
              let host = url.host?.lowercased(), !host.isEmpty, url.user == nil, url.password == nil,
              url.query == nil, url.fragment == nil, url.path.isEmpty || url.path == "/",
              url.scheme?.lowercased() == "https"
        else { throw Failure.address }
        base = url
        self.zone = zone
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 35
        session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
    }

    private func get(_ path: String, _ query: [URLQueryItem] = []) async throws -> Data {
        var url = base.appending(path: "api/" + path)
        if !query.isEmpty { url.append(queryItems: query) }
        let (data, response) = try await session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Failure.response }
        guard data.count <= 16_777_216 else { throw Failure.tooLarge }
        return data
    }

    /// List rows are already grouped by the server's sleep day. Detail arrays are individual sessions.
    func load(limit: Int = 30, detailed: Int = 7) async throws -> Archive {
        var nights: [Night] = []
        var offset = 0
        var partial = false
        while offset < min(limit, 400) {
            let count = min(60, min(400,limit) - offset)
            let data = try await get("sessions", [.init(name:"limit", value:String(count)),.init(name:"offset", value:String(offset))])
            let page = try Self.rows(data)
            if page.isEmpty { break }
            for row in page where Self.number(row["oximetry_only"]) != 1 {
                guard let night = Self.summary(row) else { partial = true; continue }
                if !nights.contains(where: { $0.day == night.day }) { nights.append(night) }
            }
            offset += page.count
            if page.count < count { break }
        }
        nights.sort { $0.day < $1.day }
        guard let first = nights.first, let last = nights.last else { throw Failure.empty }
        if let comparison = try? await get("myair/compare", [.init(name: "start", value: first.day.iso), .init(name:"end",value:last.day.iso)]),
           let extra = try? Self.rows(comparison) {
            for row in extra {
                guard let date = row["record_date"] as? String, let i = nights.firstIndex(where: { $0.day.iso == date }) else { continue }
                if let score = Self.number(row["sleep_index"]), (0...100).contains(score) {
                    nights[i].score = Int(score.rounded())
                    nights[i].scoreName = "CpapDash index"
                }
                if let leak = Self.number(row["leak_95"]), leak >= 0 { nights[i].leak = leak }
                if row["myair_present"] as? Bool == true {
                    let items = [("sleep_score","myAir score","/100"),("total_usage_min","myAir usage","min"),
                                 ("myair_ahi","myAir AHI","/h"),("leak_percentile","myAir leak","L/min"),
                                 ("mask_pair_count","myAir mask pairs","")]
                    var metrics = nights[i].metrics ?? []
                    for (key,name,unit) in items {
                        if let v = Self.number(row[key]), v >= 0 { metrics.append(.init(name:name,value:v,unit:unit)) }
                    }
                    nights[i].metrics = metrics
                }
            }
        }
        for index in nights.indices.reversed().prefix(max(0,detailed)) {
            try Task.checkCancellation()
            let path = "sessions/" + nights[index].day.iso
            do {
                let detail = try await get(path)
                async let signals = try? get(path + "/signals")
                async let vitals = try? get(path + "/vitals")
                let (s,v) = await (signals,vitals)
                try Self.enrich(&nights[index], detail: detail, signals: s, vitals: v, zone: zone)
                if s == nil || v == nil { partial = true }
            } catch { partial = true }
        }
        try Task.checkCancellation()
        return Archive(source: Self.source, created: .now, zone: zone.identifier, nights: nights, incomplete: partial)
    }

    struct Live: Equatable, Sendable {
        let active: Bool
        var hours: Double?
        var pressure: Double?
        var ahi: Double?
        var oxygen: Double?
        var pulse: Double?
    }

    func live() async throws -> Live {
        try Self.liveStatus(await get("realtime"))
    }

    static func liveStatus(_ raw: Data) throws -> Live {
        guard let root = try JSONSerialization.jsonObject(with: raw) as? Object, root["error"] == nil else { throw Failure.response }
        let row = root["session"] as? Object
        guard row != nil || root["session"] is NSNull || root.isEmpty || (root["session"] == nil && root["oximetry"] != nil)
        else { throw Failure.response }
        var state = Live(active:row != nil, hours:number(row?["duration_hours"]), pressure:number(row?["current_pressure"]))
        if row?["index_kind"] as? String != "ungraded" { state.ahi = number(row?["ahi"]) }
        if let ring = root["oximetry"] as? Object, ring["active"] as? Bool == true {
            if let o = number(ring["spo2"]), o > 0, o <= 100 { state.oxygen = o }
            if let hr = number(ring["hr"]), hr > 0 { state.pulse = hr }
        }
        return state
    }

    typealias Object = [String: Any]
    static func rows(_ data: Data) throws -> [Object] {
        guard let rows = try JSONSerialization.jsonObject(with: data) as? [Object] else { throw Failure.response }
        return rows
    }

    static func number(_ raw: Any?) -> Double? {
        let value: Double?
        if let n = raw as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() { value = n.doubleValue }
        else { value = (raw as? String).flatMap(Double.init) }
        guard let value, value.isFinite, abs(value) < 10_000_000 else { return nil }
        return value
    }

    static func summary(_ row: Object) -> Night? {
        guard let key = row["sleep_day"] as? String, let day = Day(key),
              let seconds = number(row["duration_seconds"]) ?? number(row["duration_hours"]).map({ $0 * 3600 }),
              (0...90000).contains(seconds) else { return nil }
        let state = row["night_state"] as? String
        let ungraded = (row["index_kind"] as? String) == "ungraded"
        var n = Night(day: day, minutes: Int((seconds / 60).rounded()), ahi: ungraded ? nil : number(row["ahi"]))
        n.state = state
        n.provisional = row["partial"] as? Bool == true || state == "live" || state == "partial" || number(row["has_live"]) == 1
        let fields = [("obstructive_apneas","Obstructive",""),("central_apneas","Central",""),("hypopneas","Hypopneas",""),
                      ("reras","RERAs",""),("avg_spo2","Mean oxygen","%"),("avg_heart_rate","Mean pulse","bpm")]
        n.metrics = fields.compactMap { key,label,unit in
            guard let v = number(row[key]), v >= 0, unit.isEmpty || v > 0 else { return nil }
            return Reading(name: label,value: v,unit: unit)
        }
        return n
    }

    static func enrich(_ night: inout Night, detail: Data, signals: Data?, vitals: Data?, zone: TimeZone) throws {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        func stamp(_ raw: Any?, shift: Double) -> Date? {
            guard let s = raw as? String else { return nil }
            if let iso = try? Date(s, strategy: .iso8601) { return iso }
            return formatter.date(from: String(s.prefix(19)).replacingOccurrences(of: "T", with: " "))?.addingTimeInterval(shift)
        }
        let sessions = try rows(detail)
        let types: [String:Moment.Kind] = ["Obstructive":.obstructiveApnea,"Central":.centralApnea,"Hypopnea":.hypopnea,
            "Apnea":.apnea,"Clear Airway":.clearAirway,"RERA":.rera,"CSR":.csr,"Flow Limitation":.flowLimit,
            "Periodic Breathing":.periodic,"Large Leak":.largeLeak,"Vibratory Snore":.snore,"Desaturation":.desaturation]
        var moments: [Moment] = []
        for row in sessions {
            let shift = number(row["clock_shift_s"]) ?? 0
            if let start = stamp(row["session_start"], shift: shift) {
                moments.append(Moment(kind:.therapyStart,time:start))
                if let end = stamp(row["session_end"], shift:shift), end > start {
                    moments.append(Moment(kind:.therapyStop,time:end))
                }
            }
            for event in row["events"] as? [Object] ?? [] {
                guard let time = stamp(event["event_timestamp"], shift:shift) else { continue }
                let seconds = number(event["duration_seconds"]).flatMap { $0 >= 0 ? Int($0.rounded()) : nil }
                moments.append(Moment(kind:types[event["event_type"] as? String ?? ""] ?? .other,time:time,seconds:seconds))
            }
            if row["summary_only"] as? Bool == true {
                night.leak = number(row["leak_95"]) ?? night.leak
                night.pairs = number(row["mask_events"]).map(Int.init)
                night.hypopnea = number(row["hi"])
            }
        }
        let sessionCount = sessions.filter { $0["session_start"] is String }.count
        if sessionCount > 0 { night.metrics = (night.metrics ?? []) + [Reading(name:"Sessions",value:Double(sessionCount),unit:"")] }
        night.timeline = moments.isEmpty ? nil : moments.sorted { $0.time < $1.time }
        var traces: [Trace] = []
        for data in [signals,vitals].compactMap({ $0 }) {
            guard let columns = try? JSONSerialization.jsonObject(with:data) as? Object, let raw = columns["timestamps"] as? [String] else { continue }
            let times = raw.map { stamp($0, shift: number(sessions.first?["clock_shift_s"]) ?? 0) }
            for (key,name,unit) in fields {
                guard let values = columns[key] as? [Any], values.count == times.count else { continue }
                let points = zip(times,values).compactMap { date,raw -> Trace.Point? in
                    guard let date, let n = number(raw) else { return nil }
                    return Trace.Point(time:date,value:n)
                }
                if !points.isEmpty, !traces.contains(where:{ $0.name == name }) {
                    traces.append(Trace(name:name,unit:unit,points:points.sorted { $0.time < $1.time }))
                }
            }
        }
        night.traces = traces.isEmpty ? nil : traces
    }

    static let fields = [
        ("therapy_pressure","Therapy pressure","cmH₂O"),("pressure_avg","Mean pressure","cmH₂O"),
        ("pressure_min","Minimum pressure","cmH₂O"),("pressure_max","Maximum pressure","cmH₂O"),
        ("leak_rate","Leak","L/min"),("respiratory_rate","Respiratory rate","/min"),
        ("flow_avg","Mean flow","L/min"),("flow_min","Minimum flow","L/min"),("flow_max","Maximum flow","L/min"),
        ("tidal_volume","Tidal volume","mL"),("minute_ventilation","Minute ventilation","L/min"),
        ("ie_ratio","I/E ratio",""),("flow_limitation","Flow limitation",""),("mask_pressure","Mask pressure","cmH₂O"),
        ("epr_pressure","Pressure relief","cmH₂O"),("snore_index","Snore index",""),("target_ventilation","Target ventilation","L/min"),
        ("spo2","Oxygen","%"),("spo2_min","Minimum oxygen","%"),("heart_rate","Pulse","bpm"),
        ("hr_min","Minimum pulse","bpm"),("hr_max","Maximum pulse","bpm")]
}

final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
