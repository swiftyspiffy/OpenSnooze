import Foundation
import CoreFoundation

/// Reads version 1 of the myAir cloud report JSON format.
/// Project only the fields used for therapy history. Never persist the raw envelope.
enum MyAirImport {
    static let source = "myAir report"

    // Older reports included the exporting app in generated labels. Keep the
    // machine number and any other machines in a combined night's description.
    static func reportLabel(_ label: String) -> String {
        guard label.contains("myAir via ") else { return label }
        return label.replacingOccurrences(of: #"\bmyAir via \S+"#, with: source, options: .regularExpression)
    }

    static let byteLimit = 32 * 1024 * 1024
    enum Problem: LocalizedError {
        case tooLarge, unknown, unsupported, empty
        var errorDescription: String? {
            switch self {
            case .tooLarge: String(localized: "Choose a myAir report smaller than 32 MB.")
            case .unknown: String(localized: "We couldn’t read this file. Choose a compatible myAir JSON report.")
            case .unsupported: String(localized: "This export uses an unsupported version. Choose a version 1 export.")
            case .empty: String(localized: "This file has no valid nightly records. Your current history is unchanged.")
            }
        }
    }

    private typealias Row = [String: Any]
    private static func rows(_ raw: Any?) -> [Row] { raw as? [Row] ?? [] }

    private static func number(_ raw: Any?) -> Double? {
        guard let n = raw as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(),
              n.doubleValue.isFinite, n.doubleValue >= 0, n.doubleValue < 1_000_000 else { return nil }
        return n.doubleValue
    }
    private static func int(_ raw: Any?, max: Int = 100_000) -> Int? {
        guard let raw = number(raw), let value = Int(exactly: raw), value <= max else { return nil }
        return value
    }
    private static func text(_ raw: Any?) -> String? {
        guard let s = raw as? String, !s.isEmpty else { return nil }
        return String(s.prefix(500))
    }
    private static func day(_ raw: Any?) -> Day? {
        guard let string = text(raw), string.count == 10 else { return nil }
        return Day(string)
    }
    private static func instant(_ raw: Any?) -> Date? {
        guard let s = raw as? String else { return nil }
        return (try? Date(s, strategy: .iso8601.time(includingFractionalSeconds: true))) ??
               (try? Date(s, strategy: .iso8601))
    }

    static func read(_ file: Data) throws -> Archive {
        guard file.count <= byteLimit else { throw Problem.tooLarge }
        guard let root = try? JSONSerialization.jsonObject(with: file) as? Row,
              Transfer.reportKind(root["kind"] as? String) == "myair.cloud",
              let created = instant(root["created_at"]) else { throw Problem.unknown }
        guard int(root["version"]) == 1 else { throw Problem.unsupported }
        let zone = (root["time_zone"] as? Row)?["name"] as? String
        var result = Archive(source: source, created: created,
                             zone: zone.flatMap(TimeZone.init(identifier:))?.identifier ?? "GMT", nights: [])
        var nights: [Day: Night] = [:]
        var events: [Day: [Moment]] = [:]
        var apneaTime: [Day: Double] = [:]
        var awards: [String: Award] = [:]
        for request in rows(root["requests"]) {
            guard let operation = request["operation"] as? String,
                  ["GetHistoryTrends","GetDailyTherapyData","GetEquipment","GetGoalCalendar","GetStreakDetails"].contains(operation)
            else { continue }
            guard let status = int(request["status"]), (200..<300).contains(status),
                  let body = request["body"] as? Row, rows(body["errors"]).isEmpty,
                  let data = body["data"] as? Row, let person = data["getPatientWrapper"] as? Row
            else { result.incomplete = true; continue }
            switch operation {
            case "GetHistoryTrends":
                guard let records = person["sleepRecords"] as? Row, let items = records["items"] as? [Row]
                else { result.incomplete = true; continue }
                for row in items {
                    guard let date = day(row["startDate"]), let minutes = int(row["totalUsage"], max: 1500)
                    else { result.incomplete = true; continue }
                    nights[date] = Night(
                        day: date, minutes: minutes, score: int(row["sleepScore"], max: 100),
                        usagePoints: int(row["usageScore"], max: 70), sealPoints: int(row["leakScore"], max: 20),
                        eventPoints: int(row["ahiScore"], max: 5), maskPoints: int(row["maskScore"], max: 5),
                        ahi: number(row["ahi"]), apnea: number(row["apneaIndex"]), hypopnea: number(row["hypopneaIndex"]),
                        leak: number(row["leakPercentile"]), pairs: int(row["maskPairCount"]))
                }
            case "GetDailyTherapyData":
                for row in rows(person["dailyTherapyData"]) {
                    guard let date = day(row["date"]) else { result.incomplete = true; continue }
                    if let seconds = number(row["totalSecondsInApnea"]) { apneaTime[date] = seconds }
                    let values = rows(row["therapyStatusEvents"]) + rows(row["respiratoryEvents"])
                    let list = values.compactMap { event -> Moment? in
                        guard let name = text(event["eventType"]), let kind = Moment.Kind(rawValue: name)
                        else { return nil }
                        let start = instant(event["date"]) ?? instant(event["startDate"])
                        guard let time = start ?? instant(event["endDate"]) else { return nil }
                        return Moment(kind: kind, time: time, seconds: int(event["durationSeconds"]), endOnly: start == nil)
                    }
                    if list.count < values.count { result.incomplete = true }
                    if !list.isEmpty { events[date] = list.sorted { $0.time < $1.time } }
                }
            case "GetEquipment":
                let device = rows(person["fgDevices"]).first
                let mask = rows(person["masks"]).first
                result.device = text(device?["localizedName"])
                result.mask = text(mask?["localizedName"])
                result.supplies = parts(device?["fgComponents"], "Machine") + parts(mask?["maskComponents"], "Mask")
            case "GetGoalCalendar":
                for row in rows(person["achievements"]) {
                    guard let name = text(row["name"]) else { continue }
                    let date = text(row["earnedDate"]).flatMap { Day($0) }
                    awards[text(row["id"]) ?? name] = Award(milestone: .recognize(name), date: date)
                }
            case "GetStreakDetails":
                if let streak = person["streakDetails"] as? Row {
                    result.streak = int(streak["currentStreakLength"])
                    result.best = int(streak["longestStreakLength"])
                }
            default: break
            }
        }
        guard !nights.isEmpty else { throw Problem.empty }
        result.nights = nights.values.sorted { $0.day < $1.day }.map { item in
            var item = item
            item.timeline = events[item.day]
            if let seconds = apneaTime[item.day] {
                item.metrics = [Reading(name:"Time in apnea",value:seconds,unit:"s")]
            }
            return item
        }
        result.awards = awards.values.sorted {
            ($0.date?.iso ?? "", $0.name) > ($1.date?.iso ?? "", $1.name)
        }
        return result
    }

    private static func parts(_ raw: Any?, _ category: String) -> [Supply] {
        rows(raw).compactMap { row in
            guard let name = text(row["localizedName"]) ?? text(row["componentType"]) else { return nil }
            let info = row["replacementInfo"] as? Row
            return Supply(category: category, name: name,
                          due: text(info?["dueDate"]).flatMap { Day($0) }, interval: int(info?["totalDays"]))
        }
    }
}
