import SwiftUI
import MapKit

/// A one-shot request only. Permission is requested from the opt-in editor,
/// never from a reminder, and no current position is written to disk.
@Observable @MainActor final class MachineLocation: NSObject, @preconcurrency CLLocationManagerDelegate {
    private(set) var fix: CLLocation?
    private(set) var waiting = false
    private(set) var denied = false
    @ObservationIgnored private var manager: CLLocationManager?
    @ObservationIgnored private var timeout: Task<Void, Never>?

    func request(ask: Bool = false) {
        guard !waiting else { return }
        let manager = CLLocationManager()
        self.manager = manager
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        denied = false
        waiting = true
        if manager.authorizationStatus == .notDetermined && ask {
            manager.requestWhenInUseAuthorization()
        } else {
            locate(manager)
        }
    }

    private func locate(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
            timeout = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(6)) } catch { return }
                self?.clear()
            }
        default:
            denied = true
            clear()
        }
    }

    func clear() {
        finish(nil)
    }

    private func finish(_ result: CLLocation?) {
        timeout?.cancel()
        timeout = nil
        manager?.delegate = nil
        manager?.stopUpdatingLocation()
        manager = nil
        waiting = false
        fix = result
    }

    // This manager is created on the main run loop, where it delivers its callbacks.
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard manager === self.manager, timeout == nil, manager.authorizationStatus != .notDetermined else { return }
        locate(manager)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard manager === self.manager else { return }
        finish(locations.last { $0.horizontalAccuracy >= 0 && abs($0.timestamp.timeIntervalSinceNow) < 120 })
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard manager === self.manager else { return }
        denied = (error as? CLError)?.code == .denied
        clear()
    }
}

extension Library {
    var machineArea: MachineArea? {
        guard let area = notebook.book.machineArea, area.valid(in: book) else { return nil }
        return area
    }

    var recoveryMachine: MachineProfile? {
        var id = missing.lastUsed
        if let area = machineArea, let fix = machineLocation.fix, abs(fix.timestamp.timeIntervalSinceNow) < 600 {
            let center = CLLocation(latitude: area.latitude, longitude: area.longitude)
            id = area.machine(distance: fix.distance(from: center), accuracy: fix.horizontalAccuracy) ?? id
        }
        return book.machines.first { $0.id == id }
    }

    var recordedDays: Set<Day> { missing.recorded(for: recoveryMachine?.id) }

    func refreshMissing() {
        guard NotificationSettings.shared.isOn(.missing) else { return }
        NotificationSettings.shared.refreshMissing(archive, recorded: recordedDays)
    }

    func recoverReport(from machine: MachineProfile) {
        switch machine.archive.source {
        case TranscendLog.source: connection = .micro
        case AirSenseSummary.source: connection = .airSense
        case HMS.source: connection = .hms
        case let source where source.hasPrefix("AirMini"): connection = .airMini
        default: picking = true
        }
    }
}

struct MissingReportRouting: ViewModifier {
    let library: Library
    let ready: Bool
    @Environment(\.scenePhase) private var phase
    private let settings = NotificationSettings.shared

    func body(content: Content) -> some View {
        let location = library.machineLocation
        let active = phase == .active
        let canOpen = active && ready && settings.pendingMissing && !location.waiting
        return content
            .onChange(of: active ? library.machineArea : nil, initial: true) { _, area in
                if area != nil { location.request() }
                else { location.clear() }
            }
            .onChange(of: settings.pendingMissing) { _, pending in
                if pending, active, library.machineArea != nil { location.request() }
            }
            .onChange(of: library.recoveryMachine?.id) {
                if active { library.refreshMissing() }
            }
            .onChange(of: canOpen, initial: true) {
                guard canOpen, !location.waiting, settings.pendingMissing else { return }
                settings.pendingMissing = false
                if let machine = library.recoveryMachine { library.recoverReport(from: machine) }
                else { library.connection = .status }
            }
    }
}

