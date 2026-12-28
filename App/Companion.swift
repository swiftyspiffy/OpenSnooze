import SwiftUI
import StoreKit
import UniformTypeIdentifiers
import UserNotifications

// Keychain items may outlive an install. Mark the two migrations independently
// so a locked Keychain never counts as a successful reset. Prior builds already
// persisted the first-launch choice, including an explicit refusal.
@MainActor enum InstallConsent {
    private static let legacyInstallation = UserDefaults.standard.string(forKey: "metricsChoice") != nil
    static func needsReset(_ key: String) -> Bool {
        let defaults = UserDefaults.standard
        let flag = "installed.v1." + key
        if defaults.object(forKey: flag) == nil { defaults.set(legacyInstallation, forKey: flag) }
        return !defaults.bool(forKey: flag)
    }
    static func didReset(_ key: String) { UserDefaults.standard.set(true, forKey: "installed.v1." + key) }
}

@MainActor final class CompanionDelegate: NSObject, UIApplicationDelegate {
    let library = Library()
    let appLock = AppLock.Settings()

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Capture install state before the welcome screen can record a new choice.
        library.whatsNew?.baselineNewInstall()
        _ = InstallConsent.needsReset("monitor")
        _ = InstallConsent.needsReset("home")
        let launch = DeveloperLog.shared.begin(.launch)
        defer { DeveloperLog.shared.finish(launch, .ready) }
        NotificationCenter.default.addObserver(self, selector: #selector(powerChanged(_:)), name: .NSProcessInfoPowerStateDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(thermalChanged(_:)), name: ProcessInfo.thermalStateDidChangeNotification, object: nil)
        logPower()
        logThermal()
        WatchBridge.shared.library = library
        library.nearby.registerBackgroundRefresh()
        UNUserNotificationCenter.current().delegate = Alerts.shared
        HomeHub.shared.resume()
        library.airSense.restoreMonitoring()
        library.collectNights()
        return true
    }

    // ProcessInfo notifications can arrive on the posting thread.
    @objc nonisolated private func powerChanged(_ notification: Notification) {
        Task { @MainActor in self.logPower() }
    }

    @objc nonisolated private func thermalChanged(_ notification: Notification) {
        Task { @MainActor in self.logThermal() }
    }

    private func logPower() {
        DeveloperLog.shared.log(.power, ProcessInfo.processInfo.isLowPowerModeEnabled ? .enabled : .disabled)
    }

    private func logThermal() {
        let state = ProcessInfo.processInfo.thermalState
        DeveloperLog.shared.log(.thermal, state == .serious || state == .critical ? .unavailable : .ready, count: state.rawValue)
    }

    func applicationDidReceiveMemoryWarning(_ application: UIApplication) {
        DeveloperLog.shared.log(.memory, .unavailable)
    }

    func applicationProtectedDataWillBecomeUnavailable(_ application: UIApplication) {
        DeveloperLog.shared.log(.protectedFiles, .locked)
        library.nearby.protectionChanged(available: false)
    }

    func applicationProtectedDataDidBecomeAvailable(_ application: UIApplication) {
        ActivityHistory.shared.log(.unlocked)
        library.airSense.restoreMonitoring()
        HomeHub.shared.resume()
        library.nearby.protectionChanged(available: true)
        library.collectNights()
    }
}

@main struct Companion: App {
    @UIApplicationDelegateAdaptor(CompanionDelegate.self) private var delegate
    @Environment(\.scenePhase) private var phase
    @AppStorage("appearance") private var theme = Theme.system
    var body: some Scene {
        WindowGroup {
            ProtectedRoot(library: delegate.library, settings: delegate.appLock)
                .modifier(ReadingMode())
                .modifier(HingeInput())
                .environment(delegate.library.support)
                .environment(delegate.library)
                .preferredColorScheme(theme.scheme)
        }
        .commands { ReportCommands() }
        .onChange(of: phase, initial: true) {
            switch phase {
            case .background:
                ActivityHistory.shared.log(.background)
                delegate.library.airSense.enterBackground()
                ActivityHistory.shared.flush()
                Task { await delegate.library.support.flush() }
                DeveloperLog.shared.flush()
            case .active:
                ActivityHistory.shared.log(.foreground)
                WatchBridge.shared.retryRemoval()
                HomeHub.shared.resume()
                delegate.library.collectNights()
                if delegate.library.machineArea == nil { delegate.library.microMonitor.checkWhileActive() }
                delegate.library.refreshMissing()
                NotificationSettings.shared.refreshBedtime()
                delegate.library.airSense.resume()
            default: break
            }
        }
        WindowGroup("Nightly report", id: "night", for: ReportWindow.self) { $report in
            if let report {
                ProtectedRoot(library: delegate.library, settings: delegate.appLock, report: report)
                    .modifier(ReadingMode()).environment(delegate.library.support).environment(delegate.library)
                    .preferredColorScheme(theme.scheme)
            }
        }
        .commandsRemoved()
        #if targetEnvironment(macCatalyst)
        WindowGroup("Settings", id: "preferences", for: String.self) { _ in
            ProtectedRoot(library: delegate.library, settings: delegate.appLock, preferences: true)
                .modifier(ReadingMode()).environment(delegate.library.support).environment(delegate.library)
                .preferredColorScheme(theme.scheme)
        }.commandsRemoved()
        #endif
    }
}

