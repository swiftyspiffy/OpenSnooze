import SwiftUI
import Charts

struct Dashboard: View {
    let archive: Archive
    @State var selected: Night
    var remembered: Binding<String>? = nil
    @State private var exploring = false
    @State private var choosing = false
    @AppStorage("night.railWidth") private var railWidth = 0.0
    @AppStorage("night.showCalendar") private var showCalendar = true
    @AppStorage("night.pinCalendar") private var pinCalendar = false
    @Environment(\.hingePartlyOpen) private var hinge
    @State private var comparing = false
    @State private var bedside = false
    @State private var signal = ""
    @State private var cursor: Date?
    @State private var focusedStage: String?
    @State private var showingEvents = false
    @State private var collection: Milestones?
    @State private var celebration: Day?
    @AppStorage("celebration.haptics") private var haptics = true
    @AppStorage("celebration.effects") private var effects = true
    @AppStorage("morningGreeting") private var showGreeting = true
    @AppStorage(DashboardLayout.key) private var stored = Data()
    @Environment(Library.self) private var library
    @Environment(\.reportBook) private var reportBook
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var direction
    @Environment(\.scenePhase) private var phase
    @Environment(\.horizontalSizeClass) private var horizontal

    private var index: Int { archive.nights.firstIndex { $0.day == selected.day } ?? 0 }
    @Environment(\.timeZone) private var localTimeZone
    private var zone: String { localTimeZone.identifier }
    // Keep the original reporting window even when the viewer is traveling.
    private var reportZone: String { selected.originZone ?? archive.zone }
    private var previous: Night? { archive.previousUse(before: selected) }
    private var comparison: Night? {
        previous ?? archive.nights.first { $0.day != selected.day }
    }

    var body: some View {
        let groups = DashboardLayout.load(stored).groups(for: selected, sample: archive.isSample)
            .filter { (archive.lunaModel == nil && archive.source != TravelPAP.source) || $0 != [.timeline] }
            .filter { $0 != [.sleep] || SleepLink.available }
        GeometryReader { proxy in
            let fold = proxy.foldLayout
            let canPin = fold.canPinCalendar && !size.isAccessibilitySize
            let pinned = canPin && pinCalendar
            let rail = UIDevice.current.hasLargeDisplay && fold.second == nil
                ? ReportLayout.calendarWidth(in: proxy.size, largeText: size.isAccessibilitySize) : nil
            let area = pinned ? (fold.second ?? fold.first) : CGRect(origin: .zero, size: proxy.size)
            if pinned {
                CalendarRail(nights: archive.nights, selected: selected.day, choose: select,
                             hide: { pinCalendar = false }) { comparing = true }
                    .inPane(fold.first)
            }
            HStack(alignment: .top, spacing: 0) {
                if let standard = rail, showCalendar {
                    let maximum = min(560, area.width - 676)
                    let width = min(maximum, max(332, railWidth > 0 ? railWidth : standard))
                    CalendarRail(nights: archive.nights, selected: selected.day, choose: select,
                                 hide: { showCalendar = false }) { comparing = true }
                        .frame(width: width)
                    ResizeHandle(value: width, range: 332...maximum, reset: standard) { railWidth = $0 }
                        .frame(maxHeight: .infinity)
                        .background { Rectangle().fill(.separator).frame(width: 1) }
                        .padding(.horizontal, -8).zIndex(1)
                }
                pages(groups, canPin: canPin, hasRail: rail != nil)
            }.inPane(area)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(horizontal == .compact && library.book.machines.count > 1 && reportBook == nil
                         ? Text("Night") : Text("Nightly report"))
        .helpTools(.night)
        .diagnosticCover(isPresented: $exploring) { SignalExplorer(archive: archive, nights: [selected], zone: zone).id(zone) }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if UIDevice.current.hasLargeDisplay && selected.hasGraphs {
                ToolbarItem(placement: optionsPlacement) {
                    Button("Explore graphs", systemImage: "waveform.path.ecg.rectangle") { exploring = true }
                }
            }
            ToolbarItem(placement: optionsPlacement) {
                Menu {
                    Button("Compare nights", systemImage: "rectangle.split.2x1") { comparing = true }
                        .disabled(comparison == nil)
                    if !archive.isSample {
                        Button("Bedside mode", systemImage: "bed.double.fill") { bedside = true }
                    }
                } label: { Label("Night options", systemImage: hinge == nil ? "ellipsis.circle" : "slider.horizontal.3") }
            }
        }
        .navigationDestination(isPresented: $showingEvents) {
            EventList(events: selected.timeline ?? [], zone: zone, micro: selected.scoreSource == .micro)
        }
        .diagnosticSheet(isPresented: $choosing) {
            NightPicker(title: String(localized: "Choose a night"), nights: archive.nights, selected: selected.day, pick: select)
                .presentationSizing(.page)
        }
        .reportSheet(isPresented: $comparing) {
            if let comparison {
                NightComparison(archive: archive, first: selected, second: comparison)
                    .presentationSizing(.page)
            }
        }
        .fullScreenCover(isPresented: $bedside) { BedsideView(reader: library.airSense) }
        .task(id: library.revision) { collection = Milestones(archive: archive, book: reportBook ?? library.book) }
        .onChange(of: selected.day, initial: true) {
            remembered?.wrappedValue = reportBook == nil ? archive.nightSelection(for: selected.day) : selected.day.iso
        }
        .onChange(of: remembered?.wrappedValue) {
            if let remembered, let next = archive.night(forSelection: remembered.wrappedValue) { select(next) }
        }
        .onChange(of: archive) { old, updated in
            if let night = updated.refreshedNight(selected.day, previousLatest: old.latestUsable?.day) {
                if night.day == selected.day { selected = night }
                else { select(night) }
            }
        }
        .task(id: phase == .active && selected.day == collection?.latest && groups.contains([.score])) {
            guard !archive.isSample, phase == .active, groups.contains([.score]),
                  collection?.celebrate(selected, today: Day(local: .now, zone: localTimeZone)) == true
            else { return }
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled, library.celebratedDays.insert(selected.day).inserted else { return }
            let day = selected.day
            celebration = day
            try? await Task.sleep(for: .milliseconds(1400))
            if celebration == day { celebration = nil }
        }
        .sensoryFeedback(.success, trigger: celebration) { _, new in haptics && new != nil }
    }

