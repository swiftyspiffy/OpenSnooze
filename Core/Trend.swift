import Foundation

enum Trend: Hashable, Identifiable {
    case summary(Measure)
    case reading(String, String)
    case signal(String, String)
    case apnea, hypopnea, totalLeak

    var id: Self { self }
    var unit: String {
        switch self {
        case .summary(let m): m.unit
        case .reading(_,let unit), .signal(_,let unit): unit.localizedLabel
        case .totalLeak: "L/min"
        case .apnea,.hypopnea: String(localized: "per hour")
        }
    }

    var title: String {
        switch self {
        case .summary(let m): m.localizedTitle
        case .reading(let name,_): name.localizedLabel
        case .signal(let name,_): String(localized: "\(name.localizedLabel) · average")
        case .totalLeak: String(localized: "Total leak")
        case .apnea: String(localized: "Apnea index")
        case .hypopnea: String(localized: "Hypopnea index")
        }
    }

    static func available(in nights: [Night]) -> [Trend] {
        var list: [Trend] = Measure.allCases.map(Trend.summary) + [.apnea,.hypopnea,.totalLeak]
        list = list.filter { trend in nights.contains { trend.value($0) != nil } }
        var seen = Set(list)
        for night in nights {
            for item in night.metrics ?? [] {
                let field = Trend.reading(item.name,item.unit)
                if seen.insert(field).inserted { list.append(field) }
            }
            for trace in night.traces ?? [] {
                let field = Trend.signal(trace.name,trace.unit)
                if seen.insert(field).inserted { list.append(field) }
            }
        }
        return list
    }

    func value(_ night: Night) -> Double? {
        switch self {
        case .totalLeak: night.totalLeak == true ? night.leak : nil
        case .summary(.leak) where night.totalLeak == true: nil
        case .summary(let m): m.value(night)
        case .reading(let name,let unit): night.metrics?.first { $0.name == name && $0.unit == unit }?.value
        case .signal(let name,let unit): night.traces?.first { $0.name == name && $0.unit == unit }?.average
        case .apnea: night.apnea
        case .hypopnea: night.hypopnea
        }
    }

    func average(_ nights: [Night]) -> Double? {
        if self == .summary(.score), Night.mixedScores(nights) { return nil }
        let present = nights.compactMap(value)
        return present.isEmpty ? nil : present.reduce(0,+) / Double(present.count)
    }

    func format(_ value: Double?) -> String {
        if case .summary(let m) = self { return m.format(value) }
        guard let value else { return "—" }
        return value.formatted(.number.precision(.fractionLength(0...2))) + (unit.isEmpty ? "" : " " + unit)
    }
}
