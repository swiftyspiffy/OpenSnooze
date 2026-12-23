import Foundation
import Testing
@testable import TherapyCore

@MainActor private final class AuthenticationStub: DeviceAuthentication {
    var replies: [@MainActor (AppLock.Result) -> Void] = []
    var cancellations = 0
    func verify(reason: String, reply: @escaping @MainActor (AppLock.Result) -> Void) {
        replies.append(reply)
    }
    func cancel() { cancellations += 1 }
}

@MainActor private func withLock(_ test: (AppLock, AuthenticationStub, UserDefaults) -> Void) {
    let name = "OpenSnooze.Tests.\(UUID())"
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let auth = AuthenticationStub()
    test(AppLock(settings: .init(defaults: defaults), authentication: auth), auth, defaults)
}

@Test @MainActor func appLockOptInAndOptOutRequireVerification() {
    withLock { lock, auth, defaults in
        lock.becameActive()
        #expect(!lock.enabled && !lock.locked && auth.replies.isEmpty)
        lock.setEnabled(true)
        auth.replies[0](.noPasscode)
        #expect(!lock.enabled && lock.message != nil)
        lock.setEnabled(true)
        auth.replies[1](.verified)
        #expect(lock.enabled && !lock.locked && lock.message == nil)
        #expect(AppLock.Settings(defaults: defaults).enabled)
        lock.setEnabled(false)
        auth.replies[2](.cancelled)
        #expect(lock.enabled)
        lock.setEnabled(false)
        auth.replies[3](.verified)
        lock.enteredBackground()
        #expect(!lock.locked && !AppLock.Settings(defaults: defaults).enabled)
    }
}

@Test @MainActor func relaunchRequiresUnlockAndCancelAllowsManualRetry() {
    withLock { lock, auth, defaults in
        lock.setEnabled(true)
        auth.replies[0](.verified)
        let next = AppLock(settings: .init(defaults: defaults), authentication: auth)
        #expect(next.locked && !next.checking)
        next.setEnabled(false)
        #expect(auth.replies.count == 1)
        next.becameActive()
        next.becameActive()
        auth.replies[1](.cancelled)
        next.becameActive()
        #expect(next.locked && !next.checking && auth.replies.count == 2)
        next.unlock()
        auth.replies[2](.failed)
        #expect(next.locked && next.message != nil)
        next.unlock()
        auth.replies[3](.verified)
        #expect(!next.locked && !next.checking)
        next.enteredBackground()
        #expect(next.locked && !next.checking)
    }
}

@Test @MainActor func backgroundInvalidatesInFlightRequests() {
    withLock { lock, auth, _ in
        lock.setEnabled(true)
        auth.replies[0](.verified)
        lock.setEnabled(false)
        lock.enteredBackground()
        auth.replies[1](.verified)
        #expect(lock.enabled && lock.locked)
        lock.becameActive()
        lock.enteredBackground()
        lock.becameActive()
        auth.replies[2](.verified)
        #expect(lock.locked && lock.checking && auth.cancellations == 2)
        auth.replies[3](.verified)
        #expect(!lock.locked && !lock.checking)
    }
}

@Test @MainActor func eachWindowNeedsItsOwnUnlockAfterEnabling() {
    withLock { _, _, defaults in
        let settings = AppLock.Settings(defaults: defaults)
        let firstAuth = AuthenticationStub(), secondAuth = AuthenticationStub()
        let first = AppLock(settings: settings, authentication: firstAuth)
        let second = AppLock(settings: settings, authentication: secondAuth)
        first.setEnabled(true)
        firstAuth.replies[0](.verified)
        #expect(second.locked && !first.locked)
        second.unlock()
        secondAuth.replies[0](.verified)
        #expect(!second.locked)
        first.setEnabled(false)
        firstAuth.replies[1](.verified)
        first.setEnabled(true)
        firstAuth.replies[2](.verified)
        #expect(second.locked && !first.locked)
    }
}