    private var optionsPlacement: ToolbarItemPlacement {
        if #available(iOS 27.1, *), hinge != nil { return .topBarPinnedTrailing }
        return .topBarTrailing
    }

    private func header(at now: Date, canPin: Bool, hasRail: Bool) -> some View {
        let calendarVisible = hasRail ? showCalendar : canPin && pinCalendar
        let today = Day(local: now, zone: localTimeZone)
        let hour = Calendar.current.component(.hour, from: now)
        return VStack(spacing: 14) {
            HStack(spacing: 4) {
                step(-1)
                Spacer(minLength: 0)
                Button {
                    if hasRail { showCalendar.toggle() }
                    else if canPin { pinCalendar.toggle() }
                    else { choosing = true }
                } label: {
                    VStack(spacing: 1) {
                        if let relative = selected.day.relative(to: today) {
                            Text(relative).font(.subheadline).foregroundStyle(Color.detailText)
                        }
                        Label(selected.day.label, systemImage: calendarVisible ? "calendar.circle.fill" : "calendar").font(.headline)
                    }.multilineTextAlignment(.center).frame(minHeight: 44)
                }
                .accessibilityHint(calendarVisible ? String(localized: "Hide calendar") : String(localized: "Choose a night"))
                Spacer(minLength: 0)
                step(1)
            }.buttonStyle(.borderless).reportAnchor(.date)
            if let latest = archive.latestUsable, latest.day != selected.day {
                Button("Latest", systemImage: "arrow.right.to.line") { select(latest) }
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            if !archive.isSample {
                if reportBook == nil, !library.choosingMachine, archive.latestUsable?.day == selected.day,
                   let reminder = library.lunaReminder {
                    if reminder.due(on: today) {
                        Text("Scan iCode QR+ to update your Luna nights.").font(.subheadline)
                    }
                    Button("Scan iCode QR+", systemImage: "qrcode.viewfinder") {
                        library.connection = reminder.model.connection
                    }.primaryAction()
                } else if reportBook == nil, archive.latestUsable?.day == selected.day, let machine = missingMachine(at: now) {
                    MissingNightCard(library: library, machine: machine)
                } else { machineActions }
            }
            if showGreeting, DashboardLayout.load(stored) != .essentials, (5..<15).contains(hour), selected.day == today || selected.day == today.advanced(-1),
               selected.day == archive.latestForAlert?.day || (archive.isSample && selected.day == archive.nights.last?.day),
               selected.provisional != true, selected.minutes > 0 {
                SunriseGreeting(night: selected, previous: previous, hour: hour)
            }
        }
    }

    private func pages(_ groups: [[NightCard]], canPin: Bool, hasRail: Bool) -> some View {
        let split = DashboardLayout.splitIndex(groups)
        let leading = Array(groups.prefix(split))
        let rest = Array(groups.dropFirst(split))
        let linked = rest.contains([.signals]) ? leading.first { $0.first?.isMetric == true } : nil
        return ReportPages(singlePage: rest.isEmpty, compactColumns: hasRail && showCalendar) { mode in
            VStack(spacing: 14) {
                // Keep the clock on the always-visible header so hidden rows take no stack spacing.
                TimelineView(.everyMinute) { tick in
                    header(at: tick.date, canPin: canPin, hasRail: hasRail)
                }
                let summary = mode == .rows && leading.count <= 2 && !size.isAccessibilitySize
                    ? AnyLayout(HStackLayout(alignment: .top, spacing: 14))
                    : AnyLayout(VStackLayout(spacing: 14))
                summary { cards(leading, mode: mode, secondary: false, linked: mode == .continuous ? nil : linked) }
                if let previous, selected.minutes > 0, groups.joined().contains(where: { $0.isMetric || $0 == .score }) {
                    Text("Changes since your previous use on \(previous.day.short)")
                        .font(.footnote).foregroundStyle(Color.detailText).frame(maxWidth: .infinity, alignment: .leading)
                }
                if groups.joined().contains(.score) {
                    NightReviewView(night: selected, nights: archive.nights).id(selected.day).reportAnchor(.review)
                }
                if archive.source == AirSenseSummary.source, selected.minutes > 0, selected.score == nil, groups.contains([.score]) {
                    Text("Score unavailable. Some readings are missing.")
                        .font(.caption).foregroundStyle(Color.detailText).frame(maxWidth: .infinity, alignment: .leading)
                }
                if let adjustment = selected.noonAdjustment {
                    Text(adjustment.weightedRates
                         ? String(localized: "Therapy continued past noon. Usage and events per hour include both parts. Leak and detailed readings come from the first report.")
                         : String(localized: "We counted the session that crossed noon just once. Events per hour, leak and detailed readings use the machine’s noon-to-noon report."))
                        .font(.footnote).foregroundStyle(Color.detailText).frame(maxWidth: .infinity, alignment: .leading)
                } else if selected.readingScope == .pdfChart {
                    Text("Daily use and events per hour are estimates from the myAir PDF charts. Only the last 30 days of each report show daily events per hour.")
                        .font(.footnote).foregroundStyle(Color.detailText).frame(maxWidth: .infinity, alignment: .leading)
                } else if let scope = selected.importedScope {
                    Text(scope == .weightedNoon
                         ? String(localized: "This report spans noon. Rates combine both parts. Leak comes from the first report.")
                         : String(localized: "The session crossed noon. Rates and leak are for the machine’s reporting day."))
                        .font(.footnote).foregroundStyle(Color.detailText)
                }
                if mode != .continuous { source }
            }
        } detail: { mode in
            cards(rest, mode: mode, secondary: true, linked: mode == .continuous ? nil : linked)
            if selected.minutes == 0 && selected.hasRecordedUsage {
                Text("This report records zero minutes of usage. No session is assumed.").font(.callout).panel()
            }
            if mode == .continuous { source }
        }
    }

    @ViewBuilder private func cards(_ groups: [[NightCard]], mode: ReportLayout.Mode, secondary: Bool, linked: [NightCard]?) -> some View {
        ForEach(groups, id: \.self) { group in
            if let card = group.first {
                cardGroup(group, mode: mode, linked: linked)
                    .reportAnchor(.card(card, secondary: secondary))
            }
        }
    }

    private func cardGroup(_ group: [NightCard], mode: ReportLayout.Mode, linked: [NightCard]?) -> some View {
        VStack(spacing: 14) {
            switch group.first {
            case .score:
                NavigationLink {
                    if selected.score != nil { ScoreDetails(night: selected, archive: archive) }
                    else { MetricDetails(trend: .summary(.usage), night: selected, archive: archive) }
                } label: {
                    ScoreCard(night: selected, sample: archive.isSample, previous: previous, showsDetails: true,
                              recognition: archive.isSample ? nil : collection?.recognition(selected),
                              celebrate: effects && celebration == selected.day && !reduceMotion)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(selected.score == nil ? String(localized: "View therapy time") : String(localized: "View score breakdown"))
                .gesture(NightSwipe(direction: .left) { move(direction == .leftToRight ? 1 : -1) })
                .gesture(NightSwipe(direction: .right) { move(direction == .leftToRight ? -1 : 1) })
            case .signals:
                if let traces = selected.traces, !traces.isEmpty {
                    Signals(traces: traces, zone: zone, signal: $signal, focus: $cursor, short: mode == .rows)
                    if linked == nil, let cursor {
                        AtTime(traces: traces, time: cursor, zone: zone) { self.cursor = nil }
                    }
                }
            case .timeline:
                if let recordings = selected.airflow, !recordings.isEmpty {
                    NavigationLink {
                        BreathReview(night: selected, zone: zone, recordings: recordings, focus: $cursor,
                                     notebook: library.notebook, machine: (reportBook ?? library.book).selected)
                    } label: {
                        Label("Breath by breath", systemImage: "waveform.path").font(.headline)
                    }.buttonStyle(.bordered)
                }
                TimelinePanel(night: selected, zone: zone, stage: focusedStage, showSignals: linked == nil, cursor: $cursor, showingEvents: $showingEvents)
            case .details:
                NightDetailsLink(night: selected, reportZone: reportZone, source: archive.source)
            case .sleep:
                if let window = SleepWindow(day: selected.day, timeZone: reportZone, adjustment: selected.noonAdjustment) {
                    SleepLink(night: selected, zone: zone, window: window, crosshair: $cursor, focusedStage: $focusedStage).id(selected.day)
                }
            case .milestones: MilestoneLink(archive: archive)
            default:
                if group == linked,
                   let cursor, let traces = selected.traces {
                    AtTime(traces: traces, time: cursor, zone: zone) { self.cursor = nil }
                } else {
                    Breakdown(night: selected, archive: archive, previous: previous, cards: group, showPoints: !DashboardLayout.load(stored).hidden.contains(.score))
                }
            }
        }
    }

    private func missingMachine(at now: Date) -> MachineProfile? {
        let settings = NotificationSettings.shared
        let minute = settings.isOn(.missing) ? settings.rule(.missing).minute : 8 * 60
        guard !library.choosingMachine, let machine = library.recoveryMachine,
              library.airSense.state.active != true,
              archive.missingLastNight(now: now, after: minute, recorded: library.recordedDays, localZone: .current)
        else { return nil }
        return machine
    }

    @ViewBuilder private var machineActions: some View {
        let airSense = library.airSense
        if reportBook == nil, !library.choosingMachine, library.recoveryMachine?.archive.source == DreamStationLog.source {
            Button("Find my DreamStation 2", systemImage: "antenna.radiowaves.left.and.right") {
                library.connection = .dreamStation
            }.primaryAction()
        }
        if reportBook == nil, !library.choosingMachine, library.recoveryMachine?.archive.source == Prisma.source {
            Button("Löwenstein prisma", systemImage: "arrow.triangle.2.circlepath") {
                library.connection = .prisma
            }.primaryAction()
        }
        if reportBook == nil, !library.choosingMachine, library.recoveryMachine?.archive.source == TravelPAP.source {
            Button("Find my TravelPAP", systemImage: "antenna.radiowaves.left.and.right") {
                library.connection = .travelPAP
            }.primaryAction()
        }
        if reportBook == nil, let machine = library.nightMicro {
            let reader = library.syncMicro ? library.microMonitor : library.micro
            if reader.busy {
                SyncStatus(title: reader.status, source: .micro, connecting: !reader.readingRecords).panel()
            } else if library.microDevice(for: machine) == nil || reader.issue != nil ||
                        (library.machineArea != nil && !library.reconnectMicro) {
                Button("Find my Micro", systemImage: "dot.radiowaves.left.and.right") {
                    library.findMachine = machine
                    library.connection = .micro
                }.primaryAction()
            }
        }
        if airSense.state.active == true && [.connected, .reading].contains(airSense.phase) {
            Button("Bedside mode", systemImage: "bed.double.fill") { bedside = true }
                .buttonStyle(.bordered).controlSize(.large)
        } else if !library.choosingMachine {
            let airSenseID = library.machineRoute.airSense
            if airSense.readingAutomatically && (library.machineArea == nil || airSenseID != nil) {
                SyncStatus(title: String(localized: "Checking your AirSense for new nights…")).panel()
            } else if reportBook == nil, let airSenseID, airSense.phase == .idle || airSense.phase == .connecting {
                Button("Find my AirSense", systemImage: "antenna.radiowaves.left.and.right") {
                    library.findMachine = airSenseID
                    library.connection = .airSense
                }.primaryAction()
            }
        }
    }

    private var source: some View {
        VStack(spacing: 5) {
            if let profile = (reportBook ?? library.book).profile(for: selected) { MachineBadge(machine: profile).font(.callout) }
            Text((selected.displayOrigin ?? archive.source.localizedLabel) + "  ·  " + archive.created.formatted(date: .abbreviated, time: .omitted))
                .foregroundStyle(Color.detailText).font(.caption).frame(maxWidth: .infinity)
        }
    }

    private func select(_ night: Night) {
        guard night.day != selected.day else { return }
        cursor = nil
        focusedStage = nil
        celebration = nil
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.36)) { selected = night }
    }

