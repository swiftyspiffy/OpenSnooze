import SwiftUI
import LocalAuthentication

@MainActor private final class DeviceOwner: DeviceAuthentication {
    private var context: LAContext?

    func verify(reason: String, reply: @escaping @MainActor (AppLock.Result) -> Void) {
        // A new context for every attempt, including changes to the setting.
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            ActivityHistory.shared.log(.lock, .unavailable)
            reply(Self.failure(error))
            return
        }
        self.context = context
        let finish: @MainActor (AppLock.Result) -> Void = { [weak self, weak context] result in
            if self?.context === context { self?.context = nil }
            ActivityHistory.shared.log(.lock, result == .verified ? .succeeded : result == .cancelled ? .cancelled : .failed)
            reply(result)
        }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { @Sendable ok, error in
            let result: AppLock.Result = ok ? .verified : Self.failure(error)
            Task { @MainActor in finish(result) }
        }
    }

    private nonisolated static func failure(_ error: Error?) -> AppLock.Result {
        switch (error as? LAError)?.code {
        case .appCancel, .systemCancel, .userCancel: .cancelled
        case .passcodeNotSet: .noPasscode
        default: .failed
        }
    }

    func cancel() {
        context?.invalidate()
        context = nil
    }
}

private struct UnlockMethod {
    let name: String
    let symbol: String
    let explanation: String

    init() {
        let context = LAContext()
        let available = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch available ? context.biometryType : .none {
        case .faceID: (name, symbol) = ("Face ID", "faceid")
        case .touchID: (name, symbol) = ("Touch ID", "touchid")
        default: (name, symbol) = (String(localized: "device passcode"), "lock.fill")
        }
        explanation = !available
            ? String(localized: "Locks OpenSnooze when you leave. Widgets stay visible.")
            : String(localized: "Locks OpenSnooze when you leave. You can also use your device passcode. Widgets stay visible.")
    }
}

struct AppLockSection: View {
    @Environment(AppLock.self) private var lock

    var body: some View {
        let method = UnlockMethod()
        Section {
            Toggle(isOn: Binding(get: { lock.enabled }, set: lock.setEnabled)) {
                Label("Require \(method.name)", systemImage: method.symbol)
            }
            .disabled(lock.checking)
        } header: {
            Text("App lock")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text(method.explanation)
                if let message = lock.message { Text(message).foregroundStyle(.primary) }
            }
        }
    }
}

struct ProtectedRoot: View {
    let library: Library
    @State private var lock: AppLock
    @SceneStorage("workspace.tab") private var selection = UIDevice.current.hasLargeDisplay ?
        UserDefaults.standard.integer(forKey: "workspace.lastTab") : 0
    let report: ReportWindow?
    let preferences: Bool
    @State private var syncWindow = UUID()
    @State private var journal = JournalSession()
    @State private var checkedForNews = false
    @State private var announcement: WhatsNew?
    @AppStorage("open.connections") private var openConnections = false
    @Environment(\.scenePhase) private var phase

    init(library: Library, settings: AppLock.Settings, report: ReportWindow? = nil, preferences: Bool = false) {
        self.report = report
        self.preferences = preferences
        self.library = library
        _lock = State(initialValue: AppLock(settings: settings, authentication: DeviceOwner()))
    }

    private var deferNews: Bool {
        openConnections || NotificationSettings.shared.pending != nil || !library.fileQueue.isEmpty ||
        library.airSense.bedsideSession != nil || library.support.consent == .undecided ||
        library.problem != nil || library.connection != nil || library.candidate != nil
    }