enum Theme: String, CaseIterable {
    case system = "System", light = "Light", dark = "Dark"
    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

extension Color {
    // Opaque ink keeps labels readable inside tinted buttons and grouped lists.
    static let detailText = Color(uiColor: UIColor { traits in
        if traits.accessibilityContrast == .high { return .label }
        return traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.76, green: 0.78, blue: 0.82, alpha: 1)
            : UIColor(red: 0.31, green: 0.34, blue: 0.39, alpha: 1)
    })

    private static func ink(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }

    static let chartAmber = ink(light: UIColor(red: 0.60, green: 0.28, blue: 0.02, alpha: 1),
                                dark: UIColor(red: 1, green: 0.71, blue: 0.34, alpha: 1))
    static let chartRose = ink(light: UIColor(red: 0.73, green: 0.07, blue: 0.27, alpha: 1),
                               dark: UIColor(red: 1, green: 0.49, blue: 0.62, alpha: 1))
    static let chartIndigo = ink(light: UIColor(red: 0.30, green: 0.26, blue: 0.76, alpha: 1),
                                 dark: UIColor(red: 0.65, green: 0.66, blue: 1, alpha: 1))

    static let actionFill = Color(red: 0.01, green: 0.40, blue: 0.39)
    static let lagoon = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 0.40, green: 0.89, blue: 0.80, alpha: 1)
                                           : UIColor(red: 0.01, green: 0.42, blue: 0.41, alpha: 1)
    })
    static let seafoam = Color(red: 0.51, green: 0.94, blue: 0.82)
    static let dusk = Color(red: 0.07, green: 0.12, blue: 0.23)
}

// Keep all demo safeguards. Only the simulator used for store media can
// hide the demo banner, and only for this launch.
enum StoreCapture {
    #if DEBUG && targetEnvironment(simulator)
    static let enabled = ProcessInfo.processInfo.arguments.contains("OpenSnoozeStoreCapture")
    #else
    static let enabled = false
    #endif
}

struct Root: View {
    @Bindable var library: Library
    @Binding var selection: Int
    @AppStorage("open.connections") private var openConnections = false
    @AppStorage("workspace.sidebar") private var sidebar = true
    @SceneStorage("workspace.date") private var currentDay = UIDevice.current.hasLargeDisplay ?
        UserDefaults.standard.string(forKey: "workspace.lastDay") ?? "" : ""
    @Environment(\.horizontalSizeClass) private var horizontal
    @State private var removing = false
    @State private var reporting: ReportContext?
    @State private var destination: ReportDestination?
    @Environment(JournalSession.self) private var journal
    @State private var reviewingImport = false
    @State private var lastAction: CGPoint?
    @State private var shareThisImport = true
    @State private var askingForMetrics = false
    @State private var bedside = false
    @AppStorage("highContrast") private var highContrast = false
    @Environment(\.requestReview) private var requestReview

    @Environment(\.hingePartlyOpen) private var hinge

