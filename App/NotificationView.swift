import SwiftUI

private extension AlertEvent {
    var symbol: String {
        switch self {
        case .missing: "bell.badge"
        case .summary: "sunrise.fill"
        case .weekly: "calendar"
        case .bedtime: "moon.stars.fill"
        case .care: "drop.fill"
        case .started: "play.fill"
        case .stopped: "stop.fill"
        case .imported: "tray.and.arrow.down.fill"
        }
    }

    var tint: Color {
        switch self {
        case .missing, .summary: .orange
        case .weekly, .started: .lagoon
        case .bedtime, .imported: .indigo
        case .care: .blue
        case .stopped: .purple
        }
    }

    var hint: String {
        switch self {
        case .summary: String(localized: "Choose when to see your numbers and which ones to include.")
        case .missing: String(localized: "Check for yesterday’s report")
        case .weekly: String(localized: "See your nightly averages")
        case .bedtime: String(localized: "Get ready for the night")
        case .care: String(localized: "Remember to check your supplies")
        case .started, .stopped: String(localized: "AirSense 11 or HMS-CPAP")
        case .imported: String(localized: "Confirm a successful import")
        }
    }
}

private extension AlertRule {
    var clockDate: Date {
        // Use a fixed day so even a time inside today's daylight saving gap can be selected.
        let calendar = Calendar.current
        let base = Date(timeIntervalSince1970: 1_704_153_600)
        return calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: base) ?? base
    }

    var dayLabel: String {
        switch weekdays {
        case Set(1...7): return String(localized: "Every day")
        case Set(2...6): return String(localized: "Weekdays")
        case [1, 7]: return String(localized: "Weekends")
        default:
            let names = weekdays.count == 1 ? Calendar.current.weekdaySymbols : Calendar.current.shortWeekdaySymbols
            return orderedDays.filter(weekdays.contains).map { names[$0 - 1] }.joined(separator: ", ")
        }
    }

    var orderedDays: [Int] {
        (0..<7).map { (Calendar.current.firstWeekday - 1 + $0) % 7 + 1 }
    }

    var scheduleLabel: String {
        if usesClock { return dayLabel + " · " + clockDate.formatted(date: .omitted, time: .shortened) }
        guard event == .summary else { return event.hint }
        let description: String
        if delay == 0 {
            description = timing == .saved ? String(localized: "Right after saving") : String(localized: "Right after a session")
        } else {
            let elapsed = Duration.seconds(delay * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
            description = timing == .saved ? String(localized: "\(elapsed) after saving") : String(localized: "\(elapsed) after a session")
        }
        return weekdays.count == 7 ? description : dayLabel + " · " + description
    }
}

private struct NotificationCard<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
    }
}

private struct NotificationHeading: View {
    let title: String
    init(_ title: String) { self.title = title }
    var body: some View {
        Text(title).font(.system(.title3, design: .rounded, weight: .bold))
            .accessibilityAddTraits(.isHeader).padding(.leading, 4)
    }
}

struct AlertOptions: View {
    @Environment(\.walkthrough) private var guide

