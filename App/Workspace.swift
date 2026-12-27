import SwiftUI

struct ReportWindow: Hashable, Codable {
    let machine: UUID?
    let day: Day
    let id: UUID
    init(machine: UUID?, day: Day) { self.machine = machine; self.day = day; self.id = UUID() }
}

struct DetachedReport: View {
    let route: ReportWindow
    let library: Library
    @SceneStorage("report.machine") private var machine: String?
    @SceneStorage("report.date") private var date = ""

    var body: some View {
        let id = machine.map { UUID(uuidString: $0) } ?? route.machine
        NavigationStack {
            Group {
                if let book = library.book.viewing(id), let archive = book.current,
                   let first = archive.nights.first(where: { $0.day.iso == date }) ??
                    archive.nights.first(where: { $0.day == route.day }) ?? archive.latestUsable {
                    Dashboard(archive: archive, selected: first, remembered: $date)
                        .environment(\.reportBook, book).id(id)
                } else { ContentUnavailableView("No record", systemImage: "calendar") }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Show nights from", selection: Binding(get: { id?.uuidString ?? "" }, set: { machine = $0 })) {
                        Text("All machines").tag("")
                        ForEach(library.book.machines) { MachineBadge(machine: $0).tag($0.id.uuidString) }
                    }
                }
            }
        }
        .modifier(JournalPresenter(store: library.notebook))
    }
}

enum WorkTool: String, CaseIterable, Identifiable {
    case open = "Import from Files", sync = "Sync now", compare = "Compare nights", export = "Export & share"
    case bedside = "Bedside mode", find = "Choose a night", latest = "Latest", machine = "Machines"
    case today = "Today", window = "New window", help = "Help & feedback", customize = "Customize toolbar"
    var id: Self { self }
    var icon: String {
        switch self {
        case .open: "doc.badge.plus"
        case .sync: "arrow.triangle.2.circlepath"
        case .compare: "rectangle.split.2x1"
        case .export: "square.and.arrow.up"
        case .bedside: "bed.double"
        case .find: "magnifyingglass"
        case .today: "calendar"
        case .latest: "arrow.right.to.line"
        case .machine: "externaldrive"
        case .window: "macwindow.badge.plus"
        case .help: "questionmark.circle"
        case .customize: "slider.horizontal.3"
        }
    }
    static let defaults = [Self.open, .sync, .compare, .export]
    static let defaultPins = defaults.map(\.rawValue).joined(separator: "|")
}

struct DisplayOptions: View {
    @AppStorage("report.dense") private var dense = false
    @AppStorage("report.left") private var left = false
    @AppStorage("bedside.wide") private var wide = false
    @AppStorage("bedside.sparkline") private var graph = true
    @AppStorage("mac.status") private var status = false
    @Environment(AppLock.self) private var lock

    var body: some View {
        Section("Display") {
            Toggle("Compact layout", isOn: $dense)
            if UIDevice.current.userInterfaceIdiom == .pad {
                Toggle("Left-handed controls", isOn: $left)
                BedsideDashboardOptions(dashboard: $wide, graph: $graph)
            }
            #if targetEnvironment(macCatalyst)
            Toggle("Show readings in menu bar", isOn: $status).disabled(lock.enabled)
            if lock.enabled { Text("OpenSnooze is locked").font(.caption) }
            #endif
        }
    }
}

struct ToolbarOptions: View {
    @AppStorage("workspace.pins") private var pins = WorkTool.defaultPins
    var body: some View {
        Section("Customize toolbar") {
            ForEach(WorkTool.allCases.filter { $0 != .customize }) { tool in
                Toggle(isOn: Binding(get: { pins.components(separatedBy: "|").contains(tool.rawValue) }, set: { enabled in
                    var list = pins.components(separatedBy: "|").filter { !$0.isEmpty && $0 != tool.rawValue }
                    if enabled { list.append(tool.rawValue) }
                    pins = list.joined(separator: "|")
                })) { Label(tool.localizedTitle, systemImage: tool.icon) }
            }
            Button("Restore default layout") { pins = WorkTool.defaultPins }
        }
    }
}

