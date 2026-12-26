#if OVERNIGHT_TEST
import SwiftUI
import Darwin

/// This compile flag is only passed to the dedicated internal TestFlight archive.
@MainActor @Observable final class BedsideBattery {
    static let shared = BedsideBattery()
    static let key = "bedside.powerTest"
    private let file = URL.applicationSupportDirectory.appending(path: "Therapy/bedside-power.json")
    private var started: ContinuousClock.Instant?
    private var lastSample: ContinuousClock.Instant?
    private var priorMonitoring = false
    private var owner: UUID?
    private(set) var data = BedsidePower()
    private(set) var failed = false
    private init() {
        do { data = try JSONDecoder().decode(BedsidePower.self, from: Data(contentsOf: file)) }
        catch CocoaError.fileReadNoSuchFile {}
        catch { failed = true }
    }

    func start(_ id: UUID) {
        if owner == nil {
            priorMonitoring = UIDevice.current.isBatteryMonitoringEnabled
            UIDevice.current.isBatteryMonitoringEnabled = true
        }
        owner = id
        if let lastSample, lastSample.duration(to: .now) > .seconds(7200) { started = nil }
        if started == nil {
            // Resume a recent run after a relaunch. Mark the break so that time
            // outside the app and CPU from different processes don't skew the rate.
            if lastSample == nil, let last = data.samples.last,
               let modified = try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
               (0...7200).contains(-modified.timeIntervalSinceNow) {
                let elapsed = last.second + Int(-modified.timeIntervalSinceNow)
                started = ContinuousClock.now.advanced(by: .seconds(-elapsed))
                data.append(.init(second: last.second, level: last.level, supply: last.supply,
                                  brightness: last.brightness, thermal: last.thermal, lowPower: last.lowPower,
                                  tent: last.tent, dim: last.dim, awake: false, foreground: false,
                                  cpuMS: last.cpuMS, peakMB: last.peakMB))
            } else {
                started = .now
                data = BedsidePower()
            }
        }
    }

    func sample(_ id: UUID, tent: Bool, dim: Bool, foreground: Bool) {
        guard owner == id, let started else { return }
        let device = UIDevice.current
        let level = device.batteryLevel
        let power: String = switch device.batteryState {
        case .charging: "C"
        case .full: "F"
        case .unplugged: "U"
        default: "?"
        }
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        func milliseconds(_ t: timeval) -> Int { Int(t.tv_sec) * 1000 + Int(t.tv_usec) / 1000 }
        let app = UIApplication.shared
        let screen = app.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }?.screen
        let info = ProcessInfo.processInfo
        let now = ContinuousClock.now
        lastSample = now
        data.append(.init(second: Int(started.duration(to: now).components.seconds),
                          level: level < 0 ? nil : Int((level * 100).rounded()), supply: power,
                          brightness: screen.map { Int(($0.brightness * 100).rounded()) },
                          thermal: info.thermalState.rawValue, lowPower: info.isLowPowerModeEnabled,
                          tent: tent, dim: dim, awake: app.isIdleTimerDisabled, foreground: foreground,
                          cpuMS: milliseconds(usage.ru_utime) + milliseconds(usage.ru_stime),
                          peakMB: Int(usage.ru_maxrss) / 1_048_576))
        do {
            try LocalFile.prepare(file.deletingLastPathComponent())
            try JSONEncoder().encode(data).write(to: file, options: LocalFile.options(.completeFileProtectionUntilFirstUserAuthentication))
            failed = false
        } catch { failed = true }
    }

    func stop(_ id: UUID) {
        guard owner == id else { return }
        UIDevice.current.isBatteryMonitoringEnabled = priorMonitoring
        owner = nil
    }

    func clear() {
        if let owner { stop(owner) }
        started = nil
        lastSample = nil
        data = BedsidePower()
        do {
            if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) }
            failed = false
        } catch { failed = true }
    }
}

struct BatteryTestControls: View {
    @AppStorage(BedsideBattery.key) private var monitor = true
    private let log = BedsideBattery.shared
    var body: some View {
        Section {
            Toggle(String(localized: "Record Bedside battery use"), isOn: $monitor)
            Text(log.data.summary).monospacedDigit()
            if log.failed { Text(String(localized: "Couldn’t save the battery log. Keep this app open until you send it.")) }
            if !log.data.samples.isEmpty {
                Button(String(localized: "Clear battery log"), role: .destructive) { monitor = false; log.clear() }
            }
        } header: { Text(String(localized: "Overnight test")) } footer: {
            Text(String(localized: "This internal build records power and app performance about once a minute in Bedside mode. Battery use includes other apps. Charging time is excluded from the rate. Review the report in Send feedback. Nothing is sent automatically."))
        }
    }
}
#endif