    let library: Library
    private let settings = NotificationSettings.shared
    @Environment(\.scenePhase) private var phase
    @State private var tested = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if settings.blocked || settings.issue != nil {
                    NotificationCard { NotificationIssue().padding(.vertical, 14) }
                }
                VStack(alignment: .leading, spacing: 10) {
                    NotificationHeading(String(localized: "Your reports"))
                    link(.summary)
                    NotificationCard { link(.weekly) }
                    if library.lunaReminder != nil {
                        NotificationCard { LunaReminderToggle(library: library).padding(.vertical, 14) }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(settings.extra, id: \.key) { item in
                        NavigationLink {
                            NotificationEditor(library: library, rule: item)
                        } label: {
                            Label {
                                VStack(alignment: .leading) {
                                    Text(item.title.isEmpty ? item.event.label : item.title).bold()
                                    Text(item.scheduleLabel).foregroundStyle(Color.detailText).font(.callout)
                                }
                            } icon: { Image(systemName: item.event.symbol) }
                            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        }
                    }
                    if settings.extra.count < 4 {
                        HStack {
                            additional(.summary, String(localized: "Add summary"))
                            additional(.weekly, String(localized: "Add recap"))
                        }.buttonStyle(.bordered)
                    } else {
                        Text("Four additional schedules are in use. Open one to edit or remove it.").font(.footnote).foregroundStyle(Color.detailText)
                    }
                    NotificationHeading(String(localized: "Reminders"))
                    NotificationCard {
                        link(.missing)
                        Divider()
                        link(.bedtime)
                        Divider()
                        link(.care)
                    }
                    if let archive = library.archive, !archive.supplies.isEmpty, !archive.isSample {
                        NavigationLink {
                            ReplacementReminders(archive: archive, scope: library.book.reminderScope)
                        } label: {
                            Label("Replacement dates", systemImage: "calendar.badge.clock")
                                .frame(minHeight: 44).padding(.horizontal, 4)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    NotificationHeading(String(localized: "As it happens"))
                    NotificationCard {
                        link(.started)
                        Divider()
                        link(.stopped)
                        Divider()
                        link(.imported)
                    }
                }
                Button {
                    Task {
                        tested = await settings.test(.init(title: "OpenSnooze", body: String(localized: "Your notifications are working.")), sound: true)
                    }
                } label: {
                    Label(tested ? String(localized: "Test sent") : String(localized: "Send a test notification"), systemImage: tested ? "checkmark" : "bell.badge")
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                }.buttonStyle(.bordered)
            }
            .frame(maxWidth: 570).padding(.horizontal, 16).frame(maxWidth: .infinity)
        }
        .fitVerticalScroll(top: 10)
        .background(Color(uiColor: .systemGroupedBackground))
        .task(id: phase) { if phase == .active { await settings.checkAccess() } }
        .helpTools(.alerts, issue: settings.issue, placement: .topBarLeading)
    }

    private func additional(_ event: AlertEvent, _ title: String) -> some View {
        NavigationLink {
            NotificationEditor(library: library, rule: extraRule(event))
        } label: { Label(title, systemImage: "plus").frame(minHeight: 44) }
    }

    private func extraRule(_ event: AlertEvent) -> AlertRule {
        var rule = AlertRule(event)
        rule.extraID = UUID()
        return rule
    }

    private func link(_ event: AlertEvent) -> some View {
        let on = settings.isOn(event)
        let rule = settings.rule(event)
        return NavigationLink {
            NotificationEditor(library: library, rule: rule)
        } label: {
            if event == .summary {
                SummaryBanner(on: on, detail: on ? rule.scheduleLabel : event.hint)
            } else {
                NotificationRow(event: event, on: on, detail: on ? rule.scheduleLabel : event.hint)
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Choose when to send this notification and what it says.")
        .guideStep(guide?.alert == event, String(localized: "Start here. Tap ") + event.label + ".")
    }
}

private struct SummaryBanner: View {
    let on: Bool
    let detail: String
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "sunrise.fill")
                    .font(.title).foregroundStyle(Color.seafoam, Color(red: 1, green: 0.8, blue: 0.5))
                    .accessibilityHidden(true)
                Spacer()
                Text(on ? String(localized: "On") : String(localized: "Set up"))
                    .font(.subheadline.bold()).padding(.horizontal, 14).padding(.vertical, 6)
                    .foregroundStyle(.white).background(Color.actionFill, in: .capsule)
            }
            Text("Sleep summary").font(.system(.title2, design: .rounded, weight: .bold))
            Text(detail).font(.body).foregroundStyle(.white.opacity(0.9))
        }
        .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
        .foregroundStyle(.white).padding(18)
        .background {
            NightSky()
                .overlay(alignment: .trailing) {
                    if !type.isAccessibilitySize {
                        RadialGradient(colors: [.orange.opacity(0.3), .clear], center: .bottomTrailing,
                                       startRadius: 1, endRadius: 180)
                    }
                }
        }
        .clipShape(.rect(cornerRadius: 24))
        .accessibilityElement(children: .combine)
    }
}

