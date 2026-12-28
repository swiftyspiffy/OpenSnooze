import Foundation

/// LT2000 daily reports are independent of the Luna iCode QR+ formats.
enum TravelPAP {
    static let modelType = "luna_travelpap"
    static let model = "Luna TravelPAP"
    static let source = "Luna TravelPAP · Bluetooth"
    enum Problem: Error { case invalid, incompatible, busy, incomplete, empty, order }

    // Keep the three components out of the four-part ResMed fields on Night.
    struct Score: Equatable {
        let usage, leak, events: Int
        var total: Int { usage + leak + events }

        init?(days: Int, minutes: Int, weightedLeak10: Int?, weightedAHI10: Int?) {
            guard days > 0 else { return nil }
            if minutes == 0 {
                usage = 0
                leak = 0
                events = 0
                return
            }
            guard let weightedLeak10, let weightedAHI10 else { return nil }
            usage = min(60, max(0, minutes / days / 30 - 1) * 5)
            // Compare the sums, never rounded display values.
            leak = 20 - 5 * [100, 150, 200, 250].filter { weightedLeak10 >= $0 * minutes }.count
            events = 20 - 4 * [50, 100, 150, 200, 250].filter { weightedAHI10 >= $0 * minutes }.count
        }
    }

    struct Report {
        let days, used, fourHours, minutes: Int
        let score: Score?
        let pressure, pressure95, ahi, ai, hi, cai, leak, leak95: Double?
        let highLeakMinutes: Int?
        let highLeakPercent: Double?
        let oxygen, pulse: Int?
        var averageUse: Int? { used == 0 ? nil : minutes / used }
        var usagePercent: Double { Double(used) * 100 / Double(days) }
        var fourHourPercent: Double { Double(fourHours) * 100 / Double(days) }

        init?(_ archive: Archive, ending end: Day, days: Int) {
            guard archive.source == TravelPAP.source, (1...100_000).contains(days) else { return nil }
            let nights = archive.period(ending: end, days: days)
            guard !nights.isEmpty else { return nil }
            let rows = nights.compactMap { n in n.travelPAP.map { (row: $0, minutes: n.minutes) } }.filter { $0.minutes > 0 }
            self.days = days
            used = rows.count
            fourHours = rows.filter { $0.minutes >= 240 }.count
            let total = rows.reduce(0) { $0 + $1.minutes }
            minutes = total
            func sum(_ key: KeyPath<Night.TravelDay, Int?>, weighted: Bool = true) -> Int? {
                guard total > 0 else { return nil }
                var result = 0
                for (row, minutes) in rows {
                    guard let value = row[keyPath: key] else { return nil }
                    result += value * (weighted ? minutes : 1)
                }
                return result
            }
            func tenths(_ value: Int?) -> Double? {
                // LightTrip prints three decimal places, then cuts to one.
                guard let value else { return nil }
                let thousandths = (Double(value) * 100 / Double(total)).rounded(.toNearestOrEven)
                return Double(Int(thousandths) / 100) / 10
            }
            score = Score(days: days, minutes: total, weightedLeak10: sum(\.leak10), weightedAHI10: sum(\.ahi10))
            pressure = sum(\.pressure2).map { Double($0 / total) / 2 }
            pressure95 = sum(\.p95Pressure2).map { Double($0 / total) / 2 }
            ahi = tenths(sum(\.ahi10))
            ai = tenths(sum(\.ai10))
            if let ahi, let ai, ahi >= ai { hi = ((ahi - ai) * 10).rounded() / 10 } else { hi = nil }
            cai = tenths(sum(\.cai10))
            leak = tenths(sum(\.leak10))
            leak95 = tenths(sum(\.p95Leak10))
            let run = rows.reduce(0) { $0 + ($1.row.runMinutes ?? $1.minutes) }
            highLeakMinutes = sum(\.highLeakMinutes, weighted: false)
            highLeakPercent = TravelPAP.percentage(highLeakMinutes, treatment: total, run: run)
            func sensor(_ key: KeyPath<Night.TravelDay, Int?>) -> Int? {
                var time = 0, value = 0
                for (row, _) in rows {
                    if let m = row.oxygenMinutes, let reading = row[keyPath: key] {
                        time += m
                        value += m * reading
                    }
                }
                return time > 0 ? value / time : nil
            }
            oxygen = sensor(\.oxygen)
            pulse = sensor(\.pulse)
        }
    }

    static func percentage(_ high: Int?, treatment: Int, run: Int?) -> Double? {
        let denominator = max(treatment, run ?? 0)
        guard let high, denominator > 0, high <= denominator else { return nil }
        return Double(high * 1000 / denominator) / 10
    }
}

extension Night.TravelDay {
    func points(minutes: Int) -> TravelPAP.Score? {
        TravelPAP.Score(days: 1, minutes: minutes, weightedLeak10: leak10.map { $0 * minutes },
                        weightedAHI10: ahi10.map { $0 * minutes })
    }

