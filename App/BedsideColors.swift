import SwiftUI

private struct BedsideSwatches: View {
    static let presets = [
        (String(localized: "Mint"), 0x89F0DC), (String(localized: "Ice"), 0x92DEFF),
        (String(localized: "Lilac"), 0xC2B3FF), (String(localized: "Rose"), 0xFFADCF),
        (String(localized: "Honey"), 0xFFD6A3), (String(localized: "White"), 0xFFFFFF),
        ("#36D99C", 0x36D99C), ("#479FFF", 0x479FFF), ("#936AFF", 0x936AFF),
        ("#FF384E", 0xFF384E), (String(localized: "Coral"), 0xFF837D), (String(localized: "Peach"), 0xFFAB76)
    ]
    static func name(_ rgb: Int) -> String {
        presets.first { $0.1 == rgb }?.0 ?? BedsideColorInput.code(rgb)
    }

    let colors: [Int]
    let selected: Int
    let choose: (Int) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 4)], spacing: 6) {
            ForEach(colors, id: \.self) { rgb in
                Button { choose(rgb) } label: {
                    Circle().fill(Color(bedside: rgb))
                        .overlay(Circle().strokeBorder(.gray.opacity(0.32)))
                        .frame(width: 36, height: 36)
                        .overlay {
                            if selected == rgb {
                                Circle().stroke(.primary, lineWidth: 2).padding(-3)
                                Image(systemName: "checkmark").font(.headline.bold())
                                    .foregroundStyle(BedsideColorInput.needsLightInk(rgb) ? Color.white : .black)
                            }
                        }
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Self.name(rgb))
                .accessibilityAddTraits(selected == rgb ? .isSelected : [])
            }
        }
    }
}

struct BedsidePalette: View {
    @Binding var screen: BedsideScreen
    @State private var editing: Action?
    @State private var resetting = false
    @Environment(\.dynamicTypeSize) private var type

    private enum Action: Identifiable {
        case add, edit
        var id: Self { self }
    }

    var body: some View {
        let colors = screen.colors
        VStack(spacing: 10) {
            BedsideSwatches(colors: colors, selected: screen.tint) { screen.selectColor($0) }
            Divider()
            let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                Button("Edit color", systemImage: "slider.horizontal.3") { editing = .edit }
                    .accessibilityValue(BedsideSwatches.name(screen.tint))
                Spacer(minLength: 0)
                Button("Add color", systemImage: "plus") { editing = .add }
                Menu {
                    Button("Move left", systemImage: "arrow.left") { screen.moveColor(forward: false) }
                        .disabled(colors.first == screen.tint)
                    Button("Move right", systemImage: "arrow.right") { screen.moveColor(forward: true) }
                        .disabled(colors.last == screen.tint)
                    Divider()
                    Button("Reset colors", systemImage: "arrow.counterclockwise") { resetting = true }
                    Button("Remove color", systemImage: "trash", role: .destructive) { screen.removeColor() }
                        .disabled(colors.count == 1)
                } label: {
                    Image(systemName: "ellipsis.circle").font(.title3).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Color options")
            }
            .font(.subheadline.weight(.semibold)).buttonStyle(.borderless)
        }
        .confirmationDialog("Reset colors?", isPresented: $resetting, titleVisibility: .visible) {
            Button("Reset colors", role: .destructive) { screen.resetColors() }
        }
        .sheet(item: $editing) { action in
            let adding = action == .add
            let firstUnused = BedsideSwatches.presets.first { !colors.contains($0.1) }?.1
            BedsideColorEditor(initial: adding ? firstUnused ?? 0xFFC857 : screen.tint, sky: screen.sky,
                               adding: adding, excluded: colors.filter { adding || $0 != screen.tint }) { rgb in
                screen.saveColor(rgb, adding: adding)
            }
        }
    }
}

struct BedsideItemColor: View {
    let screen: BedsideScreen
    @Binding var color: Int
    @State private var editing = false

