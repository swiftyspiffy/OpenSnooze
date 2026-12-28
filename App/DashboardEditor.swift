import SwiftUI

extension NightCard {
    var title: String {
        switch self {
        case .score: String(localized: "Score & therapy time")
        case .usage: String(localized: "Usage")
        case .seal: String(localized: "Mask seal & leak")
        case .events: String(localized: "Events per hour")
        case .mask: String(localized: "Mask on/off")
        case .signals: String(localized: "Overnight graphs")
        case .timeline: String(localized: "Session timeline")
        case .details: String(localized: "Night details")
        case .sleep: String(localized: "Sleep stages")
        case .milestones: String(localized: "Milestones")
        }
    }

    var symbol: String {
        switch self {
        case .score: "moon.stars.fill"
        case .usage: "clock.fill"
        case .seal: "wind"
        case .events: "waveform.path.ecg"
        case .mask: "facemask.fill"
        case .signals: "chart.xyaxis.line"
        case .timeline: "timeline.selection"
        case .details: "list.bullet.rectangle"
        case .sleep: "bed.double.fill"
        case .milestones: "medal.fill"
        }
    }
}

struct DashboardEditor: View {
    @AppStorage(DashboardLayout.key) private var stored = Data()
    @Environment(\.dismiss) private var dismiss
    @State private var layout = DashboardLayout()
    @AppStorage("dashboard.previous") private var previous = Data()
    @State private var restore = Data()

    private func supported(_ card: NightCard) -> Bool { card != .sleep || SleepLink.available }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Drag to rearrange. Tap a card to pin it to the top or hide it. Some cards only appear when data is available.")
                        .font(.callout).foregroundStyle(Color.detailText)
                }
                Section {
                    if layout != .essentials {
                        Button("Just the numbers", systemImage: "rectangle.grid.1x2") {
                            if restore.isEmpty { restore = (try? JSONEncoder().encode(layout)) ?? Data() }
                            layout = .essentials
                        }
                    }
                    if !restore.isEmpty {
                        Button("Restore my layout", systemImage: "arrow.uturn.backward") {
                            layout = DashboardLayout.load(restore)
                            restore = Data()
                        }
                    }
                } footer: { Text("Show usage, events and leak. Your milestones stay in History.") }
                let visible = layout.visible.filter(supported)
                let pinned = visible.filter { layout.pinned.contains($0) }
                let others = visible.filter { !layout.pinned.contains($0) }
                if !pinned.isEmpty { cards(String(localized: "Pinned"), items: pinned) }
                if !others.isEmpty { cards(String(localized: "Nightly report"), items: others) }
                let hidden = layout.order.filter { layout.hidden.contains($0) && supported($0) }
                if !hidden.isEmpty {
                    Section("Hidden") {
                        ForEach(hidden) { item in
                            Button { layout.hidden.remove(item) } label: {
                                Label("Show \(item.title)", systemImage: "plus.circle.fill").frame(minHeight: 44)
                            }
                        }
                    }
                }
                Button("Restore default layout") { layout = DashboardLayout() }
            }
            .environment(\.editMode, .constant(.active))
            .fitVerticalScroll()
            .navigationTitle("Customize Night").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        if let data = try? JSONEncoder().encode(layout) { stored = data; previous = restore }
                        dismiss()
                    }
                }
            }
        }
        .onAppear { layout = DashboardLayout.load(stored); restore = previous }
    }

    private func cards(_ title: String, items: [NightCard]) -> some View {
        Section(title) {
            ForEach(items) { card in
                Menu {
                    if layout.pinned.contains(card) {
                        Button("Unpin", systemImage: "pin.slash") { layout.pinned.remove(card) }
                    } else {
                        Button("Pin to top", systemImage: "pin") { layout.pin(card) }
                    }
                    Button("Hide", systemImage: "eye.slash") { layout.hide(card) }
                        .disabled(!layout.canHide(card))
                } label: {
                    HStack {
                        Label(card.title, systemImage: card.symbol)
                        Spacer()
                        Image(systemName: "ellipsis.circle")
                    }.frame(minHeight: 44).contentShape(Rectangle())
                }
            }
            .onMove { indices, target in
                var moved = items
                moved.move(fromOffsets: indices, toOffset: target)
                var replacements = moved.makeIterator()
                layout.order = layout.order.map { items.contains($0) ? replacements.next() ?? $0 : $0 }
            }
        }
    }
}