private struct NotificationRow: View {
    let event: AlertEvent
    let on: Bool
    let detail: String
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        HStack(spacing: 12) {
            if !type.isAccessibilitySize {
                Image(systemName: event.symbol).font(.title3).foregroundStyle(event.tint)
                    .frame(width: 42, height: 42).background(event.tint.opacity(0.12), in: .circle)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(event.label).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Color.detailText)
            }
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Text(on ? String(localized: "On") : String(localized: "Off")).font(.subheadline.weight(.medium))
                    .foregroundStyle(on ? Color.lagoon : .detailText)
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.detailText)
            }.fixedSize()
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.leading).padding(.vertical, 14).contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct NotificationIssue: View {
    private let settings = NotificationSettings.shared
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if settings.blocked {
                Label("Notifications are off in Settings.", systemImage: "bell.slash").font(.headline)
                Button("Open notification settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }.frame(minHeight: 44)
            } else if let issue = settings.issue {
                Text("Couldn’t schedule a notification. Please try again.")
                ReportButton(screen: .alerts, issue: issue)
            }
        }
    }
}

private struct NotificationEditor: View {
    @Environment(\.walkthrough) private var guide

    let library: Library
    @State var rule: AlertRule
    private let settings = NotificationSettings.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var type
    @State private var busy = false
    @State private var tested = false
    @State private var failed = false
    private enum Input { case title, message }
    @FocusState private var editing: Input?

    private var on: Bool { settings.active(rule) }
    private var archive: Archive? { library.saved ? library.archive : nil }
    private var example: Bool { rule.event.hasReport && archive?.latestForAlert == nil && !rule.fields.isEmpty }
    private var nextSummary: AlertRule.Delivery? { rule.clockSummaries(archive, now: .now).first }