    private func move(_ amount: Int) {
        let next = index + amount
        if archive.nights.indices.contains(next) { select(archive.nights[next]) }
    }

    private func step(_ amount: Int) -> some View {
        Button { move(amount) } label: {
            Image(systemName: amount < 0 ? "chevron.backward" : "chevron.forward")
                .font(.headline).frame(width: 44, height: 44)
                .background(Color.lagoon.opacity(0.08), in: .circle)
        }.accessibilityLabel(amount < 0 ? String(localized: "Previous recorded night") : String(localized: "Next recorded night"))
            .disabled(!archive.nights.indices.contains(index + amount))
            .keyboardShortcut(amount < 0 ? .leftArrow : .rightArrow, modifiers: [.command])
    }
}

/// A horizontal recognizer leaves vertical scrolling and taps to the enclosing controls.
private struct NightSwipe: UIGestureRecognizerRepresentable {
    let direction: UISwipeGestureRecognizer.Direction
    let perform: () -> Void

    func makeUIGestureRecognizer(context: Context) -> UISwipeGestureRecognizer {
        let swipe = UISwipeGestureRecognizer()
        swipe.direction = direction
        return swipe
    }

    func handleUIGestureRecognizerAction(_ recognizer: UISwipeGestureRecognizer, context: Context) {
        if recognizer.state == .ended { perform() }
    }
}

