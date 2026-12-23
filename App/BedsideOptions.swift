import SwiftUI

private struct BedsidePalette: View {
    @Binding var color: Int
    private static let colors = [
        (String(localized: "Mint"), 0x89F0DC), (String(localized: "Ice"), 0x92DEFF), (String(localized: "Lilac"), 0xC2B3FF), (String(localized: "Rose"), 0xFFADCF),
        (String(localized: "Coral"), 0xFF837D), (String(localized: "Peach"), 0xFFAB76), (String(localized: "Honey"), 0xFFD6A3), (String(localized: "White"), 0xFFFFFF)
    ]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 4) {
            ForEach(Self.colors, id: \.1) { name, rgb in
                Button { color = rgb } label: {
                    RoundedRectangle(cornerRadius: 14).fill(Color(bedside: rgb))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(.gray.opacity(0.35)))
                        .overlay {
                            if color == rgb { Image(systemName: "checkmark").font(.headline).foregroundStyle(.black) }
                        }
                        .frame(height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(name)
                .accessibilityAddTraits(color == rgb ? .isSelected : [])
            }
        }
    }
}

struct BedsideStyleOptions: View {
    @Binding var screen: BedsideScreen
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        Section("Background") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: type.isAccessibilitySize ? 1 : 2), spacing: 10) {
                ForEach(BedsideScreen.Sky.allCases, id: \.self) { sky in
                    Button { screen.sky = sky } label: {
                        HStack {
                            Text(sky.localizedTitle).font(.callout.bold())
                            Spacer(minLength: 2)
                            if screen.sky == sky { Image(systemName: "checkmark.circle.fill") }
                        }
                        .padding(12).frame(minHeight: 62).foregroundStyle(.white)
                        .background { BedsideSky(sky: sky) }
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay {
                            if screen.sky == sky {
                                RoundedRectangle(cornerRadius: 14).strokeBorder(Color(bedside: screen.tint), lineWidth: 2)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(screen.sky == sky ? .isSelected : [])
                }
            }
        }
        Section("Main color") { BedsidePalette(color: $screen.tint) }
        if screen.contains(.clock) || screen.contains(.elapsed) || screen.contains(.moon) {
            Section {
                if screen.contains(.clock) {
                    Picker("Clock style", selection: $screen.dial) {
                        ForEach(BedsideScreen.Dial.allCases, id: \.self) { Text($0.localizedTitle).tag($0) }
                    }
                }
                Toggle("Fade controls after 8 seconds", isOn: Binding(get: { screen.fadeControls ?? true }, set: { screen.fadeControls = $0 }))
                Text("Tap anywhere to show controls during therapy.").font(.footnote).foregroundStyle(Color.detailText)
                if screen.sky != .black {
                    Toggle("Sky changes through the night", isOn: Binding(get: { screen.livingSky ?? true }, set: { screen.livingSky = $0 }))
                }
                if screen.contains(.elapsed) { Toggle("Show seconds on the timer", isOn: $screen.seconds) }
                if screen.contains(.moon) { Toggle("Gentle moon motion", isOn: $screen.motion) }
            } footer: {
                Text("Tap the screen name above to switch designs or make your own copy.")
            }
        }
    }
}

struct BedsideLayoutOptions: View {
    @Binding var screen: BedsideScreen
    @State private var expanded: BedsideScreen.Kind?

    var body: some View {
        Section {
            Picker("Vertical position", selection: $screen.position) {
                ForEach(BedsideScreen.Position.allCases, id: \.self) { Text($0.localizedTitle).tag($0) }
            }
        } footer: {
            Text("Drag to rearrange. Tap an item to change its size, position or color.")
        }
        Section("On screen") {
            ForEach($screen.items) { $item in
                let kind = item.kind
                VStack(spacing: 10) {
                    Button {
                        expanded = expanded == kind ? nil : kind
                    } label: {
                        HStack {
                            Label(kind.localizedTitle, systemImage: kind.symbol)
                            Spacer(minLength: 4)
                            if let color = item.color {
                                Circle().fill(Color(bedside: color)).frame(width: 16, height: 16)
                                    .overlay(Circle().stroke(.secondary))
                            }
                            Image(systemName: expanded == kind ? "chevron.up" : "chevron.down")
                                .font(.footnote.bold()).foregroundStyle(Color.detailText)
                        }.frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(expanded == kind ? String(localized: "Expanded") : String(localized: "Collapsed"))
                    if expanded == kind {
                        options(for: $item)
                    }
                }
            }
            .onMove { from, to in screen.items.move(fromOffsets: from, toOffset: to) }
        }
        let hidden = BedsideScreen.Kind.allCases.filter { !screen.contains($0) }
        if !hidden.isEmpty {
            Section("Add to screen") {
                ForEach(hidden) { kind in
                    Button {
                        screen.show(kind)
                        expanded = kind
                    } label: {
                        Label(kind.localizedTitle, systemImage: "plus.circle.fill").frame(minHeight: 44)
                    }
                }
            }
        }
    }

    @ViewBuilder private func options(for binding: Binding<BedsideScreen.Item>) -> some View {
        let kind = binding.wrappedValue.kind
        HStack {
            Button("Move up", systemImage: "arrow.up") { screen.move(kind, up: true) }
                .disabled(screen.items.first?.kind == kind)
            Spacer()
            Button("Move down", systemImage: "arrow.down") { screen.move(kind, up: false) }
                .disabled(screen.items.last?.kind == kind)
        }.buttonStyle(.borderless).frame(minHeight: 44)
        LabeledContent("Size") {
            Picker("Size", selection: binding.size) {
                ForEach(BedsideScreen.Size.allCases, id: \.self) { Text($0.localizedTitle).tag($0) }
            }.labelsHidden().pickerStyle(.menu)
        }
        LabeledContent("Alignment") {
            Picker("Alignment", selection: binding.side) {
                ForEach(BedsideScreen.Side.allCases, id: \.self) { Text($0.localizedTitle).tag($0) }
            }.labelsHidden().pickerStyle(.menu)
        }
        Toggle("Use main color", isOn: Binding(get: { binding.wrappedValue.color == nil },
            set: { binding.wrappedValue.color = $0 ? nil : screen.tint }))
        if binding.wrappedValue.color != nil {
            BedsidePalette(color: Binding(get: { binding.wrappedValue.color ?? screen.tint },
                                         set: { binding.wrappedValue.color = $0 }))
        }
        if screen.canHide(kind) {
            Button("Hide \(kind.localizedTitle)", systemImage: "eye.slash") {
                expanded = nil
                screen.hide(kind)
            }.frame(minHeight: 44).buttonStyle(.borderless)
        } else {
            Text("Keep either the clock or therapy time visible.").font(.footnote).foregroundStyle(Color.detailText)
        }
    }
}