    private var preview: AlertText {
        if !rule.event.hasReport { return rule.text() }
        if let nextSummary { return nextSummary.text }
        if let archive, let last = archive.latestForAlert {
            let nights = rule.event == .summary ? [last] : archive.period(ending: last.day, days: 7).filter(\.availableForAlert)
            return rule.text(nights: nights)
        }
        let yesterday = Day(local: .now).advanced(-1)
        let nights = (0..<(rule.event == .weekly ? 7 : 1)).reversed().map {
            Night(day: yesterday.advanced(-$0), minutes: 438, score: 91, ahi: 2.3, leak: 8, pairs: 1)
        }
        let morning = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: .now)
        return rule.text(nights: nights, stopped: morning)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if rule.usesClock || rule.event == .summary {
                    NotificationSchedule(rule: $rule)
                    if rule.event == .bedtime {
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle("Skip if therapy has started", isOn: Binding(
                                get: { rule.quietDuringTherapy == true }, set: { rule.quietDuringTherapy = $0 }))
                            Text("If AirSense 11 or HMS-CPAP reports therapy in the six hours before bedtime, we’ll skip that reminder. Keep monitoring on. A disconnected phone may still remind you.")
                                .font(.callout).foregroundStyle(Color.detailText)
                        }.panel()
                    }
                    if rule.usesClock && rule.event.hasReport {
                        if let nextSummary {
                            Label(String(localized: "Next delivery · ") + nextSummary.date.formatted(.dateTime.weekday(.wide).month().day().hour().minute()),
                                  systemImage: "calendar.badge.clock")
                                .font(.subheadline.weight(.medium)).foregroundStyle(Color.lagoon)
                        } else {
                            Label("Waiting for a recent report. Save one before the scheduled time to receive a summary.", systemImage: "tray.and.arrow.down")
                                .font(.subheadline.weight(.medium))
                        }
                    }
                } else if rule.event == .started || rule.event == .stopped {
                    Label("Requires a live connection to AirSense 11 or an open HMS-CPAP session. A first reading or reconnection won’t send an alert.", systemImage: "antenna.radiowaves.left.and.right")
                        .font(.subheadline).foregroundStyle(Color.detailText)
                }
                if rule.event == .stopped || (rule.event == .summary && rule.timing == .ended) {
                    NotificationCard {
                        VStack(alignment: .leading, spacing: 12) { WakeControls(window: $rule.wakeWindow) }.padding(.vertical)
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    NotificationHeading(String(localized: "Your notification"))
                    NotificationPreview(text: preview, sample: example)
                    if rule.event.hasReport {
                        NotificationFields(rule: $rule)
                            .guideStep(guide?.alert == rule.event, String(localized: "Turn on Show my numbers to choose readings for your Lock Screen."))
                    }
                    NotificationCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Title").font(.subheadline.weight(.medium)).foregroundStyle(Color.detailText)
                            TextField(rule.defaultTitle, text: $rule.title, axis: .vertical)
                                .accessibilityLabel("Title").focused($editing, equals: .title)
                                .onChange(of: rule.title) { rule.title = String(rule.title.prefix(60)) }
                        }.padding(.vertical, 12)
                        Divider()
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Message").font(.subheadline.weight(.medium)).foregroundStyle(Color.detailText)
                            TextField(rule.event.hasReport ? String(localized: "Add a personal note") : rule.event.defaultMessage,
                                      text: $rule.message, axis: .vertical)
                                .accessibilityLabel("Message").focused($editing, equals: .message)
                                .onChange(of: rule.message) { rule.message = String(rule.message.prefix(150)) }
                        }.padding(.vertical, 12)
                        Divider()
                        Toggle("Play a sound", isOn: $rule.sound).frame(minHeight: 54)
                        Divider()
                        Button {
                            busy = true
                            Task {
                                tested = await settings.test(preview, sound: rule.sound, example: example)
                                failed = !tested
                                busy = false
                            }
                        } label: {
                            Label(tested ? String(localized: "Test sent") : String(localized: "Send this preview as a test"), systemImage: tested ? "checkmark" : "bell.badge")
                                .frame(minHeight: 52)
                        }.disabled(busy || settings.blocked)
                            .guideStep(guide?.alert == rule.event && !tested, String(localized: "Try one notification now. Then save your schedule."))
                    }
                }
                if type.isAccessibilitySize { actions }
            }
            .frame(maxWidth: 570).padding(.horizontal, 16).frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .fitVerticalScroll(top: 10, bottom: 14)
        .background(Color(uiColor: .systemGroupedBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if editing == nil && !type.isAccessibilitySize {
                actions
            }
        }
        .navigationTitle(rule.event.label)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .keyboard) { Button("Done") { editing = nil } }
        }
        .helpTools(.alerts, issue: failed ? settings.issue : nil)
        .task(id: phase) { if phase == .active { await settings.checkAccess() } }
        .onChange(of: rule) { tested = false }
    }

    private var actions: some View {
        VStack(spacing: 8) {
            if settings.blocked || (failed && settings.issue != nil) {
                NotificationIssue()
            } else {
                let numbers = rule.event.hasReport && !rule.fields.isEmpty
                Label(numbers ? String(localized: "Your numbers may appear on the Lock Screen.") : String(localized: "This message may appear on the Lock Screen."),
                      systemImage: "lock.fill")
                    .font(.footnote).foregroundStyle(Color.detailText).fixedSize(horizontal: false, vertical: true)
            }
            let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 12))
            layout {
                if on {
                    Button(rule.extraID == nil ? String(localized: "Turn off") : String(localized: "Remove"), role: .destructive) { save(false) }
                        .buttonStyle(.bordered).controlSize(.large)
                }
                Button { save(true) } label: {
                    Text(on ? String(localized: "Save changes") : String(localized: "Turn on")).frame(maxWidth: .infinity)
                }.primaryAction().controlSize(.large).disabled(settings.blocked)
                    .guideStep(guide?.alert == rule.event && tested, String(localized: "Finish here"))
            }
            .font(.headline).disabled(busy)
        }
        .frame(maxWidth: 570).padding(.horizontal, 16).padding(.vertical, 10)
        .frame(maxWidth: .infinity).background(.regularMaterial)
    }

    private func save(_ enable: Bool) {
        busy = true
        Task {
            let days = rule.event == .missing ? library.recordedDays : nil
            if await settings.save(rule, on: enable, archive: archive, selectedKey: library.selectedKey, recorded: days) { dismiss() }
            else { failed = true }
            busy = false
        }
    }
}