struct AtTime: View {
    let traces: [Trace]
    let time: Date
    let zone: String
    let clear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(clock(time, zone, seconds: true), systemImage: "scope").font(.headline.monospacedDigit())
                Spacer()
                Button("Clear", action: clear).font(.subheadline).frame(minHeight: 40)
            }
            ForEach(traces) { channel in
                let value = channel.sample(at: time)?.value.formatted(.number.precision(.fractionLength(0...2)))
                LabeledContent(channel.name.localizedLabel, value: value.map { $0 + " " + channel.unit.localizedLabel } ?? "—")
                    .monospacedDigit()
            }
        }.font(.subheadline).panel()
    }
}

struct ScoreCard: View {
    let night: Night
    let sample: Bool
    var previous: Night? = nil
    var showsDetails = false
    var recognition: String? = nil
    var celebrate = false
    @Environment(\.timeZone) private var localTimeZone
    @Environment(\.strongContrast) private var strong
    @Environment(\.dynamicTypeSize) private var size
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    information.frame(minWidth: 128)
                    if !size.isAccessibilitySize { moon(diameter: 98) }
                }
                VStack(alignment: .leading, spacing: 14) {
                    if !size.isAccessibilitySize { moon(diameter: 76) }
                    information
                }
            }
            if let recognition {
                Label(recognition, systemImage: "sparkles").font(.headline).foregroundStyle(Color.seafoam)
            } else if let message = night.scoreMessage {
                Text(message)
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if showsDetails, night.score != nil {
                HStack {
                    Text("How your score adds up")
                    Image(systemName: "chevron.right")
                }.font(.subheadline.weight(.semibold)).foregroundStyle(.white)
            }
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(.white).padding(.horizontal, 20).padding(.vertical, 15)
        .frame(maxWidth: .infinity, minHeight: 185)
        .background {
            ScoreSky().overlay { Color.dusk.opacity(strong ? 0.84 : 0.25) }.overlay {
                LinearGradient(colors: [.clear, Color.dusk.opacity(0.42)], startPoint: .center, endPoint: .bottom)
            }
        }
        .overlay { if celebrate { MilestoneSky() } }
        .clipShape(.rect(cornerRadius: 26))
    }

    private var information: some View {
        VStack(alignment:.leading,spacing:10) {
            Label(night.score == nil ? (night.readingScope == .pdfChart ? String(localized: "Estimated therapy time") : String(localized: "Therapy time")) : (sample ? (StoreCapture.enabled ? String(localized: "Nightly score") : String(localized: "Sample score")) : night.scoreSource.label),
                  systemImage:"moon.stars.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.seafoam)
            if let score = night.score {
                HStack(alignment:.firstTextBaseline,spacing:5) {
                    Text(String(score)).font(.system(size:58,weight:.bold,design:.rounded)).contentTransition(.numericText())
                    Text("/ 100").foregroundStyle(.white.opacity(0.92)).font(.headline)
                }.lineLimit(1).minimumScaleFactor(0.6)
                ChangeLabel(trend: .summary(.score), night: night, previous: previous).foregroundStyle(Color.seafoam)
                Text("\(Measure.usage.format(Double(night.minutes))) used").font(.subheadline.weight(.medium))
            } else {
                Text(night.hasRecordedUsage ? Measure.usage.format(Double(night.minutes)) : "—").font(.system(.largeTitle,design:.rounded,weight:.bold))
                    .lineLimit(1).minimumScaleFactor(0.65)
                if let ahi = night.ahi {
                    Text(String(localized: "AHI  ") + Measure.events.format(ahi,showUnit:false)).font(.headline)
                }
            }
            if let end = night.noonAdjustment?.end {
                let date = Day(local: end, zone: localTimeZone)
                Label("Ended \(date.short) at \(clock(end, localTimeZone.identifier))", systemImage: "clock").font(.caption.bold())
            } else if night.provisional == true {
                Label("Partial report", systemImage: "clock").font(.caption.bold())
            }
        }.frame(maxWidth:.infinity,alignment:.leading)
    }

    private func moon(diameter: CGFloat) -> some View {
        ScoreMoon(score: night.score, diameter: diameter).padding(8)
    }
}

