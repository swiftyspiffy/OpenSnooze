import SwiftUI

/// Present from the visible host, including when pairing or viewing connection status.
/// A manual visit also consumes this session, so Done always stays dismissed.
struct BedsidePresenter: ViewModifier {
    let reader: AirSenseReader
    @Binding var presented: Bool
    let available: Bool
    var inConnection = false
    @Environment(\.scenePhase) private var phase
    @AppStorage(BedsideLaunch.key) private var enabled = true

    func body(content: Content) -> some View {
        let ready = available && phase == .active
        let session = ready ? reader.bedsideSession : nil
        let requested = ready && NotificationSettings.shared.pending == .bedside
        content
            .fullScreenCover(isPresented: $presented) { BedsideView(reader: reader) }
            .task(id: requested) {
                // Alerts and shortcuts can reopen Bedside after Done or before Bluetooth reconnects.
                guard requested else { return }
                while !presented && !canPresent {
                    do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
                }
                guard !Task.isCancelled, NotificationSettings.shared.pending == .bedside else { return }
                NotificationSettings.shared.pending = nil
                _ = reader.bedsideLaunch.claim(reader.bedsideSession, enabled: false)
                presented = true
            }
            .task(id: session) {
                guard let session, reader.bedsideLaunch.handled != session else { return }
                // A child may be showing its own editor, picker or feedback form.
                // Let it finish and abandon this request if therapy ends or the app locks.
                while enabled && !presented && reader.bedsideLaunch.handled != session && !canPresent {
                    do { try await Task.sleep(for: .milliseconds(500)) } catch { return }
                }
                guard !Task.isCancelled, reader.bedsideSession == session else { return }
                if reader.bedsideLaunch.claim(session, enabled: enabled && !presented) { presented = true }
            }
    }

