import Foundation

/// Just the extra readings for one night. The main report already shows usage,
/// events per hour, mask on/off and the *95th percentile* leak.
struct NightDetails {
    enum Group: String, CaseIterable {
        case events = "Breathing events"
        case breathing = "Breathing"
        case leak = "Air leaks"
        case pressure = "Pressure"
        case climate = "Heat & humidity"
        case vitals = "Pulse & oxygen"
        case comparison = "myAir comparison"
        case other = "Other readings"

        init(_ name: String) {
            switch name {
            case "Mean pulse", "Mean oxygen", "Oximetry time": self = .vitals
            case _ where name.hasPrefix("myAir "): self = .comparison
            case "Central", "Obstructive", "Hypopneas", "Alternate hypopneas", "Clear airway", "Apneas per hour", "Hypopneas per hour",
                 "Time in apnea", "RERA index", "Cheyne–Stokes respiration": self = .events
            case "Obstructive AHI", "Central AHI", "High-pressure events", "RERA", "Recorded event index": self = .events
            case "Pressure P05", "Pressure P50", "Pressure P90", "Minimum setting", "Maximum setting": self = .pressure
            case "Central hypopnea index", "Periodic breathing": self = .events
            case _ where name.hasSuffix("apnea index"): self = .events
            case "Mean IPAP", "IPAP P95", "Mean EPAP", "EPAP P95": self = .pressure
            case "High leak time", "High leak percentage", "Average leak": self = .leak
            case _ where name.hasPrefix("Leak ") || name == "Peak total leak": self = .leak
            case _ where name.contains("pressure") || name == "Pressure P95" || name.hasPrefix("Target EPAP"): self = .pressure
            case _ where name.hasPrefix("Humidifier ") || name.hasPrefix("Heated tube ") || name.hasPrefix("Ambient humidity"):
                self = .climate
            case _ where ["Respiratory rate ", "Minute ventilation ", "Tidal volume ", "Flow ", "Blower flow "].contains(where: name.hasPrefix):
                self = .breathing
            default: self = .other
            }
        }
    }

    struct Highlight {
        let title: String
        let symbol: String
        let reading: Reading
    }

    let readings: [Reading]

    init(_ night: Night) {
        var items = [Reading]()
        if let value = night.apnea { items.append(Reading(name: "Apneas per hour", value: value, unit: "")) }
        if let value = night.hypopnea { items.append(Reading(name: "Hypopneas per hour", value: value, unit: "")) }
        readings = items + (night.metrics ?? [])
    }

    var sections: [(group: Group, items: [Reading])] {
        let groups = Dictionary(grouping: readings) { Group($0.name) }
        return Group.allCases.compactMap { group in groups[group].map { (group, $0) } }
    }

    var highlights: [Highlight] {
        // Match the statistic and its unit. Never substitute a maximum or a
        // target for the typical value, or mix total leak with mask leak.
        let choices = [
            ("Pressure P90", "hPa", "Pressure P90", "gauge.with.dots.needle.50percent"),
            ("prisma RECOVER", "min", "prisma RECOVER", "moon.zzz.fill"),
            ("Obstructive AHI", "/h", "Obstructive AHI", "lungs.fill"),
            ("Respiratory rate median", "breaths/min", "Breathing rate", "lungs.fill"),
            ("Average leak", "L/min", "Average leak", "wind"),
            ("IPAP P95", "cmH₂O", "IPAP P95", "arrow.down.circle"),
            ("EPAP P95", "cmH₂O", "EPAP P95", "arrow.up.circle"),
            ("Pressure P95", "cmH₂O", "Pressure P95", "gauge.with.dots.needle.50percent"),
            ("Leak median", "L/min", "Typical mask leak", "wind"),
            ("Mask pressure median", "cmH₂O", "Mask pressure", "gauge.with.dots.needle.50percent"),
            ("Mean pulse", "bpm", "Average pulse", "heart.fill"),
            ("Mean oxygen", "%", "Average oxygen level", "drop.fill"),
            ("Sessions", "", "Sessions", "moon.zzz.fill"),
            ("Maximum pressure", "cmH₂O", "Highest pressure", "gauge.with.dots.needle.100percent"),
            ("Peak total leak", "L/min", "Highest total leak", "wind"),
            ("Time in apnea", "s", "Time in breathing pauses", "timer"),
            ("Apneas per hour", "", "Breathing pauses per hour", "lungs.fill")
        ]
        var result = [Highlight]()
        for (name, unit, title, symbol) in choices {
            guard let item = readings.first(where: { $0.name == name && $0.unit == unit }) else { continue }
            result.append(Highlight(title: title.localizedLabel, symbol: symbol, reading: item))
            if result.count == 3 { break }
        }
        return result
    }
}

extension Night {
    /// These are counts of timed marks, distinct from the machine-reported rates.
    var markedEvents: [(kind: Moment.Kind, count: Int)] {
        let types: [Moment.Kind] = [.obstructiveApnea, .centralApnea, .clearAirway, .apnea, .hypopnea, .alternateHypopnea, .rera]
        var counts = [Moment.Kind: Int]()
        for mark in timeline ?? [] where types.contains(mark.kind) { counts[mark.kind, default: 0] += 1 }
        return types.compactMap { kind in counts[kind].map { (kind, $0) } }
    }

    var peakLeak: (index: Int, point: Trace.Point)? {
        let name = totalLeak == true ? "Total leak" : "Leak"
        guard let traces, let index = traces.firstIndex(where: { $0.name == name && $0.unit == "L/min" }),
              let point = traces[index].points.max(by: { $0.value < $1.value }) else { return nil }
        return (index, point)
    }
}

extension Trace {
    var sampledPressure: SampleStats? {
        guard !points.isEmpty, unit == "cmH₂O",
              ["Pressure", "Therapy pressure", "Mask pressure", "Interval average pressure"].contains(name) else { return nil }
        var stats = SampleStats()
        for point in points { stats.add(point.value) }
        return stats
    }
}