private struct Breakdown: View {
    @Environment(\.strongContrast) private var strong
    let night: Night
    let archive: Archive
    let previous: Night?
    let cards: [NightCard]
    let showPoints: Bool
    @AppStorage("comfortable") private var comfortable = false
    @Environment(\.dynamicTypeSize) private var size

    @Environment(\.horizontalSizeClass) private var width
    private var columns: Int {
        if comfortable || size.isAccessibilitySize || cards.count == 1 { return 1 }
        if cards.count == 3 { return width == .regular ? 3 : 1 }
        return 2
    }

    var body: some View {
        let lightTrip = night.travelPAP?.points(minutes: night.minutes)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: columns), spacing: 12) {
            ForEach(cards) { card in
                switch card {
                case .usage: tile(.summary(.usage), String(localized: "Usage"), "clock.fill", .lagoon, lightTrip?.usage ?? night.usagePoints, lightTrip == nil ? 70 : 60)
                case .seal:
                    if night.prisma != nil {
                        let field = Trend.reading("High leak percentage", "%")
                        tile(field, field.title, "wind", .chartIndigo, nil, 20)
                    } else if night.leak == nil, let measure = night.lunaLeak {
                        tile(measure, measure.title, "wind", .chartIndigo, lightTrip?.leak, 20)
                    } else {
                        tile(night.totalLeak == true ? .totalLeak : .summary(.leak),
                             showPoints && night.sealPoints != nil ? String(localized: "Mask seal") : night.leakLabel, "wind", .chartIndigo, night.sealPoints, 20)
                    }
                case .events where night.prisma != nil:
                    let field = Trend.reading("Obstructive AHI", "/h")
                    tile(field, field.title, "lungs.fill", .chartRose, nil, 5)
                case .events: tile(.summary(.events), String(localized: "Events / hour"), "waveform.path.ecg", .chartRose, lightTrip?.events ?? night.eventPoints, lightTrip == nil ? 5 : 20)
                case .mask:
                    if night.prisma != nil {
                        let field = Trend.reading("Pressure P90", "hPa")
                        tile(field, field.title, "gauge.with.dots.needle.50percent", .chartAmber, nil, 5)
                    } else if night.pairs == nil, Trend.lunaPressure.value(night) != nil {
                        tile(.lunaPressure, Trend.lunaPressure.title, "gauge.with.dots.needle.50percent", .chartAmber, nil, 5)
                    } else if night.pairs == nil, Trend.lunaRespiratoryRate.value(night) != nil {
                        tile(.lunaRespiratoryRate, String(localized: "Breathing rate"), "lungs.fill", .chartAmber, nil, 5)
                    } else if night.pairs == nil, Trend.sessions.value(night) != nil {
                        let points = night.scoreSource == .micro ? TranscendLog.Score(night)?.sessions : nil
                        tile(.sessions, String(localized: "Sessions"), "moon.zzz.fill", .chartAmber, points, 5)
                    } else {
                        tile(.summary(.mask), String(localized: "Mask on/off"), "facemask.fill", .chartAmber, night.maskPoints, 5)
                    }
                default: EmptyView()
                }
            }
        }
    }

    private func tile(_ trend: Trend, _ title: String, _ icon: String, _ tint: Color, _ points: Int?, _ maximum: Int) -> some View {
        NavigationLink {
            MetricDetails(trend: trend, night: night, archive: archive)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: icon).foregroundStyle(tint)
                    Text(title).foregroundStyle(strong ? Color.primary : Color.detailText)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.caption2.bold()).foregroundStyle(Color.detailText).accessibilityHidden(true)
                }.font(.subheadline.weight(.medium))
                let value = trend.value(night)
                let estimate = night.readingScope == .pdfChart && value != nil
                let reading = Text((estimate ? String(localized: "Est. ") : "") + (trend == .summary(.events) ? Measure.events.format(value, showUnit: false) : trend.format(value)))
                    .font(.system(comfortable ? .title : .title3, design: .rounded, weight: .bold)).monospacedDigit().contentTransition(.numericText())
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 5) {
                        reading.fixedSize()
                        Spacer(minLength: 0)
                        MiniTrend(archive: archive, day: night.day, trend: trend, tint: tint)
                    }
                    reading
                }
                ChangeLabel(trend: trend, night: night, previous: previous).foregroundStyle(strong ? Color.primary : Color.detailText)
                if showPoints, let points {
                    HStack(spacing: 9) {
                        ProgressView(value: Double(points), total: Double(maximum)).tint(tint).accessibilityHidden(true)
                        Text("\(points)/\(maximum)").font(.caption.monospacedDigit()).foregroundStyle(strong ? Color.primary : Color.detailText)
                    }
                }
            }.multilineTextAlignment(.leading).panel().contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