struct MachineAreaEditor: View {
    let library: Library
    @State private var enabled: Bool
    @State private var home: UUID
    @State private var travel: UUID
    @State private var radius: Double
    @State private var center: CLLocationCoordinate2D?
    @State private var position: MapCameraPosition = .automatic
    @Environment(\.locale) private var locale
    @State private var location = MachineLocation()
    @State private var failed = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    init(library: Library) {
        self.library = library
        let area = library.machineArea
        let machines = library.book.machines
        let preferred = machines.first { $0.symbol == "house.fill" } ?? machines.first
        let alternate = machines.first { $0.symbol == "airplane" && $0.id != preferred?.id }
            ?? machines.first { $0.id != preferred?.id }
        _enabled = State(initialValue: area != nil)
        _home = State(initialValue: area?.home ?? preferred?.id ?? UUID())
        _travel = State(initialValue: area?.travel ?? alternate?.id ?? UUID())
        let system = Locale.current.measurementSystem
        _radius = State(initialValue: area?.meters ?? (system == .us || system == .uk ? 8046.72 : 5000))
        _center = State(initialValue: area.map { .init(latitude: $0.latitude, longitude: $0.longitude) })
    }

    private var draft: MachineArea? {
        guard let center else { return nil }
        let area = MachineArea(home: home, travel: travel, latitude: center.latitude, longitude: center.longitude, meters: radius)
        return area.valid(in: library.book) ? area : nil
    }

    // Show round local distances and retain an existing radius after a locale change.
    private var radii: [Double] {
        let miles = locale.measurementSystem == .us || locale.measurementSystem == .uk
        let options = [0.5, 1, 2, 5, 10, 25, 50, 100].map { $0 * (miles ? 1609.344 : 1000) }
        return Set(options + [radius]).sorted()
    }

    private func frameMap() {
        guard let center else { return }
        position = .region(MKCoordinateRegion(center: center, latitudinalMeters: radius * 3, longitudinalMeters: radius * 3))
    }

    private var map: some View {
        MapReader { proxy in
            Map(position: $position, interactionModes: [.pan, .zoom]) {
                if let center {
                    MapCircle(center: center, radius: radius)
                        .foregroundStyle(Color.lagoon.opacity(0.18))
                        .stroke(Color.lagoon, lineWidth: 2)
                    Marker("Home", systemImage: "house.fill", coordinate: center).tint(Color.lagoon)
                }
            }
            .onTapGesture { point in
                if let pin = proxy.convert(point, from: .local) {
                    if location.waiting { location.clear() }
                    center = pin
                    frameMap()
                }
            }
            .onAppear { frameMap() }
            .onChange(of: radius) { frameMap() }
        }.frame(height: 228).listRowInsets(EdgeInsets())
    }

    var body: some View {
        Form {
            Section {
                Toggle("Use a home radius", isOn: $enabled)
            } header: {
                Text("Missing report")
            } footer: {
                Text("By default, use the last machine you used. With a radius, use Home inside the circle and Travel outside. If location is uncertain, use the last machine.")
            }
            if enabled {
                Section {
                    Picker("Home", selection: $home) {
                        ForEach(library.book.machines) { MachineBadge(machine: $0).tag($0.id) }
                    }.onChange(of: home) { old, new in if travel == new { travel = old } }
                    Picker("Travel", selection: $travel) {
                        ForEach(library.book.machines) { MachineBadge(machine: $0).tag($0.id) }
                    }.onChange(of: travel) { old, new in if home == new { home = old } }
                    Picker("Radius", selection: $radius) {
                        ForEach(radii, id: \.self) { distance in
                            Text(Measurement(value: distance, unit: UnitLength.meters), format: .measurement(width: .abbreviated, usage: .road)).tag(distance)
                        }
                    }
                }
                Section {
                    map
                    if location.waiting {
                        ProgressView()
                    } else if location.denied {
                        Button("Open app settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    } else {
                        Button("Use current location", systemImage: "location") { location.request(ask: true) }
                    }
                } footer: {
                    Text("Tap the map to move the center. The circle stays on this device. Location is checked only while the app is open.")
                }
            }
        }
        .navigationTitle("Home and travel").navigationBarTitleDisplayMode(.inline)
        .onChange(of: enabled) {
            if enabled && center == nil { location.request(ask: true) }
            if !enabled { location.clear() }
        }
        .onDisappear { location.clear() }
        .onChange(of: location.fix) {
            if let fix = location.fix { center = fix.coordinate; frameMap() }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    if library.notebook.update({ $0.machineArea = enabled ? draft : nil }) {
                        dismiss()
                    } else { failed = true }
                }.disabled(enabled && draft == nil)
            }
        }
        .alert("Couldn’t save your changes. Unlock this device and try again.", isPresented: $failed) {}
    }
}