    func night(_ day: Day, minutes: Int) -> Night {
        var n = Night(day: day, minutes: minutes, travelPAP: self)
        n.score = points(minutes: minutes)?.total
        if n.score != nil { n.scoreName = "LightTrip score" }
        guard minutes > 0 else { return n }
        n.ahi = ahi10.map { Double($0) / 10 }
        n.apnea = ai10.map { Double($0) / 10 }
        if let ahi10, let ai10, ahi10 >= ai10 { n.hypopnea = Double(ahi10 - ai10) / 10 }
        var readings = [Reading]()
        func add(_ name: String, _ raw: Int?, _ scale: Double, _ unit: String) {
            if let raw { readings.append(Reading(name: name, value: Double(raw) / scale, unit: unit)) }
        }
        add("Central apnea index", cai10, 10, "/h")
        add("Mean pressure", pressure2, 2, "cmH₂O")
        add("Pressure P95", p95Pressure2, 2, "cmH₂O")
        // Night.leak drives excess/total comparisons. Neither basis is established here.
        add("Average leak", leak10, 10, "L/min")
        add("Leak P95", p95Leak10, 10, "L/min")
        add("High leak time", highLeakMinutes, 1, "min")
        if let percent = TravelPAP.percentage(highLeakMinutes, treatment: minutes, run: runMinutes) {
            readings.append(Reading(name: "High leak percentage", value: percent, unit: "%"))
        }
        add("Machine run time", runMinutes, 1, "min")
        add("Oximetry time", oxygenMinutes, 1, "min")
        add("Mean oxygen", oxygen, 1, "%")
        add("Mean pulse", pulse, 1, "bpm")
        n.metrics = readings
        return n
    }

    func valid(for n: Night) -> Bool {
        guard record > 0, (0...1500).contains(n.minutes),
              [pressure2, p95Pressure2].compactMap({ $0 }).allSatisfy((1...254).contains),
              [ahi10, ai10, cai10, leak10, p95Leak10].compactMap({ $0 }).allSatisfy((0...65534).contains),
              [runMinutes, highLeakMinutes].compactMap({ $0 }).allSatisfy((0...1500).contains),
              oxygenMinutes.map((1...1500).contains) ?? (pulse == nil && oxygen == nil),
              oxygen.map((1...100).contains) ?? true, pulse.map((1...254).contains) ?? true,
              [pressureRows, apneaRows, hypopneaRows, snoreRows, leakRows, centralRows]
                .compactMap({ $0 }).allSatisfy((0...65535).contains),
              runMinutes == nil || (pressureRows ?? 0) > 0 else { return false }
        let expected = night(n.day, minutes: n.minutes)
        return n.score == expected.score && n.scoreName == expected.scoreName && n.metrics == expected.metrics &&
            n.ahi == expected.ahi && n.apnea == expected.apnea && n.hypopnea == expected.hypopnea &&
            n.usagePoints == nil && n.sealPoints == nil && n.eventPoints == nil && n.maskPoints == nil &&
            n.leak == nil && n.pairs == nil && n.timeline == nil && n.traces == nil
    }
}

extension Night {
    func retainingTravelDetails(from old: Night) -> Night {
        guard var row = travelPAP, let prior = old.travelPAP, row.record == prior.record,
              minutes == old.minutes, day == old.day else { return self }
        if row.pressureRows == nil {
            row.pressureRows = prior.pressureRows
            row.runMinutes = prior.runMinutes
        }
        row.apneaRows = row.apneaRows ?? prior.apneaRows
        row.hypopneaRows = row.hypopneaRows ?? prior.hypopneaRows
        row.centralRows = row.centralRows ?? prior.centralRows
        row.leakRows = row.leakRows ?? prior.leakRows
        row.snoreRows = row.snoreRows ?? prior.snoreRows
        return row.night(day, minutes: minutes)
    }
}

extension TravelPAP.Report {
    var readings: [Reading] {
        var result = [Reading]()
        func add(_ name: String, _ value: Double?, _ unit: String) {
            if let value { result.append(Reading(name: name, value: value, unit: unit)) }
        }
        add("AHI", ahi, "/h")
        add("Apnea index", ai, "/h")
        add("Hypopnea index", hi, "/h")
        add("Central apnea index", cai, "/h")
        add("Mean pressure", pressure, "cmH₂O")
        add("Pressure P95", pressure95, "cmH₂O")
        add("Average leak", leak, "L/min")
        add("Leak P95", leak95, "L/min")
        add("High leak time", highLeakMinutes.map(Double.init), "min")
        add("High leak percentage", highLeakPercent, "%")
        add("Mean pulse", pulse.map(Double.init), "bpm")
        add("Mean oxygen", oxygen.map(Double.init), "%")
        return result
    }
}