private struct TimelinePanel: View {
    let night: Night
    let zone: String
    let stage: String?
    let showSignals: Bool
    @Binding var cursor: Date?
    @Environment(\.strongContrast) private var strong
    @Binding var showingEvents: Bool

    @ViewBuilder private var legend: some View {
        Label("Therapy", systemImage: "minus").foregroundStyle(Color.lagoon)
        Label("Breathing event", systemImage: "circle.fill").foregroundStyle(Color.chartIndigo)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("Nightly timeline").font(.headline)
                Spacer()
                Image(systemName: "timeline.selection").foregroundStyle(Color.lagoon).accessibilityHidden(true)
            }
            if let events = night.timeline, !events.isEmpty {
                let spans = night.recordedIntervals
                let breathing = events.filter { $0.kind.breathing }
                Chart {
                    ForEach(spans.indices, id: \.self) { i in
                        RectangleMark(xStart: .value("Start", spans[i].start), xEnd: .value("End", spans[i].end),
                                      yStart: .value("Bottom", 0.15), yEnd: .value("Top", 0.42))
                        .foregroundStyle(Color.lagoon.opacity(strong ? 1 : 0.84)).cornerRadius(4)
                    }
                    ForEach(breathing.indices, id: \.self) { i in
                        PointMark(x: .value("Event time", breathing[i].time), y: .value("Event", 0.76))
                            .foregroundStyle(Color.chartIndigo).symbolSize(strong ? 54 : 28)
                    }
                    if let cursor, cursor >= events[0].time && cursor <= events[events.count - 1].time {
                        RuleMark(x: .value("Selected", cursor))
                            .foregroundStyle(Color.chartRose).lineStyle(StrokeStyle(lineWidth: strong ? 3.5 : 2, dash: [4, 3]))
                    }
                }
                .chartXSelection(value: Binding(get: { cursor }, set: { if let value = $0 { cursor = value } }))
                .inspectChart(tooltip: { clock($0, zone, seconds: true) }) { cursor = $0 }
                .chartYAxis(.hidden).chartYScale(domain: 0.0...1.0)
                .chartXScale(domain: events[0].time...max(events[0].time.addingTimeInterval(60),events[events.count-1].time))
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.hour().minute()).foregroundStyle(Color.detailText)
                }}
                .environment(\.timeZone, TimeZone(identifier: zone) ?? .gmt)
                .frame(height: 99)
                .accessibilityLabel("Recorded intervals and breathing events")
                if let cursor {
                    HStack {
                        Text(clock(cursor, zone, seconds: true)).monospacedDigit()
                        Spacer()
                        Button("Clear") { self.cursor = nil }.frame(minHeight: 44)
                    }.font(.subheadline)
                    MomentReadout(night: night, time: cursor, zone: zone, stage: stage, showSignals: showSignals)
                } else {
                    Text("Slide across the timeline or step through events.").font(.callout).foregroundStyle(Color.detailText)
                }
                HStack {
                    Button("Previous", systemImage: "chevron.left") {
                        cursor = events.last(where: { $0.time < (cursor ?? .distantFuture) })?.time
                    }.disabled(cursor == events.first?.time)
                    Spacer()
                    Button("Next event", systemImage: "chevron.right") {
                        cursor = events.first(where: { $0.time > (cursor ?? .distantPast) })?.time
                    }.disabled(cursor == events.last?.time)
                }.buttonStyle(.bordered).controlSize(.regular)
                ViewThatFits(in: .horizontal) {
                    HStack { legend }
                    VStack(alignment: .leading) { legend }
                }.font(.caption)
                if !breathing.isEmpty {
                    let counts = Dictionary(grouping:breathing,by:\.kind).mapValues(\.count)
                    ForEach(Moment.Kind.allCases,id:\.self) { kind in
                        if let count = counts[kind] {
                            VStack(spacing: 5) {
                                LabeledContent(kind.title, value: String(count)).font(.subheadline.monospacedDigit())
                                ProgressView(value: Double(count), total: Double(breathing.count))
                                    .tint(.chartIndigo).accessibilityHidden(true)
                            }
                        }
                    }
                }
                if !spans.isEmpty {
                    Divider()
                    let sessions = night.intervals
                    ForEach(sessions.indices, id: \.self) { i in
                        let seconds = night.recordedParts(of: sessions[i]).reduce(0) { $0 + $1.duration }
                        LabeledContent(clock(sessions[i].start, zone) + " – " + clock(sessions[i].end, zone),
                                       value: Measure.usage.format(seconds / 60))
                    }.font(.subheadline.monospacedDigit())
                }
                if night.noonAdjustment?.gap != nil {
                    Text("Your machine split this session at noon. Only the minutes it recorded count toward usage.")
                        .font(.caption).foregroundStyle(Color.detailText)
                }
                Button { showingEvents = true } label: {
                    HStack { Text("Review all \(events.count) events"); Spacer(); Image(systemName: "chevron.right") }
                        .font(.subheadline.bold()).frame(minHeight: 36)
                }
            } else {
                EmptyHint(title: String(localized: "No times recorded"), detail: String(localized: "This report has no event times. Pick a different night to see a timeline."), icon: "clock.badge.questionmark")
            }
        }.panel()
    }
}