private struct NotificationPreview: View {
    let text: AlertText
    let sample: Bool
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(sample ? String(localized: "Preview with example numbers") : String(localized: "Lock Screen preview"), systemImage: "lock.fill")
                .font(.subheadline.weight(.medium)).foregroundStyle(.white)
            HStack(alignment: .top, spacing: 12) {
                if !type.isAccessibilitySize {
                    Image(systemName: "moon.stars.fill")
                        .font(.title3).foregroundStyle(.white, Color.seafoam)
                        .frame(width: 40, height: 40)
                        .background(.linearGradient(colors: [.indigo, .dusk], startPoint: .topLeading, endPoint: .bottomTrailing),
                                    in: .rect(cornerRadius: 11))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(text.title).font(.headline)
                    Text(text.body).font(.subheadline).lineSpacing(2)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14).background(.regularMaterial, in: .rect(cornerRadius: 18))
            .accessibilityElement(children: .combine)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(14).background { NightSky() }.clipShape(.rect(cornerRadius: 24))
    }
}

private struct NotificationFields: View {
    @Binding var rule: AlertRule

    var body: some View {
        NotificationCard {
            VStack(alignment: .leading, spacing: 8) {
                Toggle("Show my numbers", isOn: Binding(
                    get: { !rule.fields.isEmpty },
                    set: { rule.fields = $0 ? [.duration, .ahi, .leak] : [] }
                ))
                if rule.fields.isEmpty {
                    Label("Results stay private. Tap the notification to see them in OpenSnooze.", systemImage: "lock.fill")
                        .font(.subheadline).foregroundStyle(Color.detailText)
                } else {
                    Text("These readings can appear on your Lock Screen and Apple Watch.")
                        .font(.subheadline).foregroundStyle(Color.detailText)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], spacing: 8) { choices }
                    Text("Duration is time using your machine. AHI is events per hour. Missing readings are left out.")
                        .font(.footnote).foregroundStyle(Color.detailText)
                }
            }.padding(.vertical, 14)
        }
    }

    @ViewBuilder private var choices: some View {
        ForEach(AlertField.allCases) { field in
            let selected = rule.fields.contains(field)
            Button {
                if selected { rule.fields.remove(field) } else { rule.fields.insert(field) }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    Text(field.localizedTitle)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(selected ? Color.lagoon : .detailText)
                .background(selected ? Color.lagoon.opacity(0.12) : .secondary.opacity(0.08), in: .rect(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }
}

private struct NotificationSchedule: View {
    @Environment(\.walkthrough) private var guide

    @Binding var rule: AlertRule
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            NotificationHeading(String(localized: "When to send"))
            NotificationCard {
                if rule.event == .summary {
                    ForEach(AlertTiming.allCases, id: \.self) { timing in
                        let selected = rule.timing == timing
                        Button {
                            rule.timing = timing
                            enforceWait()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .font(.title3).foregroundStyle(selected ? Color.lagoon : .detailText)
                                Text(timing.localizedTitle).multilineTextAlignment(.leading)
                                    .fontWeight(selected ? .semibold : .regular)
                            }
                            .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .guideStep(!selected && ((guide == .morning && timing == .ended) || (guide == .schedule && timing == .clock)), String(localized: "Choose this timing."))
                    }
                    Divider()
                }
                if rule.usesClock {
                    DatePicker("Time", selection: Binding(get: { rule.clockDate }, set: { date in
                        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                        rule.minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
                    }), displayedComponents: .hourAndMinute)
                    .frame(minHeight: 56)
                    .guideStep(guide == .supplies || guide == .schedule, String(localized: "Pick the time here, then choose your days below."))
                } else {
                    let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                    layout {
                        Text("Wait").frame(maxWidth: .infinity, alignment: .leading)
                        Picker("Hours", selection: Binding(get: { rule.delay / 60 }, set: { rule.delay = $0 * 60 + rule.delay % 60 })) {
                            ForEach(0..<24, id: \.self) { Text("\($0) hours") }
                        }
                        Picker("Minutes", selection: Binding(get: { rule.delay % 60 }, set: { rule.delay = rule.delay / 60 * 60 + $0 })) {
                            ForEach(0..<60, id: \.self) { Text("\($0) min") }
                        }
                    }
                    .pickerStyle(.menu).labelsHidden().frame(minHeight: 56)
                    .onChange(of: rule.delay) { enforceWait() }
                    .guideStep(guide == .morning && rule.timing == .ended, String(localized: "Choose a wait. Ten minutes leaves time for a short break."))
                }
                Divider()
                HStack {
                    Text("Days").font(.headline)
                    Spacer()
                    Menu {
                        Button("Every day") { rule.weekdays = Set(1...7) }
                        Button("Weekdays") { rule.weekdays = Set(2...6) }
                        Button("Weekends") { rule.weekdays = [1, 7] }
                    } label: {
                        HStack(spacing: 5) {
                            Text(rule.weekdays.count > 3 && rule.weekdays.count < 7 && rule.weekdays != Set(2...6) ? String(localized: "Custom") : rule.dayLabel)
                            Image(systemName: "chevron.down").font(.caption.bold())
                        }
                        .frame(minHeight: 44)
                    }
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 3) { dayButtons }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: type.isAccessibilitySize ? 104 : 60), spacing: 6)], spacing: 6) {
                        dayButtons
                    }
                }.padding(.bottom, 14)
            }
            Text(explanation).font(.subheadline).foregroundStyle(Color.detailText).padding(.horizontal, 4)
        }
    }

    @ViewBuilder private var dayButtons: some View {
        ForEach(rule.orderedDays, id: \.self) { day in
            let selected = rule.weekdays.contains(day)
            Button {
                if !selected { rule.weekdays.insert(day) }
                else if rule.weekdays.count > 1 { rule.weekdays.remove(day) }
            } label: {
                Text(Calendar.current.shortWeekdaySymbols[day - 1])
                    .font(.subheadline.weight(.semibold))
                    .fixedSize().frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(selected ? Color(uiColor: .systemBackground) : .primary)
                    .background(selected ? Color.lagoon : .secondary.opacity(0.08), in: .rect(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Calendar.current.weekdaySymbols[day - 1])
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityHint(selected && rule.weekdays.count == 1 ? String(localized: "Choose another day first.") : "")
        }
    }

    private func enforceWait() {
        if rule.timing == .ended && rule.delay == 0 { rule.delay = 1 }
    }

    private var explanation: String {
        if rule.event == .missing {
            return String(localized: "Choose a time after waking up. Tap a reminder to open the last machine you used. You can set a home radius in Machines.")
        }
        if rule.event == .weekly {
            return String(localized: "Averages use the nights you saved in the previous seven days. If there are none, we’ll skip that recap.")
        }
        if rule.event.repeats { return String(localized: "Repeats on the days you choose, even when OpenSnooze is closed.") }
        switch rule.timing {
        case .clock: return String(localized: "We’ll show the latest night saved since the last scheduled day. With no recent night, we’ll skip the summary.")
        case .saved: return String(localized: "The timer starts when you save a report. Saving again restarts it. Choose the days you want to receive it.")
        case .ended:
            if rule.fields.isEmpty {
                return String(localized: "Requires live AirSense 11 or HMS-CPAP monitoring. Starting another session cancels the timer.")
            }
            return String(localized: "With Keep connected on, OpenSnooze checks your AirSense 11 for results even if automatic saving is off. For HMS-CPAP, save your report during the wait. Restarting therapy cancels the message.")
        }
    }
}
