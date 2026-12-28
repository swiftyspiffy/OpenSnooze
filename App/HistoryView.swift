import SwiftUI
import Charts
import UniformTypeIdentifiers

struct HistoryView: View {
    let archive: Archive
    @Environment(Library.self) private var library
    @Environment(\.reportBook) private var reportBook
    @State var end: Day
    @AppStorage("comfortable") private var comfortable = false
    @State var range = 30
    @AppStorage("history.table") private var table = false
    @State private var measure = Trend.summary(.usage)
    @State private var selecting = false
    @State private var focus: Date?
    @State private var sharing = false
    @State private var bookmark: Night?
    @Environment(JournalSession.self) private var journal
    @Environment(\.dynamicTypeSize) private var size

    private var measurePicker: some View {
        Picker("Measure", selection: $measure) {
            ForEach(Trend.available(in: archive.nights)) { item in
                Text(item.title).tag(item)
            }
        }.padding(.leading, -11)
    }

    private var endButton: some View {
        HStack {
            Button { selecting = true } label: { Label("Ends \(end.short)", systemImage: "calendar") }
            if let latest = archive.latestUsable, latest.day != end {
                Button("Latest") { end = latest.day; focus = nil }
            }
        }
    }

    var body: some View {
        let nights = archive.period(ending: end, days: range)
        let summary = archive.period(ending: end.advanced(-range), days: range)
        let start = end.advanced(1-range)
        let tabular = table && UIDevice.current.hasLargeDisplay && !size.isAccessibilitySize
        VStack(spacing: 0) {
            if tabular {
                HStack {
                    Picker("Range", selection: $range) {
                        ForEach([7, 30, 90, 365], id: \.self) { n in Text("\(n)d").tag(n) }
                    }
                    Spacer()
                    endButton
                    if let report = TravelPAP.Report(archive, ending: end, days: range) {
                        NavigationLink("Luna TravelPAP") { TravelPAPReportView(report: report, end: end) }
                    }
                    Button("Report", systemImage: "square.and.arrow.up") { sharing = true }.labelStyle(.iconOnly)
                }.padding(.horizontal)
                HistoryTable(archive: archive, book: reportBook ?? library.book, nights: nights)
            } else { charts(nights, start: start, summary: summary) }
        }
        .toolbar {
            if !archive.isSample {
                ToolbarItem(placement: .topBarTrailing) {
                    let day = focus.map { Day(local: $0, zone: .gmt) } ?? end
                    let night = archive.nights.first { $0.day == day }
                    Menu {
                        Section(day.label) {
                            Button("Appointment bookmarks", systemImage: "bookmark") { bookmark = night }
                                .disabled(night == nil)
                            Button("Sleep journal", systemImage: "book.closed") {
                                journal.begin(day, in: library.notebook, night: night)
                            }
                        }
                    } label: { Label("History options", systemImage: "ellipsis.circle") }
                }
            }
            if UIDevice.current.hasLargeDisplay && !size.isAccessibilitySize {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(table ? String(localized: "History") : String(localized: "Table"), systemImage: table ? "chart.bar" : "tablecells") { table.toggle() }
                }
            }
        }
        .background(Color(uiColor: .systemGroupedBackground)).navigationTitle("History")
        .helpTools(.history)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: Day.self) { day in
            if let night = archive.nights.first(where: { $0.day == day }) {
                Dashboard(archive: archive, selected: night)
            }
        }
        .onChange(of: archive) { old, updated in
            if end == old.latestUsable?.day, let latest = updated.latestUsable { end = latest.day }
            if let focus, !updated.period(ending: end, days: range).contains(where: { $0.day == Day(local: focus, zone: .gmt) }) {
                self.focus = nil
            }
            if !Trend.available(in: updated.nights).contains(measure) { measure = .summary(.usage) }
        }
        .onChange(of: table) { focus = nil }
        .onChange(of: range) { focus = nil }
        .diagnosticSheet(item: $bookmark) { night in
            BookmarkEditor(store: library.notebook, machine: (reportBook ?? library.book).selected,
                           day: night.day, time: nil, zone: night.originZone ?? archive.zone)
        }
        .onChange(of: measure) { focus = nil }
        .diagnosticSheet(isPresented: $selecting) {
            NightPicker(title: String(localized: "End of period"), nights: archive.nights, selected: end) { night in
                end = night.day
                focus = nil
            }
        }
        .diagnosticSheet(isPresented: $sharing) {
            VisitReview(archive: archive, book: reportBook ?? library.book, notebook: library.notebook, first: start.value, last: end.value)
        }
    }

    private func charts(_ nights: [Night], start: Day, summary: [Night]) -> some View {
        let travel = TravelPAP.Report(archive, ending: end, days: range)
        return ReportPages(wideChart: true) { mode in
            VStack(spacing: 16) {
                Picker("Range", selection: $range) {
                    ForEach([7,30,90,365], id: \.self) { n in Text("\(n)d").tag(n).accessibilityLabel("\(n) days") }
                }.pickerStyle(.segmented).reportAnchor(.range)
                VStack(alignment: .leading, spacing: 14) {
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            measurePicker.fixedSize(horizontal: true, vertical: false)
                            Spacer()
                            endButton.fixedSize(horizontal: true, vertical: false)
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            measurePicker
                            endButton
                        }
                    }.font(.subheadline.weight(.medium))
                    let point = focus.map { Day(local: $0, zone: .gmt) }
                    let night = nights.first { $0.day == point }
                    let lightTrip = measure == .summary(.score) && archive.source == TravelPAP.source
                    let previous = lightTrip ? TravelPAP.Report(archive, ending: end.advanced(-range), days: range)?.score.map { Double($0.total) } : measure.average(summary)
                    let periodValue = lightTrip ? travel?.score.map { Double($0.total) } : measure.average(nights)
                    let reading = point == nil ? periodValue : night.flatMap(measure.value)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(point?.label ?? (lightTrip ? ScoreSource.lightTrip.label : String(localized: "Nightly average"))).foregroundStyle(Color.detailText).font(.subheadline)
                        if measure == .summary(.score), point == nil, Night.mixedScores(nights) {
                            Text("These scores use different methods. Choose a night to see its score.").font(.callout)
                        }
                        Text(measure.format(reading))
                            .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                        if let previous {
                            Text("Previous \(range) days · \(measure.format(previous))").font(.callout).foregroundStyle(Color.detailText)
                        }
                    }
                    if nights.contains(where: { measure.value($0) != nil }) {
                        let guide = ChartGuide(trend: measure, archive: archive, nights: nights)
                        let usual = UsualRange(measure, before: end, in: archive.nights)
                        Chart {
                            if let usual { PersonalBand(usual: usual, start: start, end: end) }
                            ForEach(nights) { night in
                                if let value = measure.value(night) {
                                    BarMark(x: .value("Night", night.day.value, unit: .day, calendar: Day.calendar),
                                            y: .value(measure.unit, value))
                                    .cornerRadius(3)
                                    .foregroundStyle(point == nil || night.day == point ? Color.lagoon : Color.lagoon.opacity(0.8))
                                    .accessibilityLabel(night.day.label)
                                    .accessibilityValue(measure.format(value))
                                }
                            }
                            if let guide { GuideLines(guide: guide) }
                            if let point { RuleMark(x: .value("Selected", point.value)).foregroundStyle(Color.primary) }
                        }
                        .chartXScale(domain: start.value.addingTimeInterval(-43200)...end.value.addingTimeInterval(43199))
                        .chartXSelection(value: $focus)
                        .inspectChart(tooltip: { _ in (point?.label ?? "") + " · " + measure.format(reading) }) { focus = $0 }
                        .chartYAxis { readingAxis() }
                        .chartXAxis { nightAxis(from: start, through: end, simple: comfortable) }
                        .environment(\.timeZone, .gmt).environment(\.calendar, Day.calendar)
                        .modifier(HistoryChartHeight(mode: mode))
                        Text("\(nights.compactMap(measure.value).count) of \(range) nights with a value · \(measure == .summary(.usage) ? String(localized: "minutes") : (measure.unit.isEmpty ? String(localized: "count") : measure.unit))")
                            .font(.caption).foregroundStyle(Color.detailText)
                        if nights.contains(where: { $0.readingScope == .pdfChart }) {
                            Text("Nights from myAir PDFs use estimates from the daily charts. Missing values are left blank.")
                                .font(.footnote).foregroundStyle(Color.detailText)
                        }
                        ShareGraphButton(sample: archive.isSample, estimates: nights.contains { $0.readingScope == .pdfChart }) {
                            GraphExcerpt(trend: measure, nights: nights, start: start, days: range)
                        }
                        if let usual { RangeKey(usual: usual, trend: measure) }
                        if let guide { GuideCaption(guide: guide, reading: reading) }
                    } else {
                        EmptyHint(title: String(localized: "No readings in this period"), detail: String(localized: "Choose another end date to look further back."), icon: "calendar.badge.clock")
                        Button("Choose another date", systemImage: "calendar") { selecting = true }.buttonStyle(.bordered)
                    }
                    if point != nil {
                        HStack {
                            if let night {
                                NavigationLink(value: night.day) {
                                    Label("View night", systemImage: "moon.stars")
                                }
                            } else { Text("No record").foregroundStyle(Color.detailText) }
                            Spacer()
                            Button("Clear") { focus = nil }
                        }.font(.subheadline.bold()).frame(minHeight: 44)
                    }
                }.panel().reportAnchor(.trend)
                if let report = travel {
                    NavigationLink { TravelPAPReportView(report: report, end: end) } label: {
                        LabeledContent {
                            if let score = report.score { Text(verbatim: "\(score.total)/100").monospacedDigit() }
                        } label: {
                            Label("Luna TravelPAP", systemImage: "chart.bar.doc.horizontal")
                        }.panel()
                    }
                }
                if !archive.isSample {
                    WeeklyGoal(archive: archive, end: end)
                }
                if let periods = archive.periods {
                    NavigationLink { MyAirPeriodsView(periods: periods) } label: {
                        Label("myAir PDF summaries", systemImage: "doc.text").frame(maxWidth: .infinity, alignment: .leading).panel()
                    }
                }
                if !archive.isSample {
                    NavigationLink { JournalView(store: library.notebook, archive: archive) } label: {
                        Label("Journal & comparisons", systemImage: "book.closed").frame(maxWidth: .infinity, alignment: .leading).panel()
                    }
                }
                MilestoneLink(archive: archive)
            }
        } detail: { mode in
            LazyVStack(spacing: 14) {
                HStack {
                    Text("Recorded nights").font(.headline)
                    Spacer()
                    Button { sharing = true } label: { Label("Report", systemImage: "square.and.arrow.up") }
                }.padding(.horizontal, 4).reportAnchor(.records)
                if !archive.isSample {
                    NavigationLink {
                        TripReview(book: reportBook ?? library.book, notebook: library.notebook, start: start, end: end)
                    } label: {
                        Label("Review travel nights", systemImage: "airplane")
                    }
                }
                let highlighted = focus.map { Day(local: $0, zone: .gmt) }
                if mode != .continuous, let highlighted, let current = nights.first(where: { $0.day == highlighted }) {
                    NavigationLink {
                        if current.score != nil { ScoreDetails(night: current, archive: archive) }
                        else { Dashboard(archive: archive, selected: current) }
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(current.day.label, systemImage: "calendar").font(.subheadline.bold()).foregroundStyle(.primary)
                            ScoreCard(night: current, sample: archive.isSample)
                        }
                    }.buttonStyle(.plain)
                }
                ForEach(nights.reversed()) { night in
                    NavigationLink(value: night.day) {
                        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 13))
                        layout {
                            Group {
                                if let score = night.score { Text(String(score)) }
                                else { Image(systemName:"moon.fill") }
                            }.font(.headline.monospacedDigit()).foregroundStyle(Color.lagoon)
                                .frame(minWidth: 42, minHeight: 42).background(Color.lagoon.opacity(0.09), in: .circle)
                                .accessibilityLabel(night.score.map { "\(archive.isSample ? (StoreCapture.enabled ? String(localized: "Nightly score") : String(localized: "Sample score")) : night.scoreSource.label) \($0)" } ?? String(localized: "Score unavailable"))
                            VStack(alignment: .leading, spacing: 3) {
                                if let machine = (reportBook ?? library.book).profile(for: night) {
                                    MachineBadge(machine: machine).font(.caption.bold())
                                } else if let origin = night.displayOrigin { Text(origin).font(.caption.bold()).foregroundStyle(Color.lagoon) }
                                Text((night.day.relative(to: Day(local: .now)).map { $0 + " · " } ?? "") + night.day.label + (night.provisional == true ? String(localized: " · Partial") : "")).font(.headline)
                                if night.score != nil {
                                    Text(archive.isSample ? (StoreCapture.enabled ? String(localized: "Nightly score") : String(localized: "Sample score")) : night.scoreSource.label)
                                        .font(.caption).foregroundStyle(Color.detailText)
                                }
                                Text(night.usageLabel + String(localized: "  ·  AHI ") + Measure.events.format(night.ahi, showUnit: false))
                                    .font(.subheadline).foregroundStyle(Color.detailText)
                                if night.readingScope == .pdfChart {
                                    Text("Estimates from PDF").font(.caption.bold()).foregroundStyle(Color.lagoon)
                                }
                            }
                            if !size.isAccessibilitySize { Spacer(); Image(systemName: "chevron.right").font(.caption).foregroundStyle(Color.detailText) }
                        }.panel()
                        .overlay {
                            if let focus, Day(local: focus, zone: .gmt) == night.day {
                                RoundedRectangle(cornerRadius: 21).stroke(Color.lagoon, lineWidth: 2)
                            }
                        }
                    }.buttonStyle(.plain).reportAnchor(.night(night.day))
                        .modifier(NightMenu(night: night, archive: archive, book: reportBook ?? library.book))
                }
            }
        }
    }
}