func clock(_ date: Date, _ zone: String, seconds: Bool = false) -> String {
    var format = Date.FormatStyle().hour().minute()
    if seconds { format = format.second() }
    format.timeZone = TimeZone(identifier: zone) ?? .gmt
    return date.formatted(format)
}

private struct EventList: View {
    let events: [Moment]
    let zone: String
    let micro: Bool
    @State private var filter = 0
    var body: some View {
        let filtered = Moment.rows(events.filter { filter == 0 || ($0.kind.breathing == (filter == 2)) })
        List {
            Picker("Show", selection: $filter) {
                Text("All").tag(0)
                Text("Therapy").tag(1)
                Text("Breathing").tag(2)
            }.pickerStyle(.segmented).listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            Section {
                if filtered.isEmpty { EmptyHint(title: String(localized: "No matches"), detail: String(localized: "Change the event filter to show more of the night."), icon: "magnifyingglass") }
                ForEach(filtered.indices, id: \.self) { i in
                    let event = filtered[i].event
                    LabeledContent {
                        Text(clock(event.time, zone, seconds: !micro)).monospacedDigit()
                    } label: {
                        Text(filtered[i].title)
                        if event.endOnly { Text("End time") }
                        if let seconds = event.seconds { Text("\(seconds) seconds") }
                    }
                }
            }
        }
        .fitVerticalScroll()
        .navigationTitle("Events").navigationBarTitleDisplayMode(.inline)
        .helpTools(.events)
    }
}

