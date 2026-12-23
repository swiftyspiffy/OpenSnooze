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
            case "Mean pulse", "Mean oxygen": self = .vitals
            case _ where name.hasPrefix("myAir "): self = .comparison
            case "Central", "Obstructive", "Hypopneas", "Apneas per hour", "Hypopneas per hour",
                 "Time in apnea", "RERA index", "Cheyne–Stokes respiration": self = .events
            case _ where name.hasSuffix("apnea index"): self = .events
            case _ where name.hasPrefix("Leak ") || name == "Peak total leak": self = .leak
            case _ where name.contains("pressure") || name.hasPrefix("Target EPAP"): self = .pressure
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
            ("Respiratory rate median", "breaths/min", "Breathing rate", "lungs.fill"),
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
