import SwiftUI
import UniformTypeIdentifiers

extension UIDevice {
    var hasLargeDisplay: Bool { userInterfaceIdiom == .pad || userInterfaceIdiom == .mac }

    var deviceSymbol: String {
        switch userInterfaceIdiom {
        case .mac: "desktopcomputer"
        case .pad: "ipad"
        default: "iphone"
        }
    }
}

private struct ReportActions {
    let run: (WorkTool) -> Void
    let allowed: (WorkTool) -> Bool
    let sidebar: () -> Void
    let preferences: () -> Void
    let selection: Binding<Int>?
}

private extension FocusedValues {
    @Entry var reportActions: ReportActions?
}

/// Only the focused, unlocked window supplies actions. A welcome window can import
/// before it has a report, but it has no tabs to switch between yet.
struct ReportCommands: Commands {
    @FocusedValue(\.reportActions) private var actions

    private func command(_ tool: WorkTool, _ key: KeyEquivalent, _ modifiers: EventModifiers = .command) -> some View {
        Button(tool.localizedTitle) { actions?.run(tool) }
            .keyboardShortcut(key, modifiers: modifiers).disabled(actions?.allowed(tool) != true)
    }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            command(.window, "n")
            command(.open, "o")
            command(.export, "e")
        }
        #if targetEnvironment(macCatalyst)
        CommandGroup(replacing: .appSettings) {
            Button("Settings") { actions?.preferences() }.keyboardShortcut(",").disabled(actions == nil)
        }
        #endif
        CommandGroup(after: .help) { command(.help, "?", [.command, .shift]) }
        CommandMenu("Reports") {
            command(.find, "f")
            command(.today, "t")
            command(.latest, "t", [.command, .shift])
            command(.compare, "c", [.command, .shift])
            command(.sync, "r")
            command(.machine, "m", [.command, .shift])
            command(.bedside, "b")
        }
        CommandGroup(replacing: .sidebar) {
            Button("Sidebar") { actions?.sidebar() }.keyboardShortcut("s", modifiers: [.command, .option])
                .disabled(actions?.selection == nil)
            Section {
                Button("Night") { actions?.selection?.wrappedValue = 0 }.keyboardShortcut("1")
                Button("History") { actions?.selection?.wrappedValue = 1 }.keyboardShortcut("2")
                Button("Equipment") { actions?.selection?.wrappedValue = 2 }.keyboardShortcut("3")
                Button("Settings") { actions?.selection?.wrappedValue = 3 }.keyboardShortcut("4")
            }.disabled(actions?.selection == nil)
        }
    }
}

