import Foundation

extension Archive {
    var latestUsable: Night? { nights.last(where: \.hasRecordedUsage) ?? nights.last }

    // The main dashboard is recreated when the machine filter changes. An empty
    // selection follows the latest report across machines and app launches.
    func nightSelection(for day: Day) -> String {
        day == latestUsable?.day ? "" : day.iso
    }

    func night(forSelection selection: String) -> Night? {
        if let day = Day(selection), let night = nights.first(where: { $0.day == day }) { return night }
        return latestUsable
    }

    func refreshedNight(_ selected: Day, previousLatest: Day?) -> Night? {
        if selected != previousLatest, let same = nights.first(where: { $0.day == selected }) { return same }
        return latestUsable
    }

    func missingLastNight(now: Date, after minute: Int, recorded: Set<Day>? = nil, localZone: TimeZone? = nil) -> Bool {
        guard !isSample, !nights.isEmpty, let zone = localZone ?? TimeZone(identifier: zone) else { return false }
        var calendar = Day.calendar
        calendar.timeZone = zone
        let localMinute = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        let yesterday = Day(local: now, zone: zone).advanced(-1)
        guard localMinute >= minute else { return false }
        if let recorded { return !recorded.contains { $0 >= yesterday } }
        return !nights.contains { $0.day >= yesterday && $0.hasRecordedUsage }
    }

    func previousUse(before night: Night) -> Night? {
        nights.last { $0.day < night.day && $0.minutes > 0 }
    }
}

extension Trend {
    func comparison(_ second: Night, relativeTo first: Night) -> String? {
        guard (first.readingScope == .pdfChart) == (second.readingScope == .pdfChart) else { return nil }
        return difference(second, from: first)
    }

    static let sessions = Trend.reading("Sessions", "")

    func difference(_ night: Night, from previous: Night?) -> String? {
        guard let previous, self == .summary(.usage) || (night.minutes > 0 && previous.minutes > 0),
              let now = value(night), let then = value(previous) else { return nil }
        if self == .summary(.score), night.scoreName != previous.scoreName { return nil }
        let delta = now - then
        let magnitude = abs(delta)
        let change: String
        switch self {
        case .summary(.usage):
            let minutes = Int(magnitude)
            change = minutes < 60 ? String(localized: "\(minutes) min") : Measure.usage.format(magnitude)
        case .summary(.score): change = String(localized: "\(Int(magnitude)) pts")
        case .summary(.events): change = magnitude.formatted(.number.precision(.fractionLength(0...2))) + String(localized: " /h")
        default: change = format(magnitude)
        }
        if delta == 0 { return String(localized: "No change") }
        if magnitude < (self == .summary(.leak) ? 0.05 : 0.005) { return String(localized: "Nearly unchanged") }
        return (delta > 0 ? "+" : "−") + change
    }

    var explanation: String {
        switch self {
        case .lunaRespiratoryRate:
            String(localized: "Average breaths per minute during therapy.")
        case .lunaPressure:
            String(localized: "Pressure was at or below this level for 95% of therapy time.")
        case .lunaMeanLeak:
            String(localized: "Average leak during therapy, as reported by the Luna.")
        case .reading("Pressure P90", "hPa"):
            String(localized: "Pressure was at or below this level for 90% of therapy time.")
        case .reading("High leak percentage", "%"):
            String(localized: "Share of therapy time with high leak.")
        case .reading("Obstructive AHI", "/h"):
            String(localized: "Obstructive events per therapy hour, calculated from the device counter.")
        case .lunaHighLeak:
            String(localized: "Time the Luna recorded a high leak during therapy.")
        case .summary(.usage):
            String(localized: "Total time you used therapy across all sessions that night. This can include time you were awake.")
        case .summary(.events):
            String(localized: "Your machine counts pauses and reductions in breathing. AHI is the average number of these events per hour of therapy.")
        case .summary(.leak):
            String(localized: "Air escaping around the mask or through your mouth. The nightly number is the 95th percentile. For 95% of the recorded time the leak was at or below this amount.")
        case .totalLeak:
            String(localized: "Total leak includes the mask vent. Compare it with your own readings for the same mask.")
        case .summary(.mask):
            String(localized: "How many times your mask went on and off. One pair can mean you wore it from the start of therapy until you finished.")
        case .summary(.score):
            String(localized: "Your nightly score combines the readings reported by your machine. It doesn’t measure sleep quality.")
        default: String(localized: "The number of separate therapy sessions recorded for the night.")
        }
    }
}

struct ChartGuide {
    enum Source: String {
        case ahi = "https://pmc.ncbi.nlm.nih.gov/articles/PMC10359192/"
        case leak = "https://pmc.ncbi.nlm.nih.gov/articles/PMC5447296/"
    }

    let lines: [Double]
    let title: String
    let explanation: String?
    let source: Source?

    /// Compare the displayed value at the same precision as the chart label.
    func comparison(for value: Double?) -> String? {
        guard let value, let first = lines.first else { return nil }
        let shown = (value * 10).rounded(.toNearestOrEven) / 10
        switch source {
        case .ahi:
            let amount = Measure.events.format(shown)
            if shown < first { return String(localized: "\(amount) is below the reference line.") }
            if shown == first { return String(localized: "\(amount) is on the reference line.") }
            return String(localized: "\(amount) is above the reference line.")
        case .leak:
            guard let upper = lines.last else { return nil }
            let amount = Measure.leak.format(shown)
            if shown < first { return String(localized: "\(amount) is below both mask references.") }
            if shown < upper { return String(localized: "\(amount) is below the full-face line and at or above the nasal line.") }
            return String(localized: "\(amount) is at or above both mask references.")
        default: return nil
        }
    }

    init?(trend: Trend, archive: Archive, nights: [Night]) {
        let values = nights.filter { trend.value($0) != nil }
        guard !values.isEmpty else { return nil }
        let airSense = archive.source == AirSenseSummary.source || values.allSatisfy { $0.scoreName == AirSenseScore.label }
        switch trend {
        case .summary(.events):
            lines = [5]
            title = String(localized: "Adult reference · under 5 events/hour")
            explanation = nil
            source = .ahi
        case .summary(.leak) where airSense || archive.source == MyAirImport.source || archive.source == MyAirAccount.source:
            lines = [24, 36]
            title = String(localized: "ResMed leak references")
            explanation = String(localized: "Below 24 L/min for a nasal mask or 36 L/min for a full-face mask. These lines refer to unintended leak. Your mask and care team may use a different limit.")
            source = .leak
        case .summary(.usage) where airSense:
            lines = [420]
            title = String(localized: "7 hours · OpenSnooze estimate")
            explanation = String(localized: "OpenSnooze gives you all 70 usage points at seven hours. Follow your care team’s advice about therapy time.")
            source = nil
        case .summary(.mask) where airSense:
            lines = [2]
            title = String(localized: "Up to 2 mask pairs · scoring reference")
            explanation = String(localized: "One or two mask pairs earn all 5 points in the OpenSnooze estimate. A break can add another pair.")
            source = nil
        default:
            guard values.count > 1, let average = trend.average(values) else { return nil }
            lines = [average]
            title = String(localized: "Your average · ") + trend.format(average)
            explanation = nil
            source = nil
        }
    }
}
