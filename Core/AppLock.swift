import Foundation
import Observation

@MainActor protocol DeviceAuthentication {
    func verify(reason: String, reply: @escaping @MainActor (AppLock.Result) -> Void)
    func cancel()
}

/// Only the preference is shared. Unlocking one iPad window doesn't unlock another.
@MainActor @Observable final class AppLock {
    @MainActor @Observable final class Settings {
        private let defaults: UserDefaults
        fileprivate var revision = UUID()
        fileprivate(set) var enabled: Bool {
            didSet {
                revision = UUID()
                defaults.set(enabled, forKey: "privacy.appLock")
            }
        }

        init(defaults: UserDefaults = .standard) {
            self.defaults = defaults
            enabled = defaults.bool(forKey: "privacy.appLock")
        }
    }

    enum Result { case verified, cancelled, noPasscode, failed }
    private let settings: Settings
    private let authentication: DeviceAuthentication
    private var unlockedFor: UUID?
    private var attemptedUnlockFor: UUID?
    private var attempt: UUID?
    private(set) var message: String?

    var enabled: Bool { settings.enabled }
    var locked: Bool { enabled && unlockedFor != settings.revision }
    var checking: Bool { attempt != nil }

    init(settings: Settings, authentication: DeviceAuthentication) {
        self.settings = settings
        self.authentication = authentication
    }

    func becameActive() {
        // A system authentication sheet can itself cause inactive → active.
        // Never re-prompt after cancellation until the next foreground session.
        if locked && attemptedUnlockFor != settings.revision { unlock() }
    }

    func enteredBackground() {
        attempt = nil
        authentication.cancel()
        unlockedFor = nil
        attemptedUnlockFor = nil
        message = nil
    }

    func unlock() {
        guard locked, !checking else { return }
        attemptedUnlockFor = settings.revision
        verify(reason: String(localized: "Unlock OpenSnooze to view your reports."), change: nil)
    }

    func setEnabled(_ newValue: Bool) {
        guard !locked, !checking, newValue != enabled else { return }
        let reason = newValue ? String(localized: "Confirm to turn on the OpenSnooze app lock.")
                              : String(localized: "Confirm to turn off the OpenSnooze app lock.")
        verify(reason: reason, change: newValue)
    }

    private func verify(reason: String, change: Bool?) {
        message = nil
        let id = UUID()
        let revision = settings.revision
        attempt = id
        authentication.verify(reason: reason) { [weak self] result in
            guard let self, attempt == id else { return }
            attempt = nil
            guard settings.revision == revision else { return }
            switch result {
            case .verified:
                if let change { settings.enabled = change }
                unlockedFor = enabled ? settings.revision : nil
            case .cancelled: break
            case .noPasscode:
                message = String(localized: "Set a device passcode in Settings, then try again.")
            case .failed:
                message = String(localized: "Couldn’t verify your identity. Please try again.")
            }
        }
    }
}
