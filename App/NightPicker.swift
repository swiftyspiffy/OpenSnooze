import SwiftUI

struct NightPicker: View {
    let title: String
    let nights: [Night]
    let selected: Day
    let pick: (Night) -> Void
    @State private var month: Day
    @State private var query = ""
    @State private var asList = false
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.dismiss) private var dismiss
    private let index: CalendarIndex

    init(title: String, nights: [Night], selected: Day, pick: @escaping (Night) -> Void) {
        index = CalendarIndex(nights)
        self.title = title
        self.nights = nights
        self.selected = selected
        self.pick = pick
        _month = State(initialValue: ReportMonth(containing: selected, firstWeekday: 1).first)
    }

    var body: some View {
        NavigationStack {
            Group {
                if asList || size.isAccessibilitySize || !query.isEmpty {
                    List(nights.reversed().filter { night in
                        query.isEmpty || (night.day.label + " " + night.day.iso + " " + (night.displayOrigin ?? "")).localizedCaseInsensitiveContains(query)
                    }) { night in
                        Button { choose(night) } label: {
                            HStack {
                                Text(night.day.label)
                                Spacer()
                                Text(night.usageLabel).foregroundStyle(Color.detailText)
                                if selected == night.day { Image(systemName: "checkmark") }
                            }
                        }
                    }
                    .fitVerticalScroll()
                } else {
                    ReportPages { _ in
                        NightCalendar(month: $month, index: index, selected: selected, choose: choose)
                            .frame(maxWidth: 550).frame(maxWidth: .infinity)
                    } detail: { mode in
                        if mode != .continuous {
                            let end = month.advanced(ReportMonth(containing: month, firstWeekday: 1).count)
                            let entries = nights.filter { $0.day >= month && $0.day < end }
                            VStack(alignment: .leading, spacing: 12) {
                                Text(ReportMonth.title(month)).font(.headline)
                                LabeledContent("Average usage", value: Measure.usage.format(Measure.usage.average(entries)))
                                    .font(.subheadline).foregroundStyle(Color.detailText)
                                ForEach(entries.reversed()) { night in
                                    Button { choose(night) } label: {
                                        HStack {
                                            Text(night.day.short).fontWeight(.medium)
                                            Spacer()
                                            Text(night.usageLabel).monospacedDigit()
                                            if selected == night.day { Image(systemName: "checkmark.circle.fill") }
                                        }
                                        .frame(minHeight: 44).padding(.horizontal, 12)
                                        .background(Color.lagoon.opacity(night.day == selected ? 0.13 : 0.05),
                                                    in: .rect(cornerRadius: 12))
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .modifier(NightSearch(query: $query))
            .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .helpTools(.calendar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                if !size.isAccessibilitySize {
                    ToolbarItem(placement: .primaryAction) {
                        Button { asList.toggle() } label: {
                            Label(asList ? String(localized: "Calendar") : String(localized: "List"), systemImage: asList ? "calendar" : "list.bullet")
                        }
                    }
                }
            }
        }
    }

    private func choose(_ night: Night) {
        pick(night)
        dismiss()
    }
}

private struct NightSearch: ViewModifier {
    @Binding var query: String
    func body(content: Content) -> some View {
        if UIDevice.current.hasLargeDisplay { content.searchable(text: $query) }
        else { content }
    }
}

struct CalendarIndex {
    let months: [Day]
    let usesScores: Bool
    let records: [Day: Night]

    init(_ nights: [Night]) {
        months = ReportMonth.recordedMonths(in: nights)
        usesScores = nights.contains { $0.score != nil }
        records = Dictionary(nights.map { ($0.day, $0) }, uniquingKeysWith: { _, later in later })
    }
}

struct NightCalendar: View {
    @Binding var month: Day
    let index: CalendarIndex
    @Environment(Library.self) private var library
    @Environment(\.reportBook) private var reportBook
    @State private var travel = Set<Day>()
    @AppStorage("calendar.hours") private var showHours = false
    @AppStorage("calendar.metric") private var map = ReportColumn.score
    private var metric: ReportColumn {
        if !UIDevice.current.hasLargeDisplay { return index.usesScores && !showHours ? .score : .usage }
        return map == .score && !index.usesScores ? .usage : map
    }
    private var scores: Bool { metric == .score }
    private var book: MachineLibrary { reportBook ?? library.book }
    let selected: Day
    let choose: (Night) -> Void
    @Environment(\.calendar) private var localeCalendar

    var body: some View {
        VStack(spacing: 12) {
            monthBar
            if UIDevice.current.hasLargeDisplay {
                Picker("Measure", selection: Binding(get: { metric }, set: { map = $0 })) {
                    ForEach(ReportColumn.allCases.filter { $0 != .date && $0 != .mask && ($0 != .score || index.usesScores) }) { key in
                        Text(key.localizedTitle).tag(key)
                    }
                }.pickerStyle(.menu)
            } else if index.usesScores {
                Picker("Measure", selection: $showHours) {
                    Text("Score").tag(false)
                    Text("Hours").tag(true)
                }.pickerStyle(.segmented)
            }
            monthGrid
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), alignment: .leading)], alignment: .leading, spacing: 6) {
                Label("Complete", systemImage: "square.fill")
                Label("Partial", systemImage: "square.dashed")
                Label("Missing", systemImage: "square").foregroundStyle(Color.detailText)
                if !travel.isEmpty { Label("Travel", systemImage: "airplane") }
            }.font(.footnote).foregroundStyle(Color.lagoon)
            .task(id: library.revision) {
                guard library.archive?.isSample == false else { travel = []; return }
                let book = reportBook ?? library.book
                travel = Set(book.machines.filter {
                    (book.selected == nil || book.selected == $0.id) &&
                    ($0.archive.device == "Transcend Micro" || $0.archive.device == AirMiniDashboard.device)
                }.flatMap { $0.archive.nights.filter { $0.minutes > 0 }.map(\.day) })
            }
            if metric == .machine {
                ForEach(book.machines) { MachineBadge(machine: $0).font(.caption) }
            } else if metric == .pressure {
                Text(String(localized: "Sample mean") + " · cmH₂O").font(.caption)
            } else if metric == .leak || metric == .totalLeak || metric == .ahi {
                Text(metric == .ahi ? Measure.events.unit : Measure.leak.unit).font(.caption)
            } else {
                Text(scores
                 ? String(localized: "Rings show scores out of 100. A dash means no score. Dimmed dates have no report.")
                 : String(localized: "Each date shows hours and minutes of use. Deeper colors mean more time."))
                .font(.footnote).foregroundStyle(Color.detailText)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func tone(_ score: Int) -> Color {
        switch ScoreBand(score) {
        case .encouragement: .purple
        case .good: .blue
        case .great: .lagoon
        case .excellent: .green
        case .perfect: .chartAmber
        }
    }

    private func cell(_ night: Night, number: Int) -> some View {
        let profile = metric == .machine ? book.profile(for: night) : nil
        let tint = scores ? night.score.map(tone) ?? Color.lagoon : profile?.tint ?? Color.lagoon
        let span: Double = switch metric {
        case .score: 100
        case .ahi: 15
        case .pressure: 20
        case .leak, .totalLeak: 60
        default: 480
        }
        let strength = min(1, (metric == .machine ? Double(night.minutes) : metric.value(night) ?? 0) / span)
        return VStack(spacing: 3) {
            ZStack {
                if scores, let score = night.score {
                    Circle().stroke(tint.opacity(0.15), lineWidth: 2.5)
                    Circle().trim(from: 0, to: CGFloat(score) / 100)
                        .stroke(tint, lineWidth: 2.5).rotationEffect(.degrees(-90))
                }
                Text("\(number)").font(.subheadline.weight(.semibold))
            }.frame(width: 29, height: 29)
            Text(valueLabel(night))
                .font(.caption2.monospacedDigit().bold())
        }
        .lineLimit(1).minimumScaleFactor(0.65)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(tint.opacity(0.055 + 0.17 * strength), in: .rect(cornerRadius: 10))
        .overlay(alignment: .topTrailing) {
            if travel.contains(night.day) {
                Image(systemName: "airplane").font(.system(size: 10, weight: .bold))
                    .padding(2).background(.regularMaterial, in: .circle)
            }
        }
        .overlay {
            if night.provisional == true {
                RoundedRectangle(cornerRadius: 8).inset(by: 3).stroke(tint, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
            }
            if selected == night.day {
                RoundedRectangle(cornerRadius: 10).strokeBorder(.primary, lineWidth: 2)
            }
        }
        .contentShape(Rectangle())
    }

    private func valueLabel(_ night: Night) -> String {
        if metric == .machine { return book.profile(for: night)?.name ?? night.displayOrigin ?? library.archive?.device ?? "—" }
        if metric != .usage { return metric.label(night, machine: "") }
        guard night.hasRecordedUsage else { return "—" }
        return String(format: night.readingScope == .pdfChart ? "≈%d:%02d" : "%d:%02d", night.minutes/60, night.minutes%60)
    }

    private func spoken(_ night: Night) -> String {
        let score = night.score.map { "\(night.scoreName == nil ? String(localized: "Score") : night.scoreSource.label) \($0)" } ?? String(localized: "No score")
        let state = night.provisional == true ? String(localized: "partial") : "complete"
        let origin = travel.contains(night.day) ? String(localized: ", travel") : ""
        return "\(score), \(night.usageLabel), \(state)\(origin), \(metric.localizedTitle) \(valueLabel(night))"
    }

    private var monthBar: some View {
        HStack {
            step(-1)
            Spacer()
            Menu {
                Picker("Month", selection: $month) {
                    ForEach(index.months.reversed()) { item in Text(ReportMonth.title(item)).tag(item) }
                }
            } label: {
                HStack { Text(ReportMonth.title(month)); Image(systemName: "chevron.down").font(.caption) }
                    .font(.headline)
            }
            Spacer()
            step(1)
        }
    }

    private func step(_ direction: Int) -> some View {
        let i = (index.months.firstIndex(of: month) ?? 0) + direction
        return Button {
            if index.months.indices.contains(i) { month = index.months[i] }
        } label: {
            Image(systemName: direction < 0 ? "chevron.backward" : "chevron.forward")
                .frame(width: 44, height: 44)
        }.disabled(!index.months.indices.contains(i))
            .accessibilityLabel(direction < 0 ? String(localized: "Previous recorded month") : String(localized: "Next recorded month"))
    }

    private var monthGrid: some View {
        let weekStart = localeCalendar.firstWeekday
        let page = ReportMonth(containing: month, firstWeekday: weekStart)
        let archive = reportBook?.current ?? library.archive
        let symbols = localeCalendar.veryShortStandaloneWeekdaySymbols
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 6) {
            ForEach(0..<7, id: \.self) { index in
                Text(symbols[(weekStart - 1 + index) % 7]).font(.caption.bold())
                    .foregroundStyle(Color.detailText).accessibilityHidden(true)
            }
            ForEach(0..<page.cells, id: \.self) { i in
                if let day = page.day(at: i) {
                    let number = i - page.leading + 1
                    if let night = index.records[day] {
                        Button { choose(night) } label: {
                            cell(night, number: number)
                        }
                        .buttonStyle(.plain).accessibilityLabel(day.label)
                        .accessibilityValue(spoken(night))
                        .accessibilityAddTraits(selected == day ? .isSelected : [])
                        .modifier(CalendarMenu(night: night, archive: archive, book: book))
                    } else {
                        Text("\(number)").font(.subheadline).foregroundStyle(Color.detailText)
                            .frame(maxWidth: .infinity, minHeight: 56).accessibilityLabel("\(day.label), no record")
                    }
                } else { Color.clear.frame(height: 56).accessibilityHidden(true) }
            }
        }
    }
}

private struct CalendarMenu: ViewModifier {
    let night: Night
    let archive: Archive?
    let book: MachineLibrary
    func body(content: Content) -> some View {
        if UIDevice.current.hasLargeDisplay, let archive {
            content.modifier(NightMenu(night: night, archive: archive, book: book))
        } else { content }
    }
}

struct CalendarRail: View {
    let nights: [Night]
    let selected: Day
    let choose: (Night) -> Void
    let compare: () -> Void
    let hide: (() -> Void)?
    @State private var index: CalendarIndex?
    @State private var month: Day

    init(nights: [Night], selected: Day, choose: @escaping (Night) -> Void, hide: (() -> Void)? = nil, compare: @escaping () -> Void) {
        self.nights = nights
        self.selected = selected
        self.choose = choose
        self.compare = compare
        self.hide = hide
        _month = State(initialValue: ReportMonth(containing: selected, firstWeekday: 1).first)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let hide {
                    Button("Hide calendar", systemImage: "sidebar.left", action: hide)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                if let index {
                    NightCalendar(month: $month, index: index, selected: selected, choose: choose)
                }
                if nights.count > 1 {
                    Button(action: compare) {
                        Label("Compare nights", systemImage: "rectangle.split.2x1").frame(maxWidth: .infinity)
                    }.buttonStyle(.bordered).controlSize(.large)
                }
            }.padding(.horizontal, 12)
        }
        .fitVerticalScroll()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .task(id: nights) { index = CalendarIndex(nights) }
        .onChange(of: selected) { month = ReportMonth(containing: selected, firstWeekday: 1).first }
    }
}
