import SwiftUI

#if targetEnvironment(macCatalyst)
@MainActor enum DesktopTools {
    static let shared: DesktopInterface? = {
        let main = Bundle.main
        for root in [main.builtInPlugInsURL, main.resourceURL, main.privateFrameworksURL] {
            if let url = root?.appending(path: "MacTools.bundle"),
               let factory = Bundle(url: url)?.principalClass as? DesktopInterface.Type {
                return factory.init()
            }
        }
        return nil
    }()
}

struct MenuBarStatus: View {
    let library: Library
    @AppStorage("mac.status") private var enabled = false
    @Environment(AppLock.self) private var lock
    @Environment(\.scenePhase) private var phase

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { tick in
            let reader = library.airSense
            let night = library.archive?.latestUsable
            let visible = enabled && library.saved && library.archive?.isSample == false && !lock.enabled
            let clock = reader.state.active == nil ? nil : reader.clock
            let elapsed = clock?.elapsed(at: tick.date).map { Int($0 / 60) }
            let title = elapsed.map { minutes in
                let time = String(format: "%d:%02d", minutes / 60, minutes % 60)
                return clock?.pausedAt == nil ? time : "⏸︎ " + time
            } ?? night?.score.map(String.init) ?? "—"
            let lines = visible ? [title, night?.day.label, night?.usageLabel,
                night.map { "AHI " + Measure.events.format($0.ahi, showUnit: false) },
                night.map { $0.leakLabel + " " + Measure.leak.format($0.leak) },
                reader.phase == .connected || reader.phase == .reading ? String(localized: "Connected") : String(localized: "Disconnected")
            ].compactMap { $0 } : []
            Color.clear.onChange(of: lines, initial: true) {
                DesktopTools.shared?.update(title: lines.first, lines: Array(lines.dropFirst()), open: "OpenSnooze")
            }
            .onChange(of: phase, initial: true) {
                if phase == .active { DesktopTools.shared?.restoreFrame() }
            }
        }
        .onDisappear { DesktopTools.shared?.update(title: nil, lines: [], open: "") }
        .allowsHitTesting(false)
    }
}

struct DesktopExport: View {
    let report: TherapyReport
    var original: Archive?
    @State private var failed = false
    var body: some View {
        if let tools = DesktopTools.shared {
            Menu("Save As…", systemImage: "square.and.arrow.down") {
                Button("PDF") { save(report.pdf(), "pdf") }
                if let original {
                    Button("CSV") { save(Transfer.csv(report.archive), "csv") }
                    Button("JSON") {
                        do { save(try Transfer.backup(original), "json") }
                        catch { failed = true }
                    }
                }
            }
            .alert("Couldn’t save on this device", isPresented: $failed) { Button("OK") {} }
            Button("Print…", systemImage: "printer") { tools.printPDF(report.pdf()) }
                .keyboardShortcut("p")
        }
    }

    private func save(_ data: Data, _ ext: String) {
        DesktopTools.shared?.save(data, name: Transfer.filename(from: report.start, through: report.end, extension: ext),
                                  reveal: String(localized: "Reveal in Finder"))
    }
}
#endif