    private var canPresent: Bool {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }.compactMap(\.keyWindow)
        return windows.contains { window in
            let root = window.rootViewController
            guard let host = inConnection ? root?.presentedViewController : root else { return false }
            return host.presentedViewController == nil && !host.isBeingDismissed && !host.isBeingPresented
        }
    }
}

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
    @AppStorage("bedside.wide") private var wide = false
    @AppStorage("report.left") private var left = false
    @Environment(\.layoutDirection) private var direction
    private var dashboard: Bool { wide && UIDevice.current.userInterfaceIdiom == .pad }
    private var controlsDirection: LayoutDirection {
        guard UIDevice.current.userInterfaceIdiom == .pad else { return direction }
        return left ? .rightToLeft : .leftToRight
    }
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
    @AppStorage("bedside.brightness") private var brightness = BedsideBrightness.dim
    @GestureState private var dragging = false
    @State private var brightnessDrag = BedsideBrightness.Drag()
    private var level: Double { brightnessDrag.level ?? brightness }
    private var dimmed: Bool { brightness < 1 }
    @AppStorage("bedside.stayAwake") private var stayAwake = false
    @State private var expiredInterruption: Date?
    @State private var displayID = UUID()

    private var connected: Bool { reader.phase == .connected || reader.phase == .reading }
    private var active: Bool { connected && reader.state.active == true }
    private var paused: Bool { connected && reader.clock?.pausedAt != nil }
    private var reconnecting: Bool {
        guard let dropped = reader.interruptedAt, dropped != expiredInterruption else { return false }
        return reader.listening && SessionFilter.isBriefDrop(dropped, now: .now)
    }

    private var releaseReason: ActivityDetail? {
        guard stayAwake else { return .screenOffSetting }
        if thermalState == .critical { return .criticalHeat }
        if thermalState == .serious { return .seriousHeat }
        if editing { return .customizeBedside }
        guard phase == .active else { return phase == .background ? .appInBackground : .appInactive }
        if active || paused || reconnecting { return nil }
        if reader.listening && reader.interruptedAt != nil { return .reconnectTimeout }
        guard connected else { return .lost }
        return reader.state.active == nil ? .therapyUnknown : .therapyStopped
    }

    private var status: String {
        if reconnecting { return String(localized: "Checking therapy status") }
        if paused { return String(localized: "Therapy paused") }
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
        if !reader.liveEnabled { hint = String(localized: "Enable Live readings in Connection & activity.") }
        else if reader.streamFailed { hint = String(localized: "Your AirSense couldn’t share live readings.") }
        else if !active { hint = String(localized: "Readings appear during therapy.") }
        else { hint = nil }
        return BedsideSnapshot(now: now, clock: active || paused || reconnecting ? reader.clock : nil,
                               status: status, warning: !connected || reconnecting,
                               help: !connected && !reader.listening
                                   ? String(localized: "Settings → Machines → AirSense 11 → Keep connected") : nil,
                               sample: reader.live, readingHint: hint)
    }

    var body: some View {
        let library = BedsideScreens.load(stored)
        let screen = library.current
        let ink = Color(bedside: screen.tint)
        let controlsInk = BedsideColorInput.needsLightInk(screen.tint) ? Color.white : ink
        let immersive = (screen.fadeControls ?? true) && active && !editing && phase == .active && !voiceOver && !switchControl
        let fade = hidden && immersive
        let controlsEnabled = !fade && brightnessDrag.level == nil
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
                .environment(\.layoutDirection, direction)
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
                    brightness = dimmed ? 1 : BedsideBrightness.dim
                }
                .labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44).font(.title2)
                .accessibilityLabel("Brightness")
                .accessibilityValue(brightness.formatted(.percent.precision(.fractionLength(0))))
                .accessibilityAdjustableAction { direction in
                    brightness = min(1, max(0.08, brightness + (direction == .increment ? 0.1 : -0.1)))
                }
                .accessibilityAction(named: "Main color") { cycleTint() }
                Button("Done") { dismiss() }.bold().keyboardShortcut(.cancelAction)
                    .buttonStyle(.bordered).controlSize(.large)
            }
            .environment(\.layoutDirection, controlsDirection)
            .padding(.horizontal, 16)
            .opacity(fade ? 0 : 1).allowsHitTesting(controlsEnabled).accessibilityHidden(fade)
            GeometryReader { proxy in
                face(display, ink: ink, animate: animate)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .gesture(adjustment(height: proxy.size.height))
                    .onChange(of: dragging) {
                        // A cancelled drag resets GestureState without calling onEnded.
                        if !dragging { brightnessDrag = .init() }
                    }
                    .overlay(alignment: .top) {
                        if let dragLevel = brightnessDrag.level {
                            Label(dragLevel.formatted(.percent.precision(.fractionLength(0))), systemImage: "sun.max.fill")
                                .font(.headline.monospacedDigit()).padding(.horizontal, 14).padding(.vertical, 7)
                                .background(.black.opacity(0.85), in: .capsule)
                                .allowsHitTesting(false)
                        }
                    }
            }
            ViewThatFits(in: .horizontal) {
                controls(compact: false)
                controls(compact: true)
            }
            .environment(\.layoutDirection, controlsDirection)
            .padding(.horizontal, 16)
            .opacity(fade ? 0 : 1).allowsHitTesting(controlsEnabled).accessibilityHidden(fade)
        }
        .padding(.vertical, 8)
        .foregroundStyle(controlsInk).tint(controlsInk)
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
        .opacity(phase == .active ? level : 0)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .recordingNotice()
        .onAppear { DeveloperLog.shared.log(.bedside, .enabled) }
        // Night can present Bedside directly, independently of the automatic presenter.
        .onChange(of: phase == .active && NotificationSettings.shared.pending == .bedside, initial: true) { _, opened in
            if opened { NotificationSettings.shared.pending = nil; hidden = false; interaction = .now }
        }
        .onChange(of: reader.bedsideSession, initial: true) {
            _ = reader.bedsideLaunch.claim(reader.bedsideSession, enabled: false)
        }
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
                    .toolbar { Button("Done") { batterySheet = false }.keyboardShortcut(.cancelAction) }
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
        .onChange(of: releaseReason, initial: true) { _, reason in
            ActiveDisplay.setAwake(reason == nil, for: displayID, bedside: reason ?? .enabled)
            #if OVERNIGHT_TEST
            capture()
            #endif
        }
        .onDisappear { ActiveDisplay.setAwake(false, for: displayID, bedside: releaseReason ?? .bedsideClosed) }
    }

    @ViewBuilder private func face(_ screen: BedsideScreen, ink: Color, animate: Bool) -> some View {
        if active && (dashboard || screen.contains(.readings)) && reader.liveEnabled {
            // Expire a stalled stream even on minute-only clocks.
            TimelineView(.periodic(from: .now, by: screen.seconds ? 1 : 5)) { _ in
                layout(screen, ink: ink, animate: animate)
            }
        } else if (active || reconnecting) && screen.seconds {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                layout(screen, ink: ink, animate: animate)
            }
        } else {
            TimelineView(.everyMinute) { _ in
                layout(screen, ink: ink, animate: animate)
            }
        }
    }

    @ViewBuilder private func layout(_ screen: BedsideScreen, ink: Color, animate: Bool) -> some View {
        let snapshot = snapshot(at: .now)
        if dashboard {
            GeometryReader { area in
                if area.size.width >= 710 && area.size.width > area.size.height + 92 && area.size.height >= 300 {
                    BedsideDashboard(snapshot: snapshot, ink: ink, seconds: screen.seconds, size: area.size)
                        .id(snapshot.clock?.since)
                } else {
                    BedsideFace(screen: screen, snapshot: snapshot, animate: animate)
                }
            }
        } else if tent {
            TentFace(screen: screen, snapshot: snapshot, tint: ink)
        } else {
            BedsideFace(screen: screen, snapshot: snapshot, animate: animate)
        }
    }

    private func adjustment(height: CGFloat) -> some Gesture {
        let drag = DragGesture(minimumDistance: 8, coordinateSpace: .global)
            .updating($dragging) { _, active, _ in active = true }
            .onChanged { value in
                brightnessDrag.update(from: brightness, translation: value.translation, height: height)
            }
            .onEnded { value in
                brightnessDrag.update(from: brightness, translation: value.translation, height: height)
                defer { brightnessDrag = .init() }
                guard let level = brightnessDrag.level else { return }
                brightness = level
                interaction = .now
            }
        return drag.exclusively(before: TapGesture().onEnded { cycleTint() })
    }

    private func cycleTint() {
        var library = BedsideScreens.load(stored)
        library.current.cycleTint()
        if let data = try? JSONEncoder().encode(library) { stored = data }
        hidden = false
        interaction = .now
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
            .environment(\.layoutDirection, direction)
            .accessibilityLabel("Customize Bedside")
            if active || reader.listening {
                Spacer(minLength: 0)
                Toggle("Keep screen on", isOn: $stayAwake)
                    .environment(\.layoutDirection, direction)
                    .frame(minHeight: 44).fixedSize(horizontal: !compact, vertical: true)
                    .accessibilityHint("Keeps the screen on during therapy while Bedside mode is open.")
            }
        }
    }
}

@MainActor enum ActiveDisplay {
    private static var holds = DisplayHolds()

    static func setAwake(_ awake: Bool, for window: UUID, bedside: ActivityDetail? = nil) {
        let app = UIApplication.shared
        if let disabled = holds.setAwake(awake, for: window, idleTimerDisabled: app.isIdleTimerDisabled, bedside: bedside) {
            app.isIdleTimerDisabled = disabled
        }
    }
}
