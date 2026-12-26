import SwiftUI

/// A foreground display only. Opening it never starts a connection or changes therapy.
struct BedsideView: View {
    let reader: AirSenseReader
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @AppStorage(BedsideScreens.key) private var stored = Data()
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl
    @Environment(\.verticalSizeClass) private var verticalSize
    @Environment(\.hingePartlyOpen) private var hinge
    @AppStorage("bedside.landscapeTent") private var useTent = true
    @State private var batterySheet = false
    #if OVERNIGHT_TEST
    @AppStorage(BedsideBattery.key) private var monitor = true
    private let battery = BedsideBattery.shared
    private func capture() {
        battery.sample(displayID, tent: tent, dim: dimmed, foreground: phase == .active && !editing)
    }
    #endif
    private var tent: Bool {
        useTent && UIDevice.current.userInterfaceIdiom == .phone &&
            ReportLayout.useTent(compactHeight: verticalSize == .compact, partiallyOpen: hinge)
    }
    @State private var interaction = Date.now
    @State private var hidden = false
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var thermalState = ProcessInfo.processInfo.thermalState
    @State private var editing = false
    @State private var dimmed = true
    @AppStorage("bedside.stayAwake") private var stayAwake = false
    @State private var expiredInterruption: Date?
    @State private var displayID = UUID()

    private var connected: Bool { reader.phase == .connected || reader.phase == .reading }
    private var active: Bool { connected && reader.state.active == true }
    private var reconnecting: Bool {
        guard let dropped = reader.interruptedAt, dropped != expiredInterruption else { return false }
        return reader.listening && SessionFilter.isBriefDrop(dropped, now: .now)
    }

    private var status: String {
        if reconnecting { return String(localized: "Checking therapy status") }
        if active { return String(localized: "Therapy in progress") }
        if reader.waitingForBluetooth { return String(localized: "Bluetooth is off") }
        if connected { return String(localized: "AirSense 11 connected") }
        switch reader.phase {
        case .connecting, .verifying: return String(localized: "Connecting to AirSense 11")
        default: return String(localized: "AirSense 11 disconnected")
        }
    }

    private func snapshot(at now: Date) -> BedsideSnapshot {
        let hint: String?
        if !reader.liveEnabled { hint = String(localized: "For live readings, turn them on in Settings → Connection & activity.") }
        else if reader.streamFailed { hint = String(localized: "Your AirSense couldn’t share live readings.") }
        else if !active { hint = String(localized: "Readings appear during therapy.") }
        else { hint = nil }
        return BedsideSnapshot(now: now, since: active || reconnecting ? reader.since : nil,
                               status: status, warning: !connected || reconnecting,
                               help: !connected && !reader.listening
                                   ? String(localized: "Connect in Settings → Machines → AirSense 11 and turn on Keep connected to see your session.") : nil,
                               sample: reader.live, readingHint: hint)
    }

