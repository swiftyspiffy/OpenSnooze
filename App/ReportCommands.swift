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
    let open: () -> Void
    let selection: Binding<Int>?
}

private extension FocusedValues {
    @Entry var reportActions: ReportActions?
}

/// Only the focused, unlocked window supplies actions. A welcome window can import
/// before it has a report, but it has no tabs to switch between yet.
struct ReportCommands: Commands {
    @FocusedValue(\.reportActions) private var actions

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("Import from Files") { actions?.open() }
                .keyboardShortcut("o")
                .disabled(actions == nil)
        }
        #if targetEnvironment(macCatalyst)
        CommandGroup(replacing: .appSettings) {
            Button("Settings") { actions?.selection?.wrappedValue = 3 }
                .keyboardShortcut(",")
                .disabled(actions?.selection == nil)
        }
        #endif
        CommandGroup(after: .sidebar) {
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
    let enabled: Bool
    @State private var targeted = false

    static let types: [UTType] = [.json, .commaSeparatedText, .pdf, .zip]

    func body(content: Content) -> some View {
        let actions = ReportActions(open: { library.picking = true },
                                    selection: library.archive == nil ? nil : $selection)
        content
            .focusedSceneValue(\.reportActions, enabled ? actions : nil)
            .onDrop(of: enabled ? Self.types : [], isTargeted: $targeted) { providers in
                guard enabled, providers.count == 1, let item = providers.first,
                      let type = Self.types.first(where: { item.hasItemConformingToTypeIdentifier($0.identifier) })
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
