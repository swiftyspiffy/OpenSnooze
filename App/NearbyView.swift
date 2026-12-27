import CoreBluetooth
import SwiftUI

struct NearbyView: View {
    @Environment(\.walkthrough) private var guide
    @Bindable var sync: NearbySync
    @State private var confirmLocked = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var peer: String { sync.phone ? String(localized: "iPad or Mac") : "iPhone" }

    private var backgroundAdvice: String {
        if !sync.backgroundEnabled {
            return sync.lastSuccess == nil
                ? String(localized: "Sync once with both apps open to unlock this option.")
                : String(localized: "Enable this on both devices to sync while you use other apps. Reports can sync even with App Lock on.")
        }
        if phase == .active {
            if CBManager.authorization == .denied || CBManager.authorization == .restricted {
                return String(localized: "Allow Bluetooth in Settings so your devices can find each other. You can still sync with both apps open.")
            }
            if UIApplication.shared.backgroundRefreshStatus != .available {
                return String(localized: "Background App Refresh is unavailable. Check Settings and Low Power Mode. You can still sync with both apps open.")
            }
        }
        return String(localized: "Keep both devices nearby with Wi-Fi and Bluetooth on. Your devices decide when to try, so updates can take time.")
    }

    private var message: (String, String) {
        switch sync.state {
        case .off:
            (String(localized: "Bring your nights together"), String(localized: "View your reports on both devices. Only one needs to connect to your CPAP."))
        case .paused:
            (String(localized: "Sync paused"), String(localized: "Finish reviewing any import, exit sample data and keep both apps unlocked. We’ll retry automatically."))
        case .storage:
            (String(localized: "Couldn’t save on this device"), String(localized: "Check that your device is unlocked and has free space. Your saved reports are safe."))
        case .keychain:
            (String(localized: "Waiting for the pairing key"), String(localized: "Start on your iPhone. Check that both devices use the same Apple Account with iCloud Passwords & Keychain turned on. The first connection can take a few minutes."))
        case .looking:
            (String(localized: "Looking for your \(peer)"), sync.backgroundEnabled
                ? String(localized: "For a faster sync, open OpenSnooze on your \(peer) nearby.")
                : String(localized: "Open OpenSnooze on your \(peer) and turn on sync there too. Keep both apps open nearby."))
        case .connecting:
            (String(localized: "Connecting securely"), String(localized: "Checking that your devices share the same pairing key."))
        case .exchanging:
            (String(localized: "Syncing your reports"), String(localized: "Keep your devices nearby. If the connection drops, we’ll try again."))
        case .current:
            (String(localized: "Connected"), String(localized: "Your reports are up to date."))
        case .retrying:
            (String(localized: "Trying again"), String(localized: "Your saved nights are safe. Check Wi-Fi and keep the other app open nearby."))
        case .network:
            (String(localized: "Check local network access"), String(localized: "Allow Local Network in Settings on both devices. We’ll keep trying."))
        case .changed:
            (String(localized: "Check your Apple Account"), String(localized: "The pairing key changed. Confirm the account on both devices before turning sync off and on again."))
        case .tooLarge:
            (String(localized: "Report too large"), String(localized: "This library exceeds the transfer limit. Use Reports & files to export one machine at a time."))
        case .conflict:
            (String(localized: "Couldn’t combine reports"), String(localized: "Update both devices to the same version. Your saved reports are safe. If this continues, use Help & feedback."))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 12) {
                        HStack(spacing: 16) {
                            Image(systemName: "iphone").font(.system(size: 44))
                            Image(systemName: sync.state == .current ? "checkmark.circle.fill" : "arrow.left.arrow.right")
                                .font(.title2.bold()).foregroundStyle(Color.seafoam)
                                .symbolEffect(.pulse, isActive: !reduceMotion && sync.state == .exchanging)
                            Image(systemName: UIDevice.current.userInterfaceIdiom == .mac ? "desktopcomputer" : "ipad").font(.system(size: 56))
                        }.accessibilityHidden(true)
                        Text(message.0).font(.system(.title2, design: .rounded, weight: .bold))
                        Text(message.1).font(.body)
                    }
                    .multilineTextAlignment(.center).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .listRowBackground(NightSky())
                }
                Section {
                    Toggle("Sync nearby reports", isOn: Binding(get: { sync.enabled }, set: sync.setEnabled))
                        .font(.headline)
                        .guideStep(guide == .sync && !sync.enabled, String(localized: "Turn on nearby sync on both devices."))
                    if sync.enabled {
                        if let last = sync.lastSuccess {
                            LabeledContent("Last sync", value: last.formatted(date: .abbreviated, time: .shortened))
                        }
                        Button("Sync now", systemImage: "arrow.triangle.2.circlepath") { sync.syncNow() }
                            .disabled(sync.state == .exchanging || sync.state == .connecting)
                            .guideStep(guide == .sync && sync.state != .current, String(localized: "Open both apps nearby, then tap here."))
                    }
                } footer: {
                    Text("Both devices send and receive all saved machine histories, including names, dates, readings and graphs. Only a random pairing key goes into iCloud Keychain.")
                }
                #if !targetEnvironment(macCatalyst)
                if sync.enabled {
                    Section {
                        Toggle("Try in the background", isOn: Binding(
                            get: { sync.backgroundEnabled }, set: sync.setBackgroundEnabled
                        ))
                        .disabled(sync.lastSuccess == nil && !sync.backgroundEnabled)
                    } footer: {
                        Text(backgroundAdvice)
                    }
                }
                if sync.enabled && sync.backgroundEnabled {
                    Section {
                        Toggle("Sync while this \(sync.phone ? "iPhone" : "iPad") is locked", isOn: Binding(
                            get: { sync.lockedEnabled },
                            set: { if $0 { confirmLocked = true } else { sync.setLockedEnabled(false) } }
                        ))
                    } footer: {
                        Text(sync.lockedEnabled
                             ? String(localized: "After a restart, unlock this device once. You can then open OpenSnooze on your nearby \(peer) and leave this device locked. App Lock still protects the screen.")
                             : String(localized: "Leave this off to require this device to be unlocked. Turn it on only on devices you want to sync while locked."))
                    }
                    .alert("Allow sync while locked?", isPresented: $confirmLocked) {
                        Button("Allow") { sync.setLockedEnabled(true) }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("OpenSnooze will be able to read and update your saved reports and use a local copy of the pairing key while this device is locked. Reports stay encrypted. After a restart, unlock this device once to resume sync.")
                    }
                }
                #endif
                Section("How to connect") {
                    Label("Use the same Apple Account and turn on Passwords & Keychain in iCloud on both devices.", systemImage: "1.circle.fill")
                    Label("Turn on nearby sync on your iPhone first, then on your other device.", systemImage: "2.circle.fill")
                    Label("Allow Local Network and keep both apps open nearby for the first sync.", systemImage: "3.circle.fill")
                    if sync.enabled {
                        Button("Open app settings", systemImage: "gearshape") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    }
                }
                Section {
                    DisclosureGroup("What stays on this device?") {
                        Text("Your Bluetooth pairing, Apple Health data, alerts, smart home connections and app lock stay separate. Receiving nights won’t trigger your home routines.")
                        Text("Removing reports here leaves the other device’s copies intact. Clearing all reports turns off sync here. If you enable it again, reports on the other device can return.")
                    }
                }
            }
            .fitVerticalScroll()
            .navigationTitle("Nearby sync").navigationBarTitleDisplayMode(.inline)
            .alert("Couldn’t change locked sync", isPresented: $sync.protectionProblem) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Check that this device is unlocked and has free space. Sync once with both apps open, then try again.")
            }
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) } }
        }
    }
}