    var body: some View {
        let library = BedsideScreens.load(stored)
        let screen = library.current
        let ink = Color(bedside: screen.tint)
        let immersive = (screen.fadeControls ?? true) && active && !editing && phase == .active && !voiceOver && !switchControl
        let fade = hidden && immersive
        let conserve = lowPower || thermalState == .serious || thermalState == .critical
        let animate = !editing && !conserve && !fade && phase == .active
        let display = reducedScreen(screen, conserve: conserve || tent)
        VStack(spacing: 4) {
            HStack(spacing: 10) {
                Menu {
                    Toggle("Tent mode in landscape", isOn: $useTent)
                    Divider()
                    ForEach(library.screens) { choice in
                        Button {
                            var next = library
                            next.selected = choice.id
                            if let data = try? JSONEncoder().encode(next) { stored = data }
                        } label: {
                            if choice.id == screen.id { Label(choice.name, systemImage: "checkmark") }
                            else { Text(choice.name) }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(screen.name).font(.headline).lineLimit(1)
                        Image(systemName: "chevron.down").font(.caption.bold())
                    }.frame(minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("Choose Bedside screen")
                .accessibilityValue(screen.name)
                Spacer(minLength: 0)
                #if OVERNIGHT_TEST
                Button { batterySheet = true } label: {
                    Image(systemName: monitor ? "battery.75percent" : "battery.0percent")
                        .frame(minWidth: 44, minHeight: 44)
                }.accessibilityLabel(monitor ? String(localized: "Battery test on. View report or stop") : String(localized: "Battery test settings"))
                #endif
                Button(dimmed ? String(localized: "Brighter") : String(localized: "Dimmer"), systemImage: dimmed ? "sun.max.fill" : "sun.min") {
                    dimmed.toggle()
                }
                .labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44).font(.title2)
                Button("Done") { dismiss() }.bold().keyboardShortcut(.cancelAction)
                    .buttonStyle(.bordered).controlSize(.large)
            }
            .padding(.horizontal, 16)
            .opacity(fade ? 0 : 1).allowsHitTesting(!fade).accessibilityHidden(fade)
            if tent {
                TimelineView(.everyMinute) { _ in
                    TentFace(snapshot: snapshot(at: .now), tint: ink)
                }
            } else if (active || reconnecting) && screen.seconds && !conserve {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    BedsideFace(screen: display, snapshot: snapshot(at: .now), animate: animate)
                }
            } else {
                TimelineView(.everyMinute) { _ in
                    BedsideFace(screen: display, snapshot: snapshot(at: .now), animate: animate)
                }
            }
            ViewThatFits(in: .horizontal) {
                controls(compact: false)
                controls(compact: true)
            }
            .padding(.horizontal, 16)
            .opacity(fade ? 0 : 1).allowsHitTesting(!fade).accessibilityHidden(fade)
        }
        .padding(.vertical, 8)
        .foregroundStyle(ink).tint(ink)
        .background { BedsideSky(sky: tent ? .black : screen.sky, living: !tent && (screen.livingSky ?? true)).ignoresSafeArea() }
        .contentShape(Rectangle())
        .simultaneousGesture(TapGesture().onEnded { interaction = .now; hidden = false })
        .onChange(of: immersive) { hidden = false; interaction = .now }
        .onChange(of: screen.id) { hidden = false; interaction = .now }
        .task(id: interaction) {
            guard immersive else { return }
            do { try await Task.sleep(for: .seconds(8)) } catch { return }
            hidden = true
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: fade ? 0.7 : 0.18), value: fade)
        .opacity(phase == .active ? (dimmed ? 0.6 : 1) : 0)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .recordingNotice()
        .onAppear { DeveloperLog.shared.log(.bedside, .enabled) }
        .onDisappear { DeveloperLog.shared.log(.bedside, .disabled) }
        .onChange(of: tent) { hidden = false; interaction = .now }
        #if OVERNIGHT_TEST
        .overlay(alignment: .topTrailing) {
            if monitor && fade {
                Image(systemName: "battery.75percent").font(.caption).foregroundStyle(ink.opacity(0.5))
                    .padding(12).accessibilityLabel(String(localized: "Battery logging on"))
            }
        }
        .sheet(isPresented: $batterySheet) {
            NavigationStack {
                Form { BatteryTestControls() }
                    .navigationTitle(String(localized: "Battery test"))
                    .toolbar { Button("Done") { batterySheet = false } }
            }.recordingNotice()
        }
        .task(id: [monitor, tent, dimmed, phase == .active, editing]) {
            guard monitor else { battery.stop(displayID); return }
            battery.start(displayID)
            capture()
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(60)) } catch { return }
                capture()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)) { _ in capture() }
        .onChange(of: phase) { capture() }
        .onChange(of: tent) { capture() }
        .onChange(of: thermalState) { capture() }
        .onChange(of: lowPower) { capture() }
        .onChange(of: dimmed) { capture() }
        .onDisappear { capture(); battery.stop(displayID) }
        #endif
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onReceive(NotificationCenter.default.publisher(for: ProcessInfo.thermalStateDidChangeNotification)) { _ in
            thermalState = ProcessInfo.processInfo.thermalState
        }
        .diagnosticCover(isPresented: $editing) { BedsideEditor() }
        .task(id: reader.interruptedAt) {
            guard let dropped = reader.interruptedAt else { return }
            let remaining = SessionFilter.reconnectGrace + dropped.timeIntervalSinceNow
            do { try await Task.sleep(for: .seconds(max(0, remaining))) } catch { return }
            expiredInterruption = dropped
        }
        .onChange(of: stayAwake && thermalState != .serious && thermalState != .critical && !editing && phase == .active && (active || reconnecting), initial: true) { _, keepOn in
            BedsideDisplay.setAwake(keepOn, for: displayID)
            #if OVERNIGHT_TEST
            capture()
            #endif
        }
        .onDisappear { BedsideDisplay.setAwake(false, for: displayID) }
    }

    private func reducedScreen(_ screen: BedsideScreen, conserve: Bool) -> BedsideScreen {
        var copy = screen
        if conserve { copy.seconds = false }
        return copy
    }

    private func controls(compact: Bool) -> some View {
        HStack(spacing: 12) {
            Button { editing = true } label: {
                HStack {
                    Image(systemName: "slider.horizontal.3")
                    if !compact { Text("Customize") }
                }.frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Customize Bedside")
            if active || reader.listening {
                Spacer(minLength: 0)
                Toggle("Keep screen on", isOn: $stayAwake)
                    .frame(minHeight: 44).fixedSize(horizontal: !compact, vertical: true)
                    .accessibilityHint("Keeps the screen on during therapy while Bedside mode is open.")
            }
        }
    }
}

/// The idle timer belongs to UIApplication, even when multiple iPad windows are open.
@MainActor private enum BedsideDisplay {
    private static var windows = Set<UUID>()
    private static var original = false

    static func setAwake(_ awake: Bool, for window: UUID) {
        let app = UIApplication.shared
        if awake {
            if windows.isEmpty { original = app.isIdleTimerDisabled }
            windows.insert(window)
            app.isIdleTimerDisabled = true
        } else if windows.remove(window) != nil && windows.isEmpty {
            app.isIdleTimerDisabled = original
        }
    }
}