    var body: some View {
        let colors = screen.colors
        BedsideSwatches(colors: colors.contains(color) ? colors : colors + [color], selected: color) { color = $0 }
        Button("Edit color", systemImage: "slider.horizontal.3") { editing = true }
            .buttonStyle(.borderless).frame(minHeight: 44)
            .sheet(isPresented: $editing) {
                BedsideColorEditor(initial: color, sky: screen.sky, adding: false, excluded: []) { color = $0 }
            }
    }
}

// Keep the hue independent of the stored RGB, even along the gray and black edges.
private struct Spectrum {
    var hue: CGFloat = 0
    var saturation: CGFloat = 0
    var brightness: CGFloat = 0

    init(_ rgb: Int) {
        UIColor(Color(bedside: rgb)).getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: nil)
    }

    var rgb: Int {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0
        UIColor(hue: hue, saturation: saturation, brightness: brightness, alpha: 1)
            .getRed(&red, green: &green, blue: &blue, alpha: nil)
        return [red, green, blue].reduce(0) { ($0 << 8) | Int(($1 * 255).rounded()) }
    }
}

private struct BedsideColorEditor: View {
    let sky: BedsideScreen.Sky
    let adding: Bool
    let excluded: [Int]
    let save: (Int) -> Void
    @State private var input: BedsideColorInput
    @State private var spectrum: Spectrum
    @State private var advanced = false
    @FocusState private var field: Int?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var type

    init(initial: Int, sky: BedsideScreen.Sky, adding: Bool, excluded: [Int], save: @escaping (Int) -> Void) {
        self.sky = sky
        self.adding = adding
        self.excluded = excluded
        self.save = save
        _input = State(initialValue: BedsideColorInput(initial))
        _spectrum = State(initialValue: Spectrum(initial))
    }