    @ToolbarContentBuilder private var machineTools: some ToolbarContent {
        if #available(iOS 27.1, *), hinge != nil, library.book.machines.count > 1 {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    MachinePicker(library: library).pickerStyle(.inline)
                } label: {
                    Label("Show nights from", systemImage: "externaldrive")
                }
            }.visibilityPriority(.high)
        } else {
            ToolbarItem(placement: .topBarLeading) { MachinePicker(library: library).labelsHidden() }
        }
    }

    private func importSummary(_ item: Archive) -> some View {
        Section(item.source.localizedLabel) {
            if !item.incomplete && !item.isSample {
                if library.newPairing != nil || item.source == TranscendLog.source || item.source == HMS.source || item.source == DreamStationLog.source {
                    TransferSteps(stage: 2)
                }
                Label("Ready to review", systemImage: "checkmark.circle.fill")
                    .font(.headline).foregroundStyle(Color.lagoon)
            }
            LabeledContent("Nights", value: "\(item.nights.count)")
            LabeledContent("First night", value: item.nights.first?.day.label ?? "—")
            LabeledContent("Last night", value: item.nights.last?.day.label ?? "—")
            if item.source == MyAirAccount.source {
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent("Nights with a score", value: String(item.nights.filter { $0.score != nil }.count))
                    LabeledContent("With events per hour", value: String(item.nights.filter { $0.ahi != nil }.count))
                    if !item.awards.isEmpty { LabeledContent("Milestones", value: String(item.awards.count)) }
                }.monospacedDigit()
                Text("Includes mask use and leak when available. Days without use are skipped.")
                Label("Account details and serial numbers stay private. Saving won’t trigger alerts or smart home events.", systemImage: "lock.fill")
                    .font(.footnote).foregroundStyle(Color.detailText)
            } else if let periods = item.periods, let end = periods.first?.end {
                LabeledContent("Nights with events per hour", value: String(item.nights.filter { $0.ahi != nil }.count))
                LabeledContent("Report through", value: end.label)
                NavigationLink { MyAirPeriodsView(periods: periods) } label: {
                    Label("Check PDF summaries", systemImage: "doc.text")
                }
                Text("We estimate daily use from the bars in your PDF. Only the last 30 days have a chart for events per hour. Days without recorded use are skipped.")
                Text("OpenSnooze saves the readings and summaries. Your original PDF and personal details stay out of the import.")
                    .font(.footnote).foregroundStyle(Color.detailText)
            } else {
                LabeledContent("Report date", value: item.created.formatted())
                LabeledContent("Detailed nights", value: String(item.nights.filter { $0.timeline != nil || $0.traces != nil }.count))
            }
            if item.isSample { Text("Sample data can only be previewed.") }
            if item.incomplete {
                Label("Some source requests or records were missing. Only readable data will appear.", systemImage: "exclamationmark.triangle")
                ReportButton(screen: .review, issue: .partial)
            }
        }
    }

    private var reviewReady: Bool {
        !bedside && library.support.reviewPending && phase == .active && journal.draft == nil &&
        (selection == 0 || selection == 3) &&
        !StoreCapture.enabled && library.archive?.isSample != true && library.support.consent != .undecided &&
        !askingForMetrics && !reviewingImport && !library.showingNearby && !library.picking && !library.reading && !removing &&
        !openConnections && NotificationSettings.shared.pending == nil && library.incoming == nil && library.candidate == nil && library.connection == nil &&
        library.problem == nil && reporting == nil && destination == nil
    }

    @MainActor private func requestReviewWhenReady() async {
        guard reviewReady else { return }
        // Let the save confirmation finish. A system sheet can outlive its SwiftUI binding.
        do { try await Task.sleep(for: .seconds(library.receipt?.imported == nil ? 4 : 11)) } catch { return }
        #if DEBUG
        let isBeta = false
        #else
        // Never prompt for sign-in or force a receipt refresh. If the transaction
        // isn't available, try again the next time the report becomes active.
        guard case .verified(let transaction) = try? await AppTransaction.shared else { return }
        let isBeta = transaction.environment == .sandbox
        #endif
        for _ in 0..<60 {
            guard !Task.isCancelled, reviewReady else { return }
            let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
                .filter { $0.activationState == .foregroundActive }.compactMap(\.keyWindow)
            if !windows.isEmpty && windows.allSatisfy({ $0.rootViewController?.presentedViewController == nil }) {
                if library.support.takeReviewRequest(isBeta: isBeta) { requestReview() }
                return
            }
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
        }
    }

    private var pendingDestination: ReportDestination? {
        guard phase == .active, library.saved, library.archive != nil, !askingForMetrics,
              journal.draft == nil, library.connection == nil, !reviewingImport, !library.showingNearby,
              !library.reading, !library.picking, library.candidate == nil, reporting == nil else { return nil }
        guard case .report(let target) = NotificationSettings.shared.pending else { return nil }
        return target
    }

    @Environment(\.scenePhase) private var phase
    var body: some View {
        VStack(spacing: 0) {
            if let archive = library.archive, let last = archive.nights.last {
                // The adaptive tab bar and navigation controls need their own space below the banner.
                if archive.isSample && !StoreCapture.enabled {
                    HStack {
                        Label("Sample data", systemImage: "sparkles").font(.footnote.weight(.medium))
                        Spacer()
                        Button {
                            library.archive = nil
                            selection = 0
                            library.collectNights()
                        } label: {
                            Text("Exit sample").font(.footnote.bold()).frame(minHeight: 44)
                        }
                        .buttonStyle(.borderless)
                    }
                    .padding(.horizontal)
                    .background(highContrast ? AnyShapeStyle(.background) : AnyShapeStyle(.thinMaterial))
                }
                let wide = UIDevice.current.hasLargeDisplay && horizontal == .regular
                HStack(spacing: 0) {
                    if wide && sidebar { WorkspaceSidebar(selection: $selection) }
                    TabView(selection: $selection) {
                        Tab("Night", systemImage: "moon.stars", value: 0) {
                            NavigationStack {
                                Dashboard(archive: archive, selected: archive.nights.first { $0.day.iso == currentDay } ?? archive.latestUsable ?? last, remembered: $currentDay)
                                    .toolbar { machineTools }
                            }.toolbar(wide ? .hidden : .automatic, for: .tabBar)
                        }
                        Tab("History", systemImage: "chart.bar", value: 1) {
                            NavigationStack {
                                HistoryView(archive: archive, end: archive.latestUsable?.day ?? last.day)
                                    .toolbar { machineTools }
                            }.toolbar(wide ? .hidden : .automatic, for: .tabBar)
                        }
                        Tab("Equipment", systemImage: "facemask", value: 2) {
                            NavigationStack { EquipmentView(archive: archive, library: library) }.toolbar(wide ? .hidden : .automatic, for: .tabBar)
                        }
                        Tab("Settings", systemImage: "gearshape.fill", value: 3) {
                            NavigationStack { SettingsView(library: library, archive: archive, selection: $selection, removing: $removing) }.toolbar(wide ? .hidden : .automatic, for: .tabBar)
                        }
                    }
                    .tabViewStyle(.tabBarOnly)
                    .id(library.book.selected)
                }
            } else {
                Welcome(library: library, removing: $removing, showingPrompt: askingForMetrics)
            }
        }
        .onChange(of: currentDay) {
            if library.saved && UIDevice.current.hasLargeDisplay {
                UserDefaults.standard.set(currentDay, forKey: "workspace.lastDay")
            }
        }
        .onChange(of: library.saved) {
            if !library.saved { currentDay = ""; selection = 0 }
        }
        .modifier(ReportInput(library: library, selection: $selection, sidebar: $sidebar, currentDay: $currentDay,
            enabled: !bedside && !askingForMetrics && !reviewingImport && !library.reading && !library.picking &&
                !library.showingNearby && !removing && library.connection == nil && library.candidate == nil &&
                library.incoming == nil && library.problem == nil && reporting == nil && destination == nil &&
                journal.draft == nil && library.support.consent != .undecided && !StoreCapture.enabled))
        .gesture(NoticeLocation(enabled: hinge != nil, point: $lastAction))
        .modifier(BedsidePresenter(reader: library.airSense, presented: $bedside,
            available: library.archive?.isSample != true && !StoreCapture.enabled &&
                library.support.consent != .undecided && !askingForMetrics && !reviewingImport &&
                library.connection == nil && !openConnections && library.candidate == nil &&
                !library.reading && !library.picking && !library.showingNearby && !removing &&
                destination == nil && reporting == nil && journal.draft == nil && library.problem == nil))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if hinge == nil { SaveNotice(library: library) { destination = $0 } }
        }
        .overlay {
            GeometryReader { proxy in
                let origin = proxy.frame(in: .global).origin
                let tap = lastAction.map { CGPoint(x: $0.x - origin.x, y: $0.y - origin.y) }
                let panel = proxy.foldLayout.noticePane(at: tap)
                if hinge != nil {
                    SaveNotice(library: library) { destination = $0 }.inPane(panel, alignment: .bottom)
                }
                if library.reading {
                    Color.black.opacity(0.18)
                    ProgressView("Reading report…").padding(24)
                        .background(.regularMaterial, in: .rect(cornerRadius: 20)).inPane(panel)
                }
            }
            if phase == .background || (phase == .inactive && !ProcessInfo.processInfo.isMacCatalystApp) {
                Color.dusk.ignoresSafeArea().overlay { Image(systemName: "moon.stars.fill").font(.largeTitle).foregroundStyle(Color.seafoam) }
            }
        }
        .onAppear {
            if StoreCapture.enabled { library.archive = .example() }
            else { askingForMetrics = library.support.consent == .undecided }
        }
        .modifier(MicroReconnect(library: library, ready: !bedside && !askingForMetrics && !reviewingImport && !removing &&
            !library.showingNearby && journal.draft == nil && reporting == nil && destination == nil && library.problem == nil))
        .modifier(MissingReportRouting(library: library, ready: !askingForMetrics && library.connection == nil &&
            !library.picking && library.candidate == nil && !library.showingNearby && destination == nil && journal.draft == nil))
        .onChange(of: openConnections && !askingForMetrics && library.connection == nil, initial: true) {
            if openConnections && !askingForMetrics && library.connection == nil {
                openConnections = false
                library.connection = .status
            }
        }
        .diagnosticSheet(isPresented: $library.showingNearby, onDismiss: { library.walkthrough = nil }) {
            NearbyView(sync: library.nearby).environment(\.walkthrough, library.walkthrough)
        }
        .diagnosticSheet(isPresented: $askingForMetrics) { MetricsWelcome() }
        .modifier(JournalPresenter(store: library.notebook, enabled: destination == nil))
        .onChange(of: pendingDestination, initial: true) { _, target in
            guard let target else { return }
            NotificationSettings.shared.pending = nil
            destination = target
        }
        .diagnosticSheet(item: $destination) { target in
            OpenReport(library: library, target: target)
                .modifier(JournalPresenter(store: library.notebook))
        }
        .task(id: reviewReady) { await requestReviewWhenReady() }
        .fileImporter(isPresented: $library.picking, allowedContentTypes: ReportInput.types) { result in
            switch result {
            case .success(let url): Task { await library.read(url) }
            case .failure: library.failed(.files, .read, String(localized: "Couldn’t open that file. Try choosing it again."))
            }
        }
        .diagnosticSheet(item: $library.connection, onDismiss: {
            library.walkthrough = nil
            library.findMachine = nil
            library.cardURL = nil
            library.cardDrop = nil
            library.screenshotDrop = []
            if let report = library.incoming {
                library.incoming = nil
                library.candidate = report
            }
        }) { ConnectionSheet(connection:$0, library:library).presentationSizing(.page).environment(\.walkthrough, library.walkthrough) }
        .reportSheet(isPresented: Binding(get: { library.candidate != nil }, set: { if !$0 { library.candidate = nil } }), onDismiss: {
            reviewingImport = false
            shareThisImport = true
            library.importTarget = nil
            library.makeNew = false
            library.airSenseReview = nil
            library.microReview = nil
            library.dreamStationReview = nil
            library.dashboardEntry = false
            library.collectNights()
        }) {
            if let item = library.candidate {
                NavigationStack {
                    GeometryReader { proxy in
                        let layout = proxy.foldLayout
                        if layout.second != nil {
                            List { importSummary(item) }.fitVerticalScroll().inPane(layout.first)
                        }
                        List {
                            if layout.second == nil { importSummary(item) }
                            ImportOptions(library: library, item: item, share: $shareThisImport) {
                                // Save is in the second pane. Drop the tap that opened the review.
                                lastAction = nil
                                selection = 0
                            }
                        }
                        .fitVerticalScroll()
                        .inPane(layout.second ?? layout.first)
                    }
                    .background(Color(uiColor: .systemGroupedBackground))
                    .navigationTitle("Review import").navigationBarTitleDisplayMode(.inline)
                    .onAppear { reviewingImport = true }
                    .helpTools(.review, issue: item.incomplete ? .partial : nil)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { library.candidate = nil }.keyboardShortcut(.cancelAction) } }
                }.presentationSizing(.page)
                    .presentationDetents(!UIDevice.current.hasLargeDisplay && item.periods == nil && item.source != MyAirAccount.source ? [.medium, .large] : [.large])
            }
        }
        .diagnosticSheet(item: $reporting) { context in
            FeedbackView(kind: .problem, context: context, support: library.support)
        }
        .alert("Report unavailable", isPresented: Binding(
            get: { library.problem != nil && library.support.consent != .undecided && !askingForMetrics && !reviewingImport },
            set: { if !$0 { library.dismissProblem() } }
        ), presenting: library.problem) { problem in
            Button("Report this problem") { reporting = problem.context }
            Button("OK", role: .cancel) {}
        } message: { problem in Text(problem.message) }
        .alert("Remove all reports?", isPresented: $removing) {
            Button("Remove", role: .destructive) { library.clear(); selection = 0 }
            Button("Remove and stop sharing", role: .destructive) { library.clear(stopSharing: true); selection = 0 }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This deletes your journal, equipment log, local history, saved AirSense nights, widget data and reminders. It turns off nearby sync, automatic night saves, scheduled summaries, bedtime and equipment reminders. Remove keeps Bluetooth listening and live smart home sharing as configured. Choose Remove and stop sharing to turn both off. Other devices keep their copies. Your source file and machine stay unchanged.") }
    }
}

