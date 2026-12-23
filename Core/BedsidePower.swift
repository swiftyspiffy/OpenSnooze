import Foundation

/// One relative timeline. Do not include wall time, device identifiers or therapy data.
struct BedsidePower: Codable, Equatable {
    struct Sample: Codable, Equatable {
        let second: Int
        let level: Int?
        let supply: String
        let brightness: Int?
        let thermal: Int
        let lowPower: Bool
        let tent: Bool
        let dim: Bool
        let awake: Bool
        let foreground: Bool
        let cpuMS: Int
        let peakMB: Int
    }

    private(set) var samples: [Sample] = []

    mutating func append(_ sample: Sample) {
        guard sample.second >= (samples.last?.second ?? 0) else { return }
        if samples.last == sample { return }
        samples.append(sample)
        if samples.count > 1500 { samples.removeFirst(samples.count - 1500) }
    }

    var summary: String {
        guard let start = samples.first, let end = samples.last else { return "No battery samples yet." }
        let duration = end.second - start.second
        var measured = 0, drop = 0, cpu = 0
        var gaps = 0
        for (a,b) in zip(samples, samples.dropFirst()) {
            let dt = b.second - a.second
            guard a.foreground && dt <= 120 else { gaps += dt; continue }
            cpu += max(0, b.cpuMS - a.cpuMS)
            guard a.supply == "U", b.supply == "U", let x = a.level, let y = b.level else { continue }
            measured += dt
            drop += x - y
        }
        let endpoints = [start.level, end.level].map { $0.map { "\($0)%" } ?? "unknown" }
        var lines = ["Bedside • \(duration / 3600)h \(duration % 3600 / 60)m • \(samples.count) samples",
                     "Battery \(endpoints[0]) → \(endpoints[1])"]
        if measured >= 1800 {
            let rate = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), Double(drop * 3600) / Double(measured))
            lines.append("Unplugged for \(measured / 60) min • \(drop) points used • \(rate) points/hour")
        } else {
            lines.append("Unplugged for \(measured / 60) min • rate needs 30 min of battery readings")
        }
        lines.append("OpenSnooze CPU \(cpu / 1000)s • peak memory \(samples.map(\.peakMB).max() ?? end.peakMB) MB • gaps \(gaps)s")
        return lines.joined(separator: "\n")
    }

    /// Fits the existing support API's message envelope, including room for a note.
    /// Preserve endpoints, power changes and representative samples across the night.
    var report: String {
        guard samples.count > 0 else { return "" }
        let header = summary + """

        Battery is device-wide. CPU and peak memory are for this app process.
        Seconds,battery%,power(U unplugged/C charging/F full/? unknown),brightness%,heat(0–3),flags(L low power/T tent/D dim/A keep awake/B background),CPU ms cumulative,peak MB
        """
        func line(_ s: Sample) -> String {
            let flags = (s.lowPower ? "L" : "") + (s.tent ? "T" : "") + (s.dim ? "D" : "") +
                (s.awake ? "A" : "") + (s.foreground ? "" : "B")
            return [String(s.second), s.level.map(String.init) ?? "?", s.supply, s.brightness.map(String.init) ?? "?",
                    String(s.thermal), flags, String(s.cpuMS), String(s.peakMB)].joined(separator: ",")
        }
        var selected: Set<Int> = [0,samples.count-1]
        var remaining = 3900 - header.utf8.count - selected.reduce(0) { $0 + line(samples[$1]).utf8.count + 1 }
        func include(_ index: Int) {
            guard !selected.contains(index) else { return }
            let cost = line(samples[index]).utf8.count + 1
            if remaining >= cost { selected.insert(index); remaining -= cost }
        }
        for i in samples.indices.dropFirst() where remaining > 2100 {
            let a = samples[i-1], b = samples[i]
            if a.supply != b.supply || a.thermal != b.thermal || a.foreground != b.foreground ||
                a.tent != b.tent || a.awake != b.awake || a.dim != b.dim || a.lowPower != b.lowPower || b.second - a.second > 120 {
                include(i-1)
                include(i)
            }
        }
        var divisions = 2
        while divisions < 2 * samples.count && remaining > 16 {
            for i in stride(from: 1, to: divisions, by: 2) { include((samples.count-1) * i / divisions) }
            divisions *= 2
        }
        return ([header] + selected.sorted().map { line(samples[$0]) }).joined(separator: "\n")
    }
}
