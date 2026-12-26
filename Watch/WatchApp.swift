import SwiftUI
import WatchConnectivity
import WidgetKit

@MainActor @Observable final class WatchLibrary: NSObject, WCSessionDelegate {
    private(set) var report: PersonalSnapshot?
    private(set) var error = false
    private(set) var received: Date?
    private struct Cache: Codable {
        let report: PersonalSnapshot
        let received: Date
    }
    private let url = URL.applicationSupportDirectory.appending(path: "OpenSnooze/latest.json")

    override init() {
        super.init()
        if !UserDefaults.standard.bool(forKey: "watch.localPause"), let data = try? Data(contentsOf: url), let cache = try? JSONDecoder().decode(Cache.self, from: data),
           (1...14).contains(cache.report.rows.count) {
            report = cache.report
            received = cache.received
        }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    private(set) var paused = UserDefaults.standard.bool(forKey: "watch.localPause")

    private(set) var visible = UserDefaults.standard.bool(forKey: "watch.face")
    var checkInResult: String?
    var sending = false

    func setFace(_ on: Bool) {
        do {
            try WatchGlance.publish(on ? report?.latest : nil)
            visible = on
            UserDefaults.standard.set(on, forKey: "watch.face")
            WidgetCenter.shared.reloadAllTimelines()
        } catch { self.error = true }
    }

    func checkIn(_ rating: Int) {
        guard let row = report?.latest, !sending else { return }
        let request = MorningCheckIn(day: row.day, rested: rating)
        guard WCSession.default.isReachable, let data = try? JSONEncoder().encode(request) else {
            checked(false)
            return
        }
        sending = true
        WCSession.default.sendMessageData(data) { reply in
            Task { @MainActor in self.checked(reply == Data([1])) }
        } errorHandler: { _ in
            Task { @MainActor in self.checked(false) }
        }
    }

    private func checked(_ ok: Bool) {
        sending = false
        checkInResult = ok ? String(localized: "Check-in saved") : String(localized: "Open OpenSnooze on iPhone and try again.")
    }

    private func erase() throws {
        report = nil
        received = nil
        checkInResult = nil
        visible = false
        UserDefaults.standard.removeObject(forKey: "watch.face")
        defer { WidgetCenter.shared.reloadAllTimelines() }
        let removal = Result { try WatchGlance.publish(nil) }
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
        try removal.get()
    }

    func pauseAndClear() {
        paused = true
        UserDefaults.standard.set(true, forKey: "watch.localPause")
        do { try erase(); error = false } catch { self.error = true }
    }

    func resume() {
        paused = false
        UserDefaults.standard.removeObject(forKey: "watch.localPause")
        refresh()
    }

    func refresh() {
        let session = WCSession.default
        guard session.activationState == .activated else { session.activate(); return }
        let value = session.receivedApplicationContext
        guard let shared = value["shared"] as? Bool else { return }
        do {
            if shared {
                guard let data = value[PersonalSnapshot.reportKey] as? Data else {
                    error = true
                    return
                }
                if paused { try erase(); error = false; return }
                let snapshot = try JSONDecoder().decode(PersonalSnapshot.self, from: data)
                guard !snapshot.rows.isEmpty, snapshot.rows.count <= 14 else { return }
                if visible {
                    try WatchGlance.publish(snapshot.latest)
                    WidgetCenter.shared.reloadAllTimelines()
                }
                guard report != snapshot else { error = false; return }
                var directory = url.deletingLastPathComponent()
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                var fields = URLResourceValues()
                fields.isExcludedFromBackup = true
                try directory.setResourceValues(fields)
                let cache = Cache(report: snapshot, received: .now)
                try JSONEncoder().encode(cache).write(to: url, options: [.atomic, .completeFileProtection])
                checkInResult = nil
                report = snapshot
                received = cache.received
            } else {
                try erase()
                if let token = value["remove"] as? String {
                    try session.updateApplicationContext(["removed": token])
                }
            }
            error = false
        } catch { self.error = true }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            if state == .activated { self.refresh() } else { self.error = true }
        }
    }
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        Task { @MainActor in self.refresh() }
    }
}