#if targetEnvironment(macCatalyst)
struct MacPreferences: View {
    @Environment(Library.self) private var library
    @State private var tonight = false
    @State private var query = ""
    @State private var section: String? = "Display"
    @State private var night = false
    @State private var bedside = false
    @AppStorage("appearance") private var theme = Theme.system
    @AppStorage("comfortable") private var comfortable = false
    @AppStorage("highContrast") private var contrast = false
    private let sections = ["Display", "Customize toolbar", "Nightly report", "App lock"]
    var body: some View {
        NavigationSplitView {
            List(selection: $section) {
                ForEach(sections.filter { section in
                    let labels = section == "Display" ? ["Appearance", "Compact layout", "High contrast", "Show readings in menu bar", "Comfortable reading"] :
                        section == "Nightly report" ? ["Ready for tonight", "Customize Night", "Customize Bedside"] :
                        section == "Customize toolbar" ? WorkTool.allCases.map(\.rawValue) : []
                    return query.isEmpty || ([section] + labels).contains { $0.localizedLabel.localizedCaseInsensitiveContains(query) }
                }, id: \.self) { name in
                    Text(name.localizedLabel).tag(name)
                }
            }.searchable(text: $query).navigationTitle("Settings")
        } detail: {
            Form {
                switch section {
                case "App lock": AppLockSection()
                case "Customize toolbar": ToolbarOptions()
                case "Nightly report":
                    Button("Ready for tonight") { tonight = true }
                    Button("Customize Night") { night = true }
                    Button("Customize Bedside") { bedside = true }
                default:
                    Picker("Appearance", selection: $theme) {
                        ForEach(Theme.allCases, id: \.self) { Text($0.localizedTitle).tag($0) }
                    }
                    Toggle("Comfortable reading", isOn: $comfortable)
                    Toggle("High contrast", isOn: $contrast)
                    DisplayOptions()
                }
            }.formStyle(.grouped).navigationTitle(section?.localizedLabel ?? "")
        }
        .diagnosticSheet(isPresented: $tonight) {
            NavigationStack {
                Tonight(library: library)
                    .toolbar { Button("Done") { tonight = false } }
            }.onChange(of: library.connection) { if library.connection != nil { tonight = false } }
        }
        .diagnosticSheet(isPresented: $night) { DashboardEditor() }
        .diagnosticSheet(isPresented: $bedside) { BedsideEditor() }
    }
}
#endif

struct WorkspaceBar: View {
    @Binding var sidebar: Bool
    @Binding var selection: Int
    let run: (WorkTool) -> Void
    let allowed: (WorkTool) -> Bool
    @AppStorage("workspace.pins") private var pins = WorkTool.defaultPins
    @AppStorage("report.left") private var left = false
    var body: some View {
        HStack(spacing: 12) {
            Button("Sidebar", systemImage: "sidebar.left") { sidebar.toggle() }
                .help("Sidebar")
            if !sidebar {
                Menu {
                    ForEach(WorkspaceSidebar.tabs.indices, id: \.self) { index in
                        let tab = WorkspaceSidebar.tabs[index]
                        Button(tab.0.localizedLabel, systemImage: tab.1) { selection = index }
                    }
                } label: {
                    if WorkspaceSidebar.tabs.indices.contains(selection) {
                        let tab = WorkspaceSidebar.tabs[selection]
                        Label(tab.0.localizedLabel, systemImage: tab.1).labelStyle(.titleAndIcon)
                    }
                }
            }
            if !left { Spacer() }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    ForEach(pins.components(separatedBy: "|").compactMap(WorkTool.init(rawValue:))) { tool in
                        Button(tool.localizedTitle, systemImage: tool.icon) { run(tool) }
                            .disabled(!allowed(tool)).help(tool.localizedTitle)
                    }
                }.fixedSize()
                EmptyView()
            }
            Menu {
                ForEach(WorkTool.allCases) { tool in
                    Button(tool.localizedTitle, systemImage: tool.icon) { run(tool) }.disabled(!allowed(tool))
                }
            } label: { Label("More", systemImage: "ellipsis.circle") }
            if left { Spacer() }
        }
        .labelStyle(.iconOnly).buttonStyle(.borderless)
        .padding(.horizontal).frame(minHeight: UIDevice.current.userInterfaceIdiom == .mac ? 32 : 46)
        .background(.bar)
    }
}

struct WorkspaceSidebar: View {
    @Binding var selection: Int
    static let tabs = [("Night", "moon.stars"), ("History", "chart.bar"), ("Equipment", "facemask"), ("Settings", "gearshape")]
    var body: some View {
        List(selection: Binding<Int?>(get: { selection }, set: { if let value = $0 { selection = value } })) {
            ForEach(Self.tabs.indices, id: \.self) { index in
                Label(Self.tabs[index].0.localizedLabel, systemImage: Self.tabs[index].1).tag(index)
            }
        }.listStyle(.sidebar).frame(width: 194)
    }
}

struct ResizeHandle: View {
    let value: CGFloat
    let range: ClosedRange<CGFloat>
    var reset: CGFloat
    let change: (CGFloat) -> Void
    @State private var start: CGFloat?
    @State private var hovering = false

    private func move(_ x: CGFloat) { change(min(range.upperBound, max(range.lowerBound, x))) }

    var body: some View {
        Capsule().fill(hovering || start != nil ? Color.lagoon : Color.secondary.opacity(0.42))
            .frame(width: 4, height: 26)
            .frame(width: 16, height: 44).contentShape(Rectangle())
            .onHover { hovering = $0 }
            .gesture(DragGesture(minimumDistance: 2, coordinateSpace: .global)
                .onChanged { drag in
                    if start == nil { start = value }
                    move((start ?? value) + drag.translation.width)
                }.onEnded { _ in start = nil })
            .onTapGesture(count: 2) { move(reset) }
            .accessibilityLabel("Resize")
            .accessibilityAdjustableAction { direction in move(value + (direction == .increment ? 20 : -20)) }
    }
}