    private var duplicate: Bool { excluded.contains(input.rgb) }
    private var color: Color { Color(bedside: input.rgb) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    preview
                    Picker("Color options", selection: $advanced) {
                        Text("Spectrum").tag(false)
                        Text("Advanced").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: advanced) { field = nil }
                    VStack(spacing: 12) {
                        if advanced {
                            exactValues
                        } else {
                            shadePicker
                            huePicker
                            BedsideSwatches(colors: BedsideSwatches.presets.map(\.1), selected: input.rgb) { rgb in
                                input = BedsideColorInput(rgb)
                                spectrum = Spectrum(rgb)
                            }
                        }
                    }
                    .padding(16)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
                    if !input.valid {
                        Label("Use #RRGGBB or RGB values from 0 to 255.", systemImage: "exclamationmark.circle")
                            .font(.footnote).foregroundStyle(.red)
                    } else if duplicate {
                        Label("This color is already in your palette.", systemImage: "info.circle")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else if BedsideColorInput.needsLightInk(input.rgb) {
                        Label("Low contrast on dark backgrounds", systemImage: "circle.lefthalf.filled")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: 500).padding(.horizontal, 20).padding(.vertical, 12)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(adding ? String(localized: "Add color") : String(localized: "Edit color"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { save(input.rgb); dismiss() }.disabled(!input.valid || duplicate)
                }
                if field != 3 {
                    ToolbarItemGroup(placement: .keyboard) {
                        Button("Done") { field = nil }
                        Spacer()
                    }
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var preview: some View {
        VStack(spacing: 8) {
            Text(Date.now, style: .time)
                .font(.system(size: field == nil ? 56 : 32, weight: .semibold, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                .foregroundStyle(color)
            if !advanced {
                HStack(spacing: 8) {
                    Circle().fill(color).overlay(Circle().stroke(.white.opacity(0.4))).frame(width: 14, height: 14)
                    Text(verbatim: BedsideColorInput.code(input.rgb)).font(.subheadline.monospaced().bold())
                }
                .foregroundStyle(.white).padding(.horizontal, 12).padding(.vertical, 6)
                .background(.black.opacity(0.45), in: .capsule)
            }
        }
        .padding(16).frame(maxWidth: .infinity)
        .background { BedsideSky(sky: sky) }
        .clipShape(.rect(cornerRadius: 24))
        .accessibilityElement(children: .combine)
    }

    private func update(_ key: WritableKeyPath<Spectrum, CGFloat>, to value: CGFloat) {
        field = nil
        if key == \.hue {
            if spectrum.saturation == 0 { spectrum.saturation = 0.6 }
            if spectrum.brightness == 0 { spectrum.brightness = 1 }
        }
        spectrum[keyPath: key] = min(1, max(0, value))
        input = BedsideColorInput(spectrum.rgb)
    }

    private func thumb(_ color: Color) -> some View {
        Circle().fill(color).overlay(Circle().stroke(.white, lineWidth: 3))
            .frame(width: 23, height: 23).shadow(color: .black.opacity(0.5), radius: 2, y: 1)
            .allowsHitTesting(false)
    }

    private func slider(_ key: WritableKeyPath<Spectrum, CGFloat>, _ title: LocalizedStringKey) -> some View {
        Slider(value: Binding(get: { spectrum[keyPath: key] }, set: { update(key, to: $0) })) { Text(title) }
    }

    private var shadePicker: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let tone = Color(hue: spectrum.hue, saturation: 1, brightness: 1)
            LinearGradient(colors: [.white, tone], startPoint: .leading, endPoint: .trailing)
                .overlay(LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom))
                .clipShape(.rect(cornerRadius: 16))
                .overlay {
                    thumb(color).position(x: 12 + (size.width - 24) * spectrum.saturation,
                                          y: 12 + (size.height - 24) * (1 - spectrum.brightness))
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    spectrum.saturation = min(1, max(0, (drag.location.x - 12) / (size.width - 24)))
                    update(\.brightness, to: 1 - (drag.location.y - 12) / (size.height - 24))
                })
        }
        .frame(height: 155)
        .accessibilityRepresentation {
            slider(\.saturation, "Saturation")
            slider(\.brightness, "Brightness")
        }
    }

    private var huePicker: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let rainbow = (0...6).map { Color(hue: Double($0) / 6, saturation: 1, brightness: 1) }
            LinearGradient(colors: rainbow, startPoint: .leading, endPoint: .trailing)
                .frame(height: 20).clipShape(.capsule)
                .frame(height: 44)
                .overlay {
                    thumb(Color(hue: spectrum.hue, saturation: 1, brightness: 1))
                        .position(x: 12 + (width - 24) * spectrum.hue, y: 22)
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    update(\.hue, to: (drag.location.x - 12) / (width - 24))
                })
        }
        .frame(height: 44)
        .accessibilityRepresentation { slider(\.hue, "Hue") }
    }

    private var exactValues: some View {
        VStack(alignment: .leading, spacing: 12) {
            LabeledContent("Hex") {
                TextField("#RRGGBB", text: Binding(get: { input.hex }, set: { text in
                    input.setHex(text)
                    if input.valid { spectrum = Spectrum(input.rgb) }
                }))
                .font(.body.monospaced()).multilineTextAlignment(.trailing)
                .accessibilityLabel("Hex")
                .focused($field, equals: 3)
                .keyboardType(.asciiCapable).textInputAutocapitalization(.characters).autocorrectionDisabled()
                .submitLabel(.done).onSubmit { field = nil }
            }
            Divider()
            channel(0, title: String(localized: "Red"), tint: .red)
            channel(1, title: String(localized: "Green"), tint: .green)
            channel(2, title: String(localized: "Blue"), tint: .blue)
        }
        .textFieldStyle(.roundedBorder)
    }

    private func channel(_ index: Int, title: String, tint: Color) -> some View {
        let value = Binding(get: { input.channels[index] }, set: { text in
            input.setChannel(index, to: text)
            if input.valid { spectrum = Spectrum(input.rgb) }
        })
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text(title).font(.subheadline.weight(.medium))
                .frame(minWidth: 50, alignment: .leading)
            Slider(value: Binding(get: { Double((input.rgb >> (16 - index * 8)) & 255) }, set: { number in
                value.wrappedValue = String(Int(number.rounded()))
            }), in: 0...255, step: 1) { Text(title) }
                .labelsHidden().tint(tint)
            TextField("0–255", text: value)
                .keyboardType(.asciiCapableNumberPad).focused($field, equals: index)
                .font(.body.monospacedDigit()).multilineTextAlignment(.trailing)
                .frame(width: type.isAccessibilitySize ? nil : 64)
                .accessibilityLabel(title)
        }
    }
}