extension EnvironmentValues {
    @Entry var reportBook: MachineLibrary?
}

// A report opened from a notification can belong to a different machine than the selected one.
private struct OpenReport: View {
    let library: Library
    let target: ReportDestination
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                switch target {
                case .night(let date, let id):
                    if let book = library.book.viewing(id), let report = book.current,
                       let night = report.nights.first(where: { $0.day == date }) {
                        Dashboard(archive: report, selected: night).environment(\.reportBook, book)
                    } else { missing }
                case .session(let stop, let id):
                    if let book = library.book.viewing(id), let report = book.current,
                       let night = report.nights.last(where: { night in
                           night.intervals.contains { abs($0.end.timeIntervalSince(stop)) <= 120 }
                       }) {
                        Dashboard(archive: report, selected: night).environment(\.reportBook, book)
                    } else {
                        ContentUnavailableView("Your report isn’t ready yet.", systemImage: "clock")
                    }
                case .week(let end, let id):
                    if let book = library.book.viewing(id), let report = book.current, !report.period(ending: end, days: 7).isEmpty {
                        HistoryView(archive: report, end: end, range: 7).environment(\.reportBook, book)
                    } else { missing }
                case .part(let id):
                    if library.notebook.book.supplies.contains(where: { $0.id == id }) {
                        EquipmentLog(library: library, focusedPart: id)
                    } else { missing }
                }
            }
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) } }
        }
    }

    private var missing: some View {
        ContentUnavailableView("No record", systemImage: "calendar.badge.exclamationmark")
    }
}

