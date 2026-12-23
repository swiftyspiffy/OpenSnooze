/// The first four bands follow myAir 5.7's nightly encouragement cutoffs.
/// Give a full 100 its own celebration. These are score bands, not sleep quality.
enum ScoreBand {
    case encouragement, good, great, excellent, perfect

    init(_ score: Int) {
        switch score {
        case 100: self = .perfect
        case 97...: self = .excellent
        case 90...: self = .great
        case 80...: self = .good
        default: self = .encouragement
        }
    }
}

extension Night {
    var scoreGuidance: String? {
        guard score != nil, minutes > 0 else { return nil }
        // myAir gives these readings priority over congratulations, even with
        // a high total. Never interpret a total leak as unintentional mask leak.
        let events = (ahi ?? 0) > 5
        let seal = totalLeak != true && (leak ?? 0) >= 24
        if events && seal { return String(localized: "Take a look at mask seal and events per hour.") }
        if events { return String(localized: "Take a look at events per hour.") }
        if seal { return String(localized: "Take a look at your mask seal.") }

        return nil
    }

    var scoreMessage: String? {
        guard let score else { return nil }
        if minutes == 0 { return provisional == true ? nil : String(localized: "No use recorded. Each night is a fresh start.") }
        if let scoreGuidance { return scoreGuidance }

        // An AirSense reporting day can still be open when someone wakes up.
        let band = ScoreBand(score)
        if provisional == true {
            switch band {
            case .perfect: return String(localized: "All 100 points so far!")
            case .excellent: return String(localized: "Excellent score so far!")
            case .great: return String(localized: "Great score so far!")
            case .good: return String(localized: "Nice work so far!")
            case .encouragement: return String(localized: "One step at a time. Keep going!")
            }
        }
        switch band {
        case .perfect: return String(localized: "All 100 points! Take a bow.")
        case .excellent: return String(localized: "Excellent score! You earned it.")
        case .great: return String(localized: "Great score! Keep it going.")
        case .good: return String(localized: "Nice work! One night at a time.")
        case .encouragement: return String(localized: "Keep going. Every minute counts.")
        }
    }
}