private struct HistoryChartHeight: ViewModifier {
    let mode: ReportLayout.Mode
    @Environment(\.expandedHistory) private var expanded

    func body(content: Content) -> some View {
        let tall = expanded || (UIDevice.current.hasLargeDisplay && mode == .columns)
        content.frame(height: mode == .rows ? 120 : (tall ? 255 : 185))
    }
}

struct TherapyReport: Transferable {
    let archive: Archive
    let nights: [Night]
    let start: Day
    let end: Day
    var goal: String? = nil
    var bookmarks: [VisitBookmark] = []
    var trip: [TripReport.Row] = []
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { report in await report.pdf() }
            .suggestedFileName { Transfer.filename(from: $0.start, through: $0.end, extension: "pdf") }
    }

    @MainActor func pdf() -> Data {
        let operation = DeveloperLog.shared.begin(.pdf, count: nights.count)
        defer { DeveloperLog.shared.finish(operation, .succeeded) }
        ActivityHistory.shared.log(.export, .requested)
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let ink = UIColor(red: 0.055, green: 0.16, blue: 0.25, alpha: 1)
        let teal = UIColor(red: 0.025, green: 0.41, blue: 0.40, alpha: 1)
        let muted = UIColor(red: 0.28, green: 0.35, blue: 0.41, alpha: 1)
        let wash = UIColor(red: 0.94, green: 0.97, blue: 0.98, alpha: 1)
        let heading = UIFont.boldSystemFont(ofSize: 11)
        let font = UIFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .regular)
        let small = UIFont.systemFont(ofSize: 10)
        let metrics: [Measure] = [.usage, .score, .events, .leak, .mask]
        let mixed = Night.mixedLeakTypes(nights)
        let leak = mixed ? String(localized: "Leak¹") : nights.first { $0.leak != nil }?.leakLabel ?? String(localized: "Leak")
        let hasEstimates = nights.contains { $0.readingScope == .pdfChart }
        let perPage = 24
        let mainPages = 1 + (nights.count + perPage - 1) / perPage
        let machineRows = trip.flatMap { row in
            (row.machines.isEmpty ? ["—"] : row.machines).enumerated().map { (row, $0.offset == 0, $0.element) }
        }
        let tripPages = (machineRows.count + perPage - 1) / perPage
        let pages = mainPages + tripPages + (bookmarks.count + 6) / 7
        let span = max(1, 1 + Int(end.value.timeIntervalSince(start.value) / 86400))
        let travel = TravelPAP.Report(archive, ending: end, days: span)
        let prisma = archive.source == Prisma.source
        let prismaFields: [Measure:ReportColumn] = [.score:.obstructive, .events:.central, .leak:.highLeak, .mask:.p90]
        let titles = prisma ? [String(localized:"Average use"), "oAHI (/h)", "cAHI (/h)",
                               String(localized:"High leak percentage") + " (%)", "P90 (hPa)"] : travel == nil ?
            [String(localized: "Therapy time"), String(localized: "Score"), String(localized: "AHI / hour"), leak + String(localized: " (L/min)"), String(localized: "Mask on/off")] :
            [String(localized: "Average use"), ScoreSource.lightTrip.label, String(localized: "AHI / hour"), String(localized: "Average leak"), "Pressure P95".localizedLabel]
        func daily(_ metric: Measure, _ night: Night) -> Double? {
            if prisma, let field = prismaFields[metric] { return field.value(night) }
            if travel != nil {
                if metric == .leak { return Trend.lunaMeanLeak.value(night) }
                if metric == .mask { return Trend.lunaPressure.value(night) }
            }
            return metric.value(night)
        }
        func aggregate(_ metric: Measure) -> Double? {
            if prisma, let field = prismaFields[metric] {
                let values = nights.compactMap(field.value)
                return values.isEmpty ? nil : values.reduce(0,+) / Double(values.count)
            }
            guard let travel else { return metric.average(nights) }
            return switch metric {
            case .usage: travel.averageUse.map(Double.init)
            case .score: travel.score.map { Double($0.total) }
            case .events: travel.ahi
            case .leak: travel.leak
            case .mask: travel.pressure95
            }
        }
        func display(_ metric: Measure, _ value: Double?) -> String {
            if prisma && metric != .usage { return value?.formatted(.number.precision(.fractionLength(0...2))) ?? "—" }
            return metric.format(value, showUnit:false)
        }
        return UIGraphicsPDFRenderer(bounds: page).pdfData { context in
            func text(_ value: String, _ x: CGFloat, _ y: CGFloat, _ face: UIFont, _ color: UIColor, _ width: CGFloat = 540) {
                let style = NSMutableParagraphStyle()
                style.lineBreakMode = .byTruncatingTail
                // Allow longer translated column titles to fit the fixed PDF grid.
                let available = min(width, 576 - x)
                let measured = (value as NSString).size(withAttributes: [.font: face]).width
                let fitted = face.withSize(face.pointSize * min(1, max(0.75, available / max(1, ceil(measured)))))
                let rect = CGRect(x: x, y: y, width: available, height: face.lineHeight + 2)
                (value as NSString).draw(in: rect, withAttributes: [.font: fitted, .foregroundColor: color, .paragraphStyle: style])
            }
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UIColor, _ r: CGFloat = 0) {
                color.setFill()
                UIBezierPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r).fill()
            }
            func begin(_ number: Int, _ title: String) {
                context.beginPage()
                text(archive.isSample ? String(localized: "OPENSNOOZE   /   SAMPLE DATA") : String(localized: "OPENSNOOZE   /   THERAPY REPORT"), 36, 30, heading, teal)
                text("\(start.iso)   –   \(end.iso)", 405, 30, heading, ink)
                text(title, 36, 53, .boldSystemFont(ofSize: 24), ink)
                text("\(archive.source.localizedLabel)  ·  \(TimeZone.autoupdatingCurrent.identifier)", 36, 88, font, muted)
                box(36, 728, 540, 1, teal)
                text(String(localized: "Independent summary  ·  Verify against the original report"), 36, 741, small, muted, 460)
                text("\(number) / \(pages)", 506, 741, heading, ink)
            }
            @MainActor func graph(_ metric: Measure, y: CGFloat, title: String, unit: String, color: UIColor) {
                let points = nights.compactMap { row -> (Int, Double)? in
                    guard let value = daily(metric, row) else { return nil }
                    return (Int(row.day.value.timeIntervalSince(start.value)/86400), value)
                }
                text(title, 36, y, .boldSystemFont(ofSize: 15), ink, 384)
                text(unit, 427, y + 3, small, muted)
                guard !points.isEmpty else {
                    text(String(localized: "No values in this period"), 36, y + 60, font, muted)
                    return
                }
                let scale = metric == .usage ? 60.0 : 1.0
                let ceiling = max(1, ceil((points.map(\.1).max() ?? 0) / scale))
                for i in 0...2 {
                    let line = y + 32 + CGFloat(i * 46)
                    box(72, line, 504, 0.6, muted.withAlphaComponent(0.4))
                    text((ceiling * Double(2 - i) / 2).formatted(.number.precision(.fractionLength(0...1))), 36, line-6, small, muted, 35)
                }
                let step = 504 / CGFloat(span)
                for (i, value) in points where i >= 0 && i < span {
                    let height = max(1, 92 * value / scale / ceiling)
                    let w = min(28, step * 0.8)
                    box(72 + step * (CGFloat(i) + 0.5) - w/2, y + 124 - height, w, height, color, min(2, w/2))
                }
                text(start.iso, 72, y + 130, small, muted)
                text(end.iso, 510, y + 130, small, muted)
            }
            begin(1, String(localized: "Your nights at a glance"))
            text(String(localized: "\(nights.count) recorded dates out of \(span)   ·   \(nights.filter { $0.provisional == true }.count) partial"), 36, 120, heading, ink)
            for (i, metric) in metrics.enumerated() {
                let x = 36 + 110 * CGFloat(i)
                box(x, 145, 100, 84, wash, 9)
                text(titles[i], x+8, 156, small, ink, 86)
                text(display(metric, aggregate(metric)), x+8, 174, .boldSystemFont(ofSize: 16), teal, 86)
                text(String(localized: "\(nights.compactMap { daily(metric, $0) }.count) values"), x+8, 202, small, muted, 86)
            }
            if let goal { text(goal, 36, 238, heading, teal) }
            graph(.usage, y: 260, title: String(localized: "Therapy time"), unit: String(localized: "Hours per date"), color: teal)
            if prisma {
                graph(.mask, y: 434, title: "Pressure P90".localizedLabel, unit: "hPa", color: ink)
            } else {
                graph(.events, y: 434, title: String(localized: "Breathing events"), unit: String(localized: "AHI · events per hour"), color: ink)
            }
            text(String(localized: "Reading this report"), 36, 615, heading, teal)
            if let travel {
                let used = String(localized: "Days of use") + "  \(travel.used)/\(span)"
                let four = String(localized: "At least \(4) hours") + "  \(travel.fourHours)/\(span)"
                text([used, four, String(localized: "Therapy time") + "  " + Measure.usage.format(Double(travel.minutes))].joined(separator: "   ·   "), 36, 638, font, muted)
            } else {
                text(String(localized: "Cards show nightly averages, including partial reports. Missing readings are excluded."), 36, 638, font, muted)
            }
            text(String(localized: "Blank dates in the charts have no value. A short mark at the baseline can represent zero."), 36, 657, font, muted)
            text(travel != nil ? "LightTrip · " + String(localized: "Average leak") + " (L/min) · " + "Pressure P95".localizedLabel + " (cmH₂O)" : mixed ? String(localized: "¹ Total leak and other leak readings are not averaged together.") : String(localized: "A dash means there was no reported value."), 36, 676, font, muted)
            if prisma {
                text("oAHI · " + "Obstructive AHI".localizedLabel + "    cAHI · " + "Central AHI".localizedLabel, 36, 695, font, muted)
            } else { text(Night.mixedScores(nights) ? String(localized: "* Partial night. Different score sources are not averaged.") : String(localized: "* Partial night. OpenSnooze calculates scores marked est."), 36, 695, font, muted) }
            if hasEstimates { text(String(localized: "Usage and AHI marked ~ are estimates from daily PDF charts."), 36, 714, font, muted) }
            let columns: [CGFloat] = [42, 147, 235, 308, 385, 482, 576]
            let headers = prisma || travel != nil ? [String(localized: "Date"), String(localized: "Usage")] + Array(titles.dropFirst()) : [String(localized: "Date"), String(localized: "Usage"), String(localized: "Score"), String(localized: "AHI / h"), leak + String(localized: " (L/min)"), String(localized: "Mask on/off")]
            for offset in stride(from: 0, to: nights.count, by: perPage) {
                begin(2 + offset / perPage, String(localized: "Nightly readings"))
                box(36, 114, 540, 26, ink, 4)
                for i in headers.indices { text(headers[i], columns[i], 120, heading, .white, columns[i+1]-columns[i]-3) }
                for (i, night) in nights.dropFirst(offset).prefix(perPage).enumerated() {
                    let y = CGFloat(143 + i*22)
                    if i.isMultiple(of: 2) { box(36, y, 540, 22, wash) }
                    text(night.day.iso + (night.provisional == true ? " *" : ""), 42, y+4, font, ink, 101)
                    for (j, metric) in metrics.enumerated() {
                        var suffix = mixed && metric == .leak && night.totalLeak == true && night.leak != nil ? " T" : ""
                        if night.readingScope == .pdfChart, metric == .usage || metric == .events, metric.value(night) != nil {
                            suffix = " ~"
                        }
                        if metric == .score, night.score != nil {
                            switch night.scoreSource {
                            case .estimated: suffix = String(localized: " est.")
                            case .micro: suffix = " Micro"
                            case .myAir: suffix = " myAir"
                            case .dashboard: suffix = " Dash"
                            case .mini: suffix = " Mini"
                            case .lightTrip: suffix = " LT"
                            case .imported: suffix = String(localized: " file")
                            }
                        }
                        text(display(metric, daily(metric, night)) + suffix, columns[j+1], y+4, font, ink, columns[j+2]-columns[j+1]-4)
                    }
                }
                text(String(localized: "* Partial report   ·   est. = OpenSnooze estimate   ·   AHI is events per hour   ·   A dash means no value"), 36, 681, small, muted)
                if hasEstimates { text(String(localized: "~ Estimate from a daily PDF chart."), 36, 718, small, muted) }
                if mixed { text(String(localized: "¹ T marks total leak including vent flow."), 36, 700, small, muted) }
            }
            for (i, item) in machineRows.enumerated() {
                let (row, first, name) = item
                if i.isMultiple(of: perPage) {
                    begin(mainPages + 1 + i / perPage, String(localized: "Usage by machine"))
                    box(36, 114, 540, 26, ink, 4)
                    text(String(localized: "Date"), 42, 120, heading, .white, 78)
                    text(String(localized: "Machine"), 122, 120, heading, .white, 221)
                    text(String(localized: "Daily total"), 346, 120, heading, .white, 76)
                    text(String(localized: "Status"), 425, 120, heading, .white, 145)
                    text(String(localized: "Each daily total counts once. Overlapping or untimed reports use the longest record."), 36, 682, small, muted)
                    text(String(localized: "A missing record is different from a reported zero."), 36, 700, small, muted)
                }
                let y = CGFloat(143 + (i % perPage) * 22)
                if i.isMultiple(of: 2) { box(36, y, 540, 22, wash) }
                text(row.day.iso, 42, y+4, font, ink, 78)
                text(name.split(whereSeparator: \.isWhitespace).joined(separator: " "), 122, y+4, font, ink, 221)
                if first { text(row.usage, 346, y+4, font, ink, 76) }
                text(row.status, 425, y+4, small, ink, 145)
            }
            for (i, mark) in bookmarks.enumerated() {
                if i.isMultiple(of: 7) { begin(mainPages + tripPages + 1 + i / 7, String(localized: "Appointment bookmarks")) }
                let y = CGFloat(123 + i % 7 * 84)
                text(mark.label, 36, y, heading, teal)
                let cleaned = mark.question.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
                (cleaned as NSString).draw(in: CGRect(x: 36, y: y+19, width: 540, height: 61),
                                           withAttributes: [.font: font, .foregroundColor: ink])
            }
        }
    }
}