struct Welcome: View {
    let library: Library
    @Binding var removing: Bool
    var preview = false
    var showingPrompt = false
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        GeometryReader { space in
            let layout = WelcomeLayout(size: space.size, largeText: type.isAccessibilitySize)
            ReportPages(centered: true, singlePage: layout.stacked, maximumWidth: layout.stacked ? 922 : nil,
                        compactColumns: space.size.height < 500) { mode in
                WelcomeHeading(mode: mode, layout: layout)
                if layout.splitActions(mode) { actions(roomy: mode == .columns && space.size.height >= 760) }
            } detail: { mode in
                let paired = layout.pairedGroups(mode)
                let wide = mode == .columns && space.size.width >= 960 && space.size.height >= 760
                let roomy = paired || wide
                VStack(spacing: paired ? max(22, space.size.height * 0.036) : wide ? 24 : 10) {
                    WelcomeSources(library: library, preview: preview, paired: paired, compact: layout.compactSources(mode),
                                   narrow: paired ? space.size.width < 800 : mode == .columns && space.size.width < 652,
                                   rowHeight: layout.rowHeight(mode))
                    if !layout.splitActions(mode) { actions(roomy: roomy) }
                }
                .frame(maxWidth: paired ? 910 : wide ? 528 : 470)
                .padding(.horizontal, paired ? 12 : 5)
                .frame(maxWidth: .infinity)
            }
            .foregroundStyle(.white)
            .opacity(showingPrompt ? 0 : 1)
            .animation(.easeOut(duration: 0.25), value: showingPrompt)
        }
        .backgroundPreferenceValue(WelcomeHorizon.self) { anchor in
            GeometryReader { proxy in
                if let anchor {
                    let slot = proxy[anchor]
                    let height = slot.height * 1.85
                    let split = slot.midX < proxy.size.width * 0.4
                    WelcomeLandscape(center: slot.midX, backdropOnly: showingPrompt)
                        .frame(height: height)
                        .mask {
                            if split {
                                LinearGradient(stops: [.init(color: .white, location: 0.32),
                                                       .init(color: .clear, location: 0.57)],
                                               startPoint: .leading, endPoint: .trailing)
                            } else { Color.white }
                        }
                        .position(x: proxy.size.width / 2, y: slot.maxY - height * 0.24)
                }
            }
            .ignoresSafeArea()
        }
        .background {
            LinearGradient(colors: [Color("WelcomeNight"), Color("WelcomeNight"), Color(bedside: 0x103046)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .helpTools(.welcome, placement: nil)
    }

    private func actions(roomy: Bool) -> some View {
        VStack(spacing: roomy ? 17 : 8) {
            if library.saved && !preview {
                Button("Remove saved report", role: .destructive) { removing = true }
            } else {
                Button { library.support.count(.samplesOpened); library.archive = .example() } label: {
                    Label("Explore sample nights", systemImage: "sparkles")
                        .frame(maxWidth: .infinity, minHeight: roomy ? 36 : nil)
                }.primaryAction()
                    .font(roomy ? .title3.bold() : .headline).controlSize(.large)
                    .frame(maxWidth: 460)
            }
            Menu {
                Button { library.connection = .status } label: { Label("Connection & activity", systemImage: "waveform.path.ecg") }
                Button { library.connection = .alerts } label: { Label("Notifications", systemImage: "bell") }
                Button { library.connection = .home } label: { Label("Smart home", systemImage: "house") }
                HelpActions(context: .init(screen: .welcome))
            } label: {
                Label("Help & feedback", systemImage: "questionmark.circle")
                    .font(.headline).frame(minHeight: 44)
            }.tint(.white)
            Label("Reports stay here unless you sync or share them.", systemImage: "lock")
                .font(roomy ? .subheadline : .footnote).foregroundStyle(.white.opacity(0.80)).padding(.horizontal, 6)
        }
        .frame(maxWidth: .infinity)
        .disabled(preview)
    }
}

private struct WelcomeSources: View {
    let library: Library
    let preview: Bool
    let paired: Bool
    let compact: Bool
    let narrow: Bool
    let rowHeight: CGFloat
    private var roomy: Bool { rowHeight >= 68 && !narrow }
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.openHelp) private var openHelp

    var body: some View {
        let columns = paired ? AnyLayout(HStackLayout(alignment: .top, spacing: narrow ? 14 : 22)) :
                               AnyLayout(VStackLayout(spacing: compact ? 0 : roomy ? 22 : 10))
        columns {
            sources(String(localized: "Supported Machines"), request: .machine) {
                source("AirSense 11", detail: String(localized: "Connect with Bluetooth"), icon: "antenna.radiowaves.left.and.right") {
                    library.connection = .airSense
                }
                divider
                source("AirMini", detail: AirMiniButton.detail, icon: AirMiniButton.icon) {
                    library.connection = .airMini
                }
                divider
                source("DreamStation 2", detail: String(localized: "Experimental Bluetooth"), icon: "antenna.radiowaves.left.and.right") {
                    library.connection = .dreamStation
                }
                divider
                source("Transcend Micro", detail: String(localized: "Connect with Bluetooth"), icon: "dot.radiowaves.left.and.right") {
                    library.connection = .micro
                }
            }
            sources(String(localized: "Supported Software & Files"), request: .software) {
                source(String(localized: "AirSense 11 SD card"), detail: String(localized: "Recorded airflow"), icon: "sdcard") {
                    library.connection = .card
                }
                source(String(localized: "Import from Files"), detail: String(localized: "myAir PDF or ZIP, AirMini, Micro, backup or CSV"), icon: "doc.badge.plus") {
                    library.picking = true
                }
                divider
                source("HMS-CPAP", detail: String(localized: "Connect to CpapDash"), icon: "server.rack") {
                    library.connection = .hms
                }
                divider
                source(String(localized: "Nearby sync"), detail: roomy || paired ? String(localized: "Share reports between nearby devices") : nil,
                       icon: "arrow.triangle.2.circlepath") {
                    library.showingNearby = true
                }
            }
        }
    }

    private var divider: some View {
        Divider().overlay(.white.opacity(0.18)).padding(.leading, roomy ? 58 : 40)
    }

    private func sources(_ title: String, request: SupportRequest, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: compact ? 0 : roomy ? 13 : 6) {
            HStack(spacing: 6) {
                Text(title).font(roomy ? .title3.bold() : .subheadline.bold()).foregroundStyle(Color.seafoam)
                    .fontWidth(compact && narrow ? .condensed : .standard)
                    .accessibilityAddTraits(.isHeader)
                if compact {
                    Spacer(minLength: 0)
                    requestButton(request)
                }
            }.padding(.horizontal, compact ? 6 : 12)
                .padding(.vertical, compact && narrow ? 3 : 0)
            VStack(spacing: 0) {
                rows()
                if !compact {
                    divider
                    requestButton(request)
                }
            }
            .padding(.horizontal, roomy ? 20 : 15)
            .background(Color(bedside: 0x192B46).opacity(0.95), in: .rect(cornerRadius: 22))
            .overlay { RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.17)) }
        }
        .frame(maxWidth: .infinity)
    }

    private func requestButton(_ request: SupportRequest) -> some View {
        let label = request == .machine ? String(localized: "Request a machine") : String(localized: "Request software or a file type")
        return Button {
            openHelp.wrappedValue = .feedback(.idea, .init(screen: .welcome), request: request)
        } label: {
            HStack(spacing: 7) {
                if !compact || !narrow { Image(systemName: "plus.circle") }
                Text(compact ? String(localized: "Request") : label).underline(compact && narrow)
            }
            .font(roomy ? .headline : .subheadline.weight(.semibold))
            .frame(maxWidth: compact ? nil : .infinity, minHeight: roomy ? 54 : 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).foregroundStyle(.white)
        .accessibilityLabel(label)
    }

    private func source(_ title: String, detail: String?, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: roomy ? 14 : 12) {
                if !type.isAccessibilitySize {
                    Image(systemName: icon).font(roomy ? .title2 : .title3).foregroundStyle(Color.seafoam)
                        .frame(width: roomy ? 44 : 28, height: roomy ? 44 : nil)
                        .background(Color.seafoam.opacity(roomy ? 0.10 : 0), in: Circle())
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(roomy ? .title3.weight(.semibold) : .headline)
                    if let detail, !compact {
                        Text(detail).font(roomy ? .subheadline : .footnote).foregroundStyle(.white.opacity(0.80))
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(.white.opacity(0.68))
            }.multilineTextAlignment(.leading).padding(.vertical, roomy ? 9 : 5)
                .frame(minHeight: rowHeight).contentShape(Rectangle())
        }.buttonStyle(.plain)
        // Setup changes the live library. Support requests remain available in the preview.
        .disabled(preview)
        .accessibilityHint(compact ? detail ?? "" : "")
    }
}