@main struct OpenSnoozeWatch: App {
    @State private var library = WatchLibrary()
    @State private var clearing = false
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                if let report = library.report {
                    List {
                        NightFace(row: report.latest)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 0, leading: 6, bottom: 0, trailing: 6))
                        if !report.latest.partial {
                            Section("Morning check-in") {
                                Text("1 = exhausted · 5 = well rested").font(.caption2)
                                HStack {
                                    ForEach(1...5, id: \.self) { rating in
                                        Button(String(rating)) { library.checkIn(rating) }
                                            .buttonStyle(.borderless).frame(maxWidth: .infinity, minHeight: 36)
                                    }
                                }.disabled(library.sending)
                                if let message = library.checkInResult { Text(message).font(.caption2) }
                            }
                        }
                        Toggle("Show on watch face", isOn: Binding(get: { library.visible }, set: library.setFace))
                        Section("Last 7 days") {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(report.weeklyAverage).font(.title3.bold())
                                Text(report.weekIncludesEstimates ? String(localized: "Average includes PDF estimates") : String(localized: "Average therapy time")).font(.caption2)
                                HStack(alignment: .bottom, spacing: 5) {
                                    ForEach(0..<7, id: \.self) { i in
                                        let n = report.week[i]
                                        Capsule().fill(n == nil ? Color.gray.opacity(0.45) : Color.mint)
                                            .frame(height: max(3, CGFloat(n?.minutes ?? 0) / CGFloat(max(1, report.week.compactMap { $0?.minutes }.max() ?? 1)) * 40))
                                    }
                                }.accessibilityHidden(true)
                                Text(String(localized: "Through ") + report.latest.day.short).font(.caption2).foregroundStyle(.secondary)
                            }.padding(.vertical, 5)
                        }
                        Section("Recent nights") {
                            ForEach(report.rows.reversed()) { row in
                                NavigationLink {
                                    ScrollView { NightFace(row: row) }.navigationTitle(row.day.short)
                                } label: {
                                    HStack { Text(row.day.short); Spacer(); Text(row.duration).foregroundStyle(.mint) }
                                }
                            }
                        }
                        Button("Clear this Watch", role: .destructive) { clearing = true }
                            .confirmationDialog("Clear reports here and pause updates?", isPresented: $clearing) {
                                Button("Clear and pause", role: .destructive) { library.pauseAndClear() }
                            }
                        if let date = library.received { Text("Synced \(date.formatted())").font(.footnote).foregroundStyle(.secondary) }
                        if library.error { Text("Couldn’t refresh. Open OpenSnooze on iPhone.") }
                    }
                    .privacySensitive()
                    .navigationTitle("OpenSnooze")
                    .navigationBarTitleDisplayMode(.inline)
                } else {
                    ScrollView {
                        Image(systemName: "moon.stars.fill").font(.largeTitle).foregroundStyle(.mint)
                        if library.paused {
                            Text("Watch updates paused").font(.headline)
                            Button("Resume updates") { library.resume() }
                            if library.error { Button("Retry removal") { library.pauseAndClear() } }
                        } else {
                        Text("See your nights").font(.headline)
                        Text("Save a report on your iPhone. In OpenSnooze, go to Settings → At a glance and turn on Apple Watch.").font(.callout)
                        }
                        if library.error { Text("Unlock your watch and try again.") }
                    }.multilineTextAlignment(.center)
                }
            }.tint(.mint)
        }
        .onChange(of: phase) { if phase == .active { library.refresh() } }
    }
}

private struct NightFace: View {
    let row: PersonalSnapshot.Row
    var body: some View {
        VStack(spacing: 3) {
            Label(row.day.short, systemImage: "moon.stars.fill").font(.headline).foregroundStyle(.mint)
            Text(row.duration).font(.system(.title, design: .rounded, weight: .bold)).minimumScaleFactor(0.7)
            Text(row.partial ? String(localized: "Therapy time · Partial") : String(localized: "Therapy time")).font(.caption2)
            Divider()
            if let score = row.score { LabeledContent(row.scoreLabel, value: "\(score)/100") }
            LabeledContent("AHI", value: row.ahiText)
            LabeledContent(row.leakTitle, value: row.leakText + (row.leak == nil ? "" : String(localized: " L/min")))
            if let note = row.readingNote { Text(note).font(.caption2).foregroundStyle(.secondary) }
            if let count = row.mask { LabeledContent("Mask on/off", value: String(count)) }
        }.font(.footnote.monospacedDigit()).padding(.vertical, 3)
    }
}
