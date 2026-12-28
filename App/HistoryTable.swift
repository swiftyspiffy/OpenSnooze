import SwiftUI

struct HistoryTable: View {
    let archive: Archive
    let book: MachineLibrary
    let nights: [Night]
    @AppStorage("table.layout") private var data = Data()
    @AppStorage("table.sort") private var sort = ReportColumn.date
    @AppStorage("table.ascending") private var ascending = false
    @State private var columns = false
    @State private var query = ""
    @State private var layout = ColumnLayout()
    @State private var rows: [HistoryRow] = []

    private var visible: [ReportColumn] { layout.visible.filter { $0.available(in: archive) } }
    private var sortKey: ReportColumn { sort.available(in: archive) ? sort : .date }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                TextField("Search", text: $query).textFieldStyle(.roundedBorder)
                Button("Columns", systemImage: "slider.horizontal.3") { columns = true }
            }.padding(.horizontal)
            ScrollView(.horizontal) {
                ScrollView {
                    LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                        Section {
                            ForEach(filtered) { row in
                                NavigationLink(value: row.id) {
                                    HStack(spacing: 0) {
                                        ForEach(visible) { column in
                                            Text(column.label(row.night, machine: row.machine))
                                                .foregroundStyle(column == .date ? Color.lagoon : Color.primary)
                                                .lineLimit(1).padding(.horizontal, 8)
                                                .frame(width: layout.width(column), alignment: .leading)
                                        }
                                    }.monospacedDigit().frame(minHeight: UIDevice.current.userInterfaceIdiom == .mac ? 30 : 44)
                                        .contentShape(Rectangle()).background(row.night.provisional == true ? Color.orange.opacity(0.1) : Color.clear)
                                }
                                .buttonStyle(.plain)
                                .modifier(NightMenu(night: row.night, archive: archive, book: book))
                                Divider()
                            }
                        } header: { header }
                    }
                }.frame(width: visible.reduce(0) { $0 + layout.width($1) })
            }
            if archive.source == Prisma.source {
                Text(verbatim: "oAHI · cAHI (/h)     P90 (hPa)     RECOVER (min)").font(.caption)
            } else if archive.source == TravelPAP.source {
                Text(String(localized: "Pressure") + " (cmH₂O) · " + String(localized: "Leak") + " (L/min)").font(.caption)
            } else if sortKey == .pressure || visible.contains(.pressure) {
                Text(String(localized: "Therapy pressure") + " · " + String(localized: "Sample mean") + " (cmH₂O)").font(.caption)
            }
        }
        .padding(.vertical, 8)
        .onAppear { layout = ColumnLayout.load(data); refresh() }
        .onChange(of: data) { layout = ColumnLayout.load(data) }
        .onChange(of: layout) { if let value = try? JSONEncoder().encode(layout) { data = value } }
        .onChange(of: nights) { refresh() }
        .onChange(of: sort) { refresh() }
        .onChange(of: ascending) { refresh() }
        .diagnosticSheet(isPresented: $columns) {
            NavigationStack {
                List {
                    ForEach(layout.order.filter { $0.available(in: archive) }) { column in
                        Toggle(column.localizedTitle, isOn: Binding(get: { !layout.hidden.contains(column) }, set: { show in
                            if show { layout.hidden.remove(column) } else { layout.hidden.insert(column) }
                        })).disabled(column == .date)
                    }.onMove { from, to in
                        var ordered = layout.order.filter { $0.available(in: archive) }
                        ordered.move(fromOffsets: from, toOffset: to)
                        var iterator = ordered.makeIterator()
                        layout.order = layout.order.map { $0.available(in: archive) ? (iterator.next() ?? $0) : $0 }
                    }
                    Button("Restore default layout") { layout = ColumnLayout() }
                }
                .environment(\.editMode, .constant(.active)).navigationTitle("Columns")
                .toolbar { Button("Done") { columns = false }.keyboardShortcut(.cancelAction) }
            }
        }
    }

    private var filtered: [HistoryRow] {
        guard !query.isEmpty else { return rows }
        return rows.filter { "\($0.id.iso) \($0.id.label) \($0.machine)".localizedCaseInsensitiveContains(query) }
    }

    private func refresh() {
        let list = nights.map { HistoryRow(night: $0, machine: book.profile(for: $0)?.name ?? $0.displayOrigin ?? archive.device ?? archive.source.localizedLabel) }
        rows = HistoryRow.sorted(list, by: sortKey, ascending: ascending)
    }

    private var header: some View {
        HStack(spacing: 0) {
            ForEach(visible) { key in
                let width = layout.width(key)
                HStack(spacing: 0) {
                    Button {
                        if sort == key { ascending.toggle() } else { sort = key; ascending = true }
                    } label: {
                        HStack(spacing: 3) {
                            Text(key.localizedTitle).lineLimit(2)
                            if sortKey == key { Image(systemName: ascending ? "chevron.up" : "chevron.down").font(.caption) }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(.plain).padding(.leading, 8)
                    ResizeHandle(value: width, range: 90...360, reset: key.width) { layout.widths[key] = $0 }
                }.frame(width: width)
            }
        }.font(.subheadline.bold()).background(Color(uiColor: .secondarySystemBackground))
    }
}

struct NightMenu: ViewModifier {
    let night: Night
    let archive: Archive
    let book: MachineLibrary
    @Environment(Library.self) private var library
    @Environment(\.openWindow) private var openWindow
    @Environment(\.supportsMultipleWindows) private var windows
    @Environment(JournalSession.self) private var journal
    @State private var action: Action?
    private enum Action: Int, Identifiable { case compare, mark, export; var id: Int { rawValue } }
    private var other: Night? { archive.previousUse(before: night) ?? archive.nights.first { $0.day != night.day } }

    func body(content: Content) -> some View {
        content.contextMenu {
            if windows && !archive.isSample {
                Button("New window", systemImage: "macwindow.badge.plus") {
                    openWindow(id: "night", value: ReportWindow(machine: book.selected, day: night.day))
                }
            }
            Button("Compare nights", systemImage: "rectangle.split.2x1") { action = .compare }.disabled(other == nil)
            if !archive.isSample {
                Button("Appointment bookmarks", systemImage: "bookmark") { action = .mark }
                Button("Sleep journal", systemImage: "book.closed") {
                    journal.begin(night.day, in: library.notebook, night: night)
                }
            }
            Button("Copy summary", systemImage: "doc.on.doc") {
                let leak = night.travelPAP == nil ? night.leakLabel + " " + Measure.leak.format(night.leak)
                    : Trend.lunaMeanLeak.title + " " + Trend.lunaMeanLeak.format(Trend.lunaMeanLeak.value(night))
                let prisma = [ReportColumn.obstructive, .central, .p90, .highLeak, .recover].compactMap { column in
                    guard let reading = night.metrics?.first(where: { $0.name == column.rawValue }) else { return nil as String? }
                    return column.localizedTitle + " " + Trend.reading(reading.name,reading.unit).format(reading.value)
                }
                let line = night.prisma != nil ? ([night.day.label,night.usageLabel] + prisma).joined(separator: " · ") :
                    [night.day.label, night.usageLabel, "AHI " + Measure.events.format(night.ahi, showUnit: false),
                            leak].joined(separator: " · ")
                UIPasteboard.general.setItems([["public.utf8-plain-text": line]], options: [.localOnly: true, .expirationDate: Date.now.addingTimeInterval(120)])
            }
            Button("Therapy report", systemImage: "square.and.arrow.up") { action = .export }
        }
        .diagnosticSheet(item: $action) { task in
            switch task {
            case .compare:
                if let other { NightComparison(archive: archive, first: night, second: other).presentationSizing(.page) }
            case .export:
                VisitReview(archive: archive, book: book, notebook: library.notebook, first: night.day.value, last: night.day.value)
            case .mark:
                BookmarkEditor(store: library.notebook, machine: book.selected, day: night.day, time: nil, zone: night.originZone ?? archive.zone)
            }
        }
    }
}
