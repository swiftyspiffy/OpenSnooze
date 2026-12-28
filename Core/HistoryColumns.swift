import Foundation

enum ReportColumn: String, CaseIterable, Codable, Identifiable {
    case date = "Date", machine = "Machine", usage = "Usage", score = "Score", ahi = "AHI"
    case leak = "Leak", totalLeak = "Total leak", pressure = "Therapy pressure", mask = "Mask on/off"
    case meanLeak = "Average leak", leak95 = "Leak P95", meanPressure = "Mean pressure", pressure95 = "Pressure P95"
    case obstructive = "Obstructive AHI", central = "Central AHI", p90 = "Pressure P90"
    case highLeak = "High leak percentage", recover = "prisma RECOVER"
    var id: Self { self }

    func available(in archive: Archive) -> Bool {
        if archive.source == Prisma.source {
            return [.date,.machine,.usage,.obstructive,.central,.p90,.highLeak,.recover].contains(self)
        }
        return switch self {
        case .obstructive, .central, .p90, .highLeak, .recover: false
        case .meanLeak, .leak95, .meanPressure, .pressure95: archive.source == TravelPAP.source
        case .leak, .totalLeak, .pressure, .mask: archive.source != TravelPAP.source
        default: true
        }
    }

    var width: Double { self == .machine ? 178 : self == .date ? 144 : 126 }

    func value(_ night: Night) -> Double? {
        switch self {
        case .date: night.day.value.timeIntervalSinceReferenceDate
        case .machine: nil
        case .usage: Measure.usage.value(night)
        case .score: Measure.score.value(night)
        case .ahi: night.ahi
        case .obstructive, .central, .p90, .highLeak, .recover:
            night.metrics?.first { $0.name == rawValue }?.value
        case .leak: night.totalLeak == true ? nil : night.leak
        case .totalLeak: night.totalLeak == true ? night.leak : nil
        case .mask: Measure.mask.value(night)
        case .meanLeak, .leak95: Trend.reading(rawValue, "L/min").value(night)
        case .meanPressure, .pressure95: Trend.reading(rawValue, "cmH₂O").value(night)
        case .pressure: night.traces?.first { $0.name == "Therapy pressure" &&
            ["cmH₂O", "cmH2O"].contains($0.unit) }?.average
        }
    }

    func label(_ night: Night, machine: String) -> String {
        if self == .date { return night.day.label }
        if self == .machine { return machine }
        if self == .usage { return night.usageLabel }
        guard let reading = value(night) else { return "—" }
        return (night.readingScope == .pdfChart ? "≈" : "") + reading.formatted(.number.precision(.fractionLength(0...2)))
    }
}

struct ColumnLayout: Codable, Equatable {
    var order = ReportColumn.allCases
    var hidden = Set<ReportColumn>()
    var widths = [ReportColumn: Double]()
    var visible: [ReportColumn] { order.filter { !hidden.contains($0) || $0 == .date } }
    func width(_ key: ReportColumn) -> Double { min(360, max(90, widths[key] ?? key.width)) }

    static func load(_ data: Data) -> Self {
        guard var layout = try? JSONDecoder().decode(Self.self, from: data),
              Set(layout.order).count == layout.order.count else { return Self() }
        layout.order += ReportColumn.allCases.filter { !layout.order.contains($0) }
        return layout
    }
}

struct HistoryRow: Identifiable {
    let night: Night
    let machine: String
    var id: Day { night.day }

    static func sorted(_ rows: [Self], by key: ReportColumn, ascending: Bool) -> [Self] {
        // A pressure trace may have thousands of samples. Compute its mean once per sort.
        rows.map { ($0, key.value($0.night)) }.sorted { a, b in
            if key == .machine {
                let order = a.0.machine.localizedStandardCompare(b.0.machine)
                if order != .orderedSame { return ascending ? order == .orderedAscending : order == .orderedDescending }
            } else if let left = a.1, let right = b.1, left != right {
                return ascending ? left < right : left > right
            } else if (a.1 == nil) != (b.1 == nil) { return b.1 == nil }
            return a.0.id > b.0.id
        }.map(\.0)
    }
}