    var body: some View {
        Group {
            if lock.locked {
                UnlockScreen(lock: lock)
            } else if let report {
                DetachedReport(route: report, library: library).environment(lock).recordingNotice()
            } else if preferences {
                #if targetEnvironment(macCatalyst)
                MacPreferences().environment(lock).recordingNotice()
                #endif
            } else if let announcement {
                WhatsNewView(release: announcement) { self.announcement = nil }
                    .recordingNotice()
                    .onChange(of: deferNews, initial: true) {
                        if deferNews { self.announcement = nil }
                    }
            } else if !checkedForNews, !StoreCapture.enabled, let release = library.whatsNew, release.isPending() {
                // Decide before mounting Root so its sheets, import handlers and
                // review prompt never compete with the launch announcement.
                Color("WelcomeNight").ignoresSafeArea()
                    .onChange(of: phase, initial: true) {
                        guard phase == .active else { return }
                        checkedForNews = true
                        if !deferNews, release.claim() { announcement = release }
                    }
            } else {
                Root(library: library, selection: $selection)
                    #if targetEnvironment(macCatalyst)
                    .background { MenuBarStatus(library: library) }
                    #endif
                    .environment(lock).recordingNotice()
            }
        }
        .environment(journal)
        .onOpenURL { url in
            guard url.isFileURL else { return }
            library.fileQueue.append(url)
        }
        .onChange(of: selection) {
            if UIDevice.current.hasLargeDisplay && report == nil && !preferences && library.saved {
                UserDefaults.standard.set(selection, forKey: "workspace.lastTab")
            }
        }
        .onChange(of: library.saved) { if !library.saved { journal.close() } }
        .background { if lock.enabled && !lock.locked { SnapshotCover() } }
        .onChange(of: phase == .active && !lock.locked, initial: true) { _, active in
            library.nearby.window(syncWindow, active: active)
        }
        .onDisappear { library.nearby.window(syncWindow, active: false) }
        .onChange(of: phase, initial: true) {
            switch phase {
            case .active: lock.becameActive()
            case .background: lock.enteredBackground()
            default: break
            }
        }
    }
}

private struct UnlockScreen: View {
    let lock: AppLock

    var body: some View {
        let method = UnlockMethod()
        ScrollView {
            VStack(spacing: 22) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 60)).foregroundStyle(Color.seafoam).accessibilityHidden(true)
                Text("OpenSnooze is locked")
                    .font(.system(.title, design: .rounded, weight: .bold))
                if let message = lock.message { Text(message) }
                Button(action: lock.unlock) {
                    Label("Unlock with \(method.name)", systemImage: method.symbol)
                        .font(.headline).padding(.horizontal, 22).padding(.vertical, 16)
                        .foregroundStyle(.white).background(Color.actionFill, in: .capsule)
                }
                .disabled(lock.checking)
            }
            .multilineTextAlignment(.center).foregroundStyle(.white)
            .padding(.horizontal, 24).frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .fitVerticalScroll()
        .background { NightSky().ignoresSafeArea() }
    }
}

/// SwiftUI's root overlay is below presented sheets. Cover the entire scene's
/// window synchronously before iOS captures the app switcher snapshot.
private struct SnapshotCover: UIViewRepresentable {
    func makeUIView(context: Context) -> Observer { Observer() }
    func updateUIView(_ uiView: Observer, context: Context) {}

    final class Observer: UIView {
        private let cover = UIView()

        override func didMoveToWindow() {
            super.didMoveToWindow()
            cover.removeFromSuperview()
            let center = NotificationCenter.default
            center.removeObserver(self, name: UIScene.willDeactivateNotification, object: nil)
            center.removeObserver(self, name: UIScene.didActivateNotification, object: nil)
            guard let scene = window?.windowScene else { return }
            center.addObserver(self, selector: #selector(hideContents), name: UIScene.willDeactivateNotification, object: scene)
            center.addObserver(self, selector: #selector(revealContents), name: UIScene.didActivateNotification, object: scene)
            if scene.activationState != .foregroundActive { hideContents() }
        }

        @objc private func hideContents() {
            guard let window else { return }
            cover.backgroundColor = UIColor(Color.dusk)
            cover.frame = window.bounds
            cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            window.addSubview(cover)
        }

        @objc private func revealContents() { cover.removeFromSuperview() }
    }
}
