import Foundation
import CoreFoundation

struct LiveReadings: Equatable, Sendable {
    static let ids = ["MaskPressure-100hz", "Leak-50hz", "RespiratoryRate", "TidalVolume", "MinuteVentilation"]
    let date: Date
    let pressure: Double?
    let leak: Double?
    let rate: Double?
    let tidal: Double?
    let ventilation: Double?

    init?(_ groups: [[String: Any]], now: Date = .now) {
        func last(_ key: String, scale: Double = 1) -> Double? {
            for group in groups.reversed() {
                guard let samples = group[key] as? [Any] else { continue }
                for case let sample as NSNumber in samples.reversed() where CFGetTypeID(sample) != CFBooleanGetTypeID() {
                    let value = sample.doubleValue * scale
                    if value.isFinite && (0..<100000).contains(value) { return value }
                }
            }
            return nil
        }
        date = now
        pressure = last(Self.ids[0])
        leak = last(Self.ids[1], scale: 60)
        rate = last(Self.ids[2])
        tidal = last(Self.ids[3], scale: 1000)
        ventilation = last(Self.ids[4])
        guard [pressure, leak, rate, tidal, ventilation].contains(where: { $0 != nil }) else { return nil }
    }
}