struct ReportInput: ViewModifier {
    let library: Library
    @Binding var selection: Int
    @Binding var sidebar: Bool
    @Binding var currentDay: String
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.openWindow) private var openWindow
    @Environment(\.supportsMultipleWindows) private var supportsWindows
    @State private var presented: WorkTool?
    @State private var bedside = false
    let enabled: Bool
    @State private var targeted = false

    static let types: [UTType] = [.json, .commaSeparatedText, .pdf, .zip]

    private var night: Night? {
        library.archive?.nights.first { $0.day.iso == currentDay } ?? library.archive?.latestUsable ?? library.archive?.nights.last
    }

    private func allowed(_ tool: WorkTool) -> Bool {
        guard enabled && presented == nil && !bedside else { return false }
        if tool == .open || tool == .help { return true }
        guard let archive = library.archive else { return false }
        switch tool {
        case .today: return archive.nights.contains { $0.day == Day(local: .now, zone: TimeZone(identifier: archive.zone) ?? .current) }
        case .window: return supportsWindows && !archive.isSample
        case .compare: return archive.nights.count > 1
        case .machine: return library.book.machines.count > 1
        case .sync, .bedside: return !archive.isSample
        default: return true
        }
    }

    private func run(_ tool: WorkTool) {
        guard allowed(tool) else { return }
        switch tool {
        case .open: library.picking = true
        case .bedside: bedside = true
        case .sync:
            if library.nearby.enabled { library.nearby.syncNow() }
            library.showingNearby = true
        case .today:
            if let archive = library.archive {
                currentDay = Day(local: .now, zone: TimeZone(identifier: archive.zone) ?? .current).iso
                selection = 0
            }
        case .latest:
            if let day = library.archive?.latestUsable?.day { currentDay = day.iso; selection = 0 }
        case .machine:
            let ids = [nil] + library.book.machines.map { Optional($0.id) }
            let next = ids[((ids.firstIndex(of: library.book.selected) ?? 0) + 1) % ids.count]
            library.change { $0.selected = next }
        case .window:
            if let night { openWindow(id: "night", value: ReportWindow(machine: library.book.selected, day: night.day)) }
        default: presented = tool
        }
    }

    @ViewBuilder private func sheet(_ tool: WorkTool) -> some View {
        if let archive = library.archive, let night, tool == .find {
            NightPicker(title: String(localized: "Choose a night"), nights: archive.nights, selected: night.day) {
                currentDay = $0.day.iso
                selection = 0
            }
        } else if tool == .compare, let archive = library.archive, let night,
                  let other = archive.previousUse(before: night) ?? archive.nights.first(where: { $0.day != night.day }) {
            NightComparison(archive: archive, first: night, second: other)
        } else {
            NavigationStack {
                List {
                    if tool == .export, let archive = library.archive {
                        ExportSection(archive: archive)
                    } else if tool == .help { HelpActions(context: .init(screen: .library)) }
                    else { ToolbarOptions() }
                }
                .navigationTitle(tool.localizedTitle)
                .toolbar { Button("Done") { presented = nil }.keyboardShortcut(.cancelAction) }
            }
        }
    }

    func body(content: Content) -> some View {
        let actions = ReportActions(run: run, allowed: allowed, sidebar: { sidebar.toggle() },
                                    preferences: { openWindow(id: "preferences", value: "settings") },
                                    selection: library.archive == nil ? nil : $selection)
        content
            .safeAreaInset(edge: .top, spacing: 0) {
                if UIDevice.current.hasLargeDisplay && horizontal == .regular && library.archive != nil && !StoreCapture.enabled {
                    WorkspaceBar(sidebar: $sidebar, selection: $selection, run: run, allowed: allowed)
                }
            }
            .diagnosticSheet(item: $presented) { tool in sheet(tool).presentationSizing(.page) }
            .diagnosticCover(isPresented: $bedside) { BedsideView(reader: library.airSense) }
            .focusedSceneValue(\.reportActions, enabled ? actions : nil)
            .onChange(of: allowed(.open) ? library.fileQueue.first : nil, initial: true) { _, url in
                guard let url else { return }
                if url.hasDirectoryPath || (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                    library.cardURL = url
                    library.connection = .card
                    library.fileQueue.removeFirst()
                } else {
                    Task {
                        guard library.fileQueue.first == url, !library.reading else { return }
                        library.fileQueue.removeFirst()
                        await library.read(url)
                    }
                }
            }
            .onDrop(of: allowed(.open) ? Self.types + [.folder, .image] : [], isTargeted: $targeted) { providers in
                guard allowed(.open), let item = providers.first else { return false }
                if providers.count <= 30, providers.allSatisfy({ $0.hasItemConformingToTypeIdentifier(UTType.image.identifier) }) {
                    library.screenshotDrop = providers
                    library.connection = .airMini
                    return true
                }
                guard providers.count == 1 else { return false }
                if item.hasItemConformingToTypeIdentifier(UTType.folder.identifier) {
                    library.cardDrop = item
                    library.connection = .card
                    return true
                }
                guard let type = Self.types.first(where: { item.hasItemConformingToTypeIdentifier($0.identifier) })
                else { return false }
                Task { await library.read(item, type: type) }
                return true
            }
            .overlay {
                if targeted && enabled {
                    RoundedRectangle(cornerRadius: 22)
                        .fill(Color.lagoon.opacity(0.12))
                        .strokeBorder(Color.lagoon, style: StrokeStyle(lineWidth: 3, dash: [9, 6]))
                        .padding(8)
                        .overlay {
                            Label("Import from Files", systemImage: "doc.badge.plus")
                                .font(.headline).padding().background(.regularMaterial, in: .capsule)
                        }
                        .allowsHitTesting(false)
                }
            }
    }
}