extension EnvironmentValues {
    @Entry var strongContrast = false
}

extension View {
    func primaryAction() -> some View {
        buttonStyle(.borderedProminent).tint(.actionFill).foregroundStyle(.white)
    }
}

private struct AppToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Toggle(configuration).toggleStyle(.automatic).tint(.lagoon)
    }
}

private struct ReadingMode: ViewModifier {
    @AppStorage("report.dense") private var dense = false
    @Environment(\.colorSchemeContrast) private var systemContrast
    @AppStorage("highContrast") private var contrast = false
    @AppStorage("comfortable") private var enabled = false
    @Environment(\.defaultMinListRowHeight) private var rowHeight
    func body(content: Content) -> some View {
        let strong = contrast || systemContrast == .increased
        let compact = dense && !enabled && UIDevice.current.hasLargeDisplay
        content.controlSize(compact || (UIDevice.current.userInterfaceIdiom == .mac && !enabled) ? .small : .regular)
            .tint(Color(uiColor: .label))
            .toggleStyle(AppToggleStyle())
            .font(compact ? .subheadline : .body)
            .dynamicTypeSize((enabled ? DynamicTypeSize.xxLarge : .xSmall)...)
            .environment(\.strongContrast, strong)
            .environment(\.defaultMinListRowHeight, enabled ? max(rowHeight, 56) : compact ? 32 : rowHeight)
            .fontWeight(enabled || strong ? .medium : nil)
    }
}