private struct MissingNightCard: View {
    let library: Library
    let machine: MachineProfile

    var body: some View {
        let air = library.airSense
        let paired = machine.pairing != nil && machine.pairing == air.historyID
        let micro = library.syncMicro ? library.microMonitor : library.micro
        let watching = machine.id == library.nightMicro &&
            (library.syncMicro ? micro.monitored?.machine == machine.id : library.reconnectMicro && library.microDevice(for: machine.id) != nil)
        let busy = (paired && air.phase == .reading) || (watching && micro.busy)
        let check = library.microCheck.flatMap { $0.machine == machine.id ? $0 : nil }
        VStack(alignment: .leading, spacing: 9) {
            Label(machine.name, systemImage: "calendar.badge.exclamationmark").font(.headline)
            if busy {
                ProgressView("Reading nights")
            } else if paired {
                if air.waitingForBluetooth { Text("Bluetooth is off") }
                else if air.waitingForNight { Text("Waiting for the completed report") }
                else if air.phase == .connected && air.lastCheck == nil { Text("Connected") }
                else if air.phase == .connected { Text("Connected · No new report") }
                else if air.phase == .connecting { Text("Reconnecting") }
                else { Text("Missing report") }
            } else if watching, micro.issue != nil {
                Text(micro.status)
            } else if check?.result == .failed {
                Text("Couldn’t save your changes. Unlock this device and try again.")
            } else if check?.result == .staged {
                Text("Waiting to save")
            } else if watching && micro.waiting {
                Text("Reconnecting")
            } else if watching && micro.connected && check == nil {
                Text("Connected")
            } else if watching && micro.connected {
                Text("Connected · No new report")
            } else if check?.result == .unchanged {
                Text("No new report")
            } else { Text("Missing report") }
            if let date = paired ? air.lastCheck : check?.date {
                LabeledContent("Last checked", value: date.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline)
            }
            if let last = AirSenseSummary.nightly(machine.archive).nights.last(where: { $0.hasRecordedUsage && $0.provisional != true }) {
                LabeledContent("Last saved night", value: last.day.label).font(.subheadline)
            }
            if !busy {
                Button("Check again", systemImage: "arrow.triangle.2.circlepath") {
                    library.retryNight(from: machine)
                }.primaryAction()
                if library.book.machines.count > 1 {
                    Menu("Using another machine?") {
                        ForEach(library.book.machines) { other in
                            Button { library.retryNight(from: other) } label: { MachineBadge(machine: other) }
                        }
                    }
                }
            }
        }.panel()
    }
}