struct MyAirPeriodsView: View {
    let periods: [TherapyPeriod]
    @State private var days = 30

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Picker("Period", selection: $days) {
                    ForEach(periods, id: \.days) { period in
                        Text("\(period.days) days").tag(period.days)
                    }
                }.pickerStyle(.segmented)
                if let period = periods.first(where: { $0.days == days }) {
                    Text("\(period.end.advanced(1 - days).label) – \(period.end.label)")
                        .font(.headline).frame(maxWidth: .infinity)
                    VStack(alignment: .leading, spacing: 14) {
                        Label("Average use", systemImage: "moon.stars.fill")
                            .font(.headline).foregroundStyle(Color.lagoon)
                        Text(Measure.usage.format(Double(period.minutes)))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Divider()
                        LabeledContent("Average events per hour (AHI)", value: period.ahi.formatted())
                        LabeledContent("Leak (95th percentile)", value: String(localized: "\(period.leak.formatted()) L/min"))
                    }.panel()
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Days of use", systemImage: "calendar").font(.headline)
                        usageBar(hours: 4, count: period.fourHours)
                        usageBar(hours: 6, count: period.sixHours)
                    }.panel()
                    Text("These numbers come directly from the summary printed in your PDF. A day with six hours of use also counts toward four hours.")
                        .font(.footnote).foregroundStyle(Color.detailText)
                }
            }.frame(maxWidth: 600).padding().frame(maxWidth: .infinity)
        }
        .fitVerticalScroll()
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("myAir PDF summaries")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func usageBar(hours: Int, count: Int) -> some View {
        VStack(spacing: 8) {
            LabeledContent("At least \(hours) hours", value: String(localized: "\(count) of \(days) days"))
            ProgressView(value: Double(count), total: Double(days)).tint(Color.lagoon).accessibilityHidden(true)
        }
    }
}