struct SettingsView: View {
    @AppStorage("comfortable") private var comfortable = false
    @Environment(\.openURL) private var openURL
    let library: Library
    let archive: Archive
    @Binding var selection: Int
    @AppStorage("appearance") private var theme = Theme.system
    @Binding var removing: Bool
    @State private var customizing = false
    @State private var editingBedside = false
    @State private var undoing = false
    @AppStorage("highContrast") private var highContrast = false
    @AppStorage("morningGreeting") private var greeting = true
    @AppStorage("celebration.haptics") private var haptics = true
    @AppStorage("celebration.effects") private var effects = true

    var body: some View {
        SettingsColumns {
            Section("My CPAP") {
                NavigationLink { EverydayGuides(library: library, selection: $selection) } label: { row(String(localized: "Guides"), "book.fill", .blue) }
                NavigationLink { Tonight(library: library) } label: { row(String(localized: "Ready for tonight"), "checkmark.circle.fill", .teal) }
                page(String(localized: "Machines"), "facemask.fill", .indigo) {
                    if library.saved { MachineSection(library: library) }
                    Section("Connect or import") { ConnectionButtons(library: library) }
                }
                connection(.status, "waveform.path.ecg", .teal)
                Button { library.showingNearby = true } label: {
                    HStack {
                        row(String(localized: "Nearby sync"), "arrow.triangle.2.circlepath", .indigo)
                        Spacer()
                        if library.nearby.enabled { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.lagoon).accessibilityLabel("Enabled") }
                        Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.detailText)
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain)
                page(String(localized: "Reports & files"), "doc.on.doc.fill", .blue) {
                    Section("Current report") {
                        LabeledContent("Source", value: archive.source.localizedLabel)
                        if archive.source == MyAirAccount.source, let last = archive.nights.last {
                            LabeledContent("Last night", value: last.day.label)
                        } else if let end = archive.periods?.first?.end {
                            LabeledContent("Report through", value: end.label)
                        } else {
                            LabeledContent("Exported", value: archive.created.formatted())
                        }
                        LabeledContent("Time zone", value: archive.zone)
                        LabeledContent("Recorded nights", value: "\(archive.nights.count)")
                        if archive.incomplete { Text("Some records were unavailable in this export.").foregroundStyle(Color.detailText) }
                    }
                    if let undo = library.undoImport {
                        Section {
                            Button("Undo last import", systemImage: "arrow.uturn.backward.circle") { undoing = true }
                                .confirmationDialog("Undo the last import from \(undo.source.localizedLabel)?", isPresented: $undoing, titleVisibility: .visible) {
                                    Button("Undo import", role: .destructive) { library.undoLastImport() }
                                } message: {
                                    Text("Restore the reports on this device to just before this import. This removes equipment entries for newly added machines. Copies already sent or synced can’t be recalled and may sync back.")
                                }
                        } footer: {
                            let dates = String(localized: "\(undo.count) dates")
                            Text("\(undo.source.localizedLabel) · \(dates) in this import. Available until the app closes or your saved reports change.")
                        }
                    }
                    ExportSection(archive: archive)
                    Section {
                        Button { library.connection = .card } label: { Label("AirSense 11 SD card", systemImage: "sdcard") }
                        Button { library.picking = true } label: { Label("Import from Files", systemImage: "doc.badge.plus") }
                        if library.saved {
                            Button("Remove all reports and reminders", role: .destructive) { removing = true }
                        }
                    } footer: {
                        Text("Import a myAir ZIP, report PDF, JSON or CSV.")
                    }
                    Section("About this data") {
                        DisclosureGroup("How are nights grouped?") {
                            Text("Dates follow the source report. Times use your device’s time zone.")
                        }
                        DisclosureGroup("What does a dash mean?") {
                            Text("A dash means missing data. Averages include zeros and skip missing values.")
                        }
                        DisclosureGroup("Where is my data stored?") {
                            Text("This app saves a protected copy on this device, excluded from backups. Optional nearby sync transfers reports directly between your devices. It does not retain account details or the machine serial number. Copies of files you import or share are separate.")
                        }
                        Text("OpenSnooze is an independent community project. Check readings against the source report. It does not control therapy or provide medical alarms. Talk to your doctor before making medical decisions or changing therapy.").font(.footnote).foregroundStyle(Color.detailText)
                    }
                }
            }
        } trailing: {
            Section("Preferences") {
                Button { customizing = true } label: {
                    row(String(localized: "Customize Night"), "rectangle.3.group", .purple)
                }
                Button { editingBedside = true } label: {
                    row(String(localized: "Customize Bedside"), "moon.stars.fill", .indigo)
                }
                page(String(localized: "Appearance & app lock"), "lock.fill", .indigo) {
                    Section {
                        Picker("Appearance", selection: $theme) {
                            ForEach(Theme.allCases, id: \.self) { Text($0.localizedTitle).tag($0) }
                        }.pickerStyle(.inline)
                    }
                    Section {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        } label: {
                            HStack {
                                Label("Language", systemImage: "globe")
                                Spacer()
                                if let code = Bundle.main.preferredLocalizations.first {
                                    Text(Locale(identifier: code).localizedString(forIdentifier: code) ?? code)
                                        .foregroundStyle(.secondary)
                                }
                                Image(systemName: "arrow.up.forward.app").font(.footnote).foregroundStyle(.secondary)
                            }
                        }.tint(.primary)
                    } footer: {
                        Text("Choose Language in the app’s settings. If it’s missing, add a second language in Settings → General → Language & Region.")
                    }
                    Section {
                        Toggle("Comfortable reading", isOn: $comfortable)
                    } footer: {
                        Text("Bolder text, more space and simpler charts.")
                    }
                    Section {
                        Toggle("High contrast", isOn: $highContrast)
                    } footer: {
                        Text("Stronger outlines, darker backgrounds behind text and bolder chart lines. Also follows Increase Contrast in Settings on your device.")
                    }
                    Section("Nightly report") {
                        Toggle("Morning greeting", isOn: $greeting)
                        Toggle("Milestone animations", isOn: $effects)
                        Toggle("Milestone haptics", isOn: $haptics)
                    }
                    if UIDevice.current.hasLargeDisplay { DisplayOptions(); ToolbarOptions() }
                    AppLockSection()
                }
                connection(.alerts, "bell.fill", .red)
                connection(.home, "house.fill", .orange)
                if library.saved && !archive.isSample {
                    page(String(localized: "At a glance"), "applewatch", .blue) { PersonalSection(library: library) }
                }
            }
            Section {
                PrivacyPolicyLink()
                page(String(localized: "Help & feedback"), "questionmark.bubble.fill", .teal) {
                    HelpActions(context: .init(screen: .library))
                }
            }
        }
        .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
        .diagnosticSheet(isPresented: $customizing) { DashboardEditor() }
        .diagnosticCover(isPresented: $editingBedside) { BedsideEditor() }
        .helpTools(.library)
    }

    private func page<Content: View>(_ title: String, _ icon: String, _ color: Color,
                                     @ViewBuilder content: @escaping () -> Content) -> some View {
        NavigationLink {
            List { content() }
                .fitVerticalScroll()
                .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .helpTools(.library)
        } label: { row(title, icon, color) }
    }

    private func connection(_ kind: Connection, _ icon: String, _ color: Color) -> some View {
        Button { library.connection = kind } label: {
            HStack {
                row(kind.localizedTitle, icon, color)
                Spacer()
                if kind == .home {
                    if HomeHub.shared.problem {
                        Image(systemName: "exclamationmark.triangle").accessibilityLabel("Check connection")
                    } else if !HomeHub.shared.destinations.isEmpty {
                        Text(String(HomeHub.shared.destinations.count)).foregroundStyle(Color.detailText)
                    }
                }
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.detailText)
                    .accessibilityHidden(true)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private func row(_ title: String, _ icon: String, _ color: Color) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: icon).font(.body.weight(.medium)).foregroundStyle(color)
                .frame(width: 32, height: 32).background(color.opacity(0.12), in: .rect(cornerRadius: 9))
        }.frame(minHeight: 44)
    }
}

extension View {
    func panel() -> some View {
        modifier(ReportPanel())
    }
}

private struct ReportPanel: ViewModifier {
    @AppStorage("report.dense") private var dense = false
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.strongContrast) private var strong
    func body(content: Content) -> some View {
        let compact = UIDevice.current.hasLargeDisplay && dense && !size.isAccessibilitySize
        content.padding(compact ? 10 : UIDevice.current.userInterfaceIdiom == .mac ? 14 : 18).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: strong ? .systemBackground : .secondarySystemGroupedBackground), in: .rect(cornerRadius: 21))
            .overlay {
                if strong { RoundedRectangle(cornerRadius: 21).strokeBorder(Color.primary.opacity(0.75), lineWidth: 2).allowsHitTesting(false) }
            }
    }
}
