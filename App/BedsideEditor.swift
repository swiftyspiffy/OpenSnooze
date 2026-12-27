import SwiftUI

struct BedsideEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var type
    @AppStorage(BedsideScreens.key) private var stored = Data()
    @State private var library = BedsideScreens.load(UserDefaults.standard.data(forKey: BedsideScreens.key) ?? Data())
    @AppStorage(BedsideLaunch.key) private var autoBedside = true
    @State private var pendingAutoBedside: Bool?
    @AppStorage("bedside.wide") private var wide = false
    @AppStorage("bedside.sparkline") private var graph = true
    @State private var pendingWide: Bool?
    @State private var pendingGraph: Bool?
    @State private var tab = Tab.style
    @State private var previewing = false
    @State private var renaming = false
    @State private var removing = false
    @State private var name = ""

    private enum Tab: String, CaseIterable {
        case style = "Style", layout = "Layout", readings = "Readings"
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var duplicateName: Bool {
        library.screens.contains { $0.id != library.selected && $0.name.localizedCaseInsensitiveCompare(trimmed) == .orderedSame }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let size = proxy.size
                let beside = size.width >= 740 || (size.width > size.height && size.width >= 530)
                let layout = beside ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                layout {
                    preview(size: size)
                        .frame(width: beside ? min(size.width * 0.46, size.width - 312) : nil,
                               height: beside ? nil : min(350, size.height * (type.isAccessibilitySize ? 0.23 : 0.36)))
                    VStack(spacing: 0) {
                        tabs.padding(.horizontal, 16).padding(.vertical, 10)
                        List {
                            switch tab {
                            case .style:
                                Section {
                                    Toggle("Open Bedside when therapy starts", isOn: Binding(
                                        get: { pendingAutoBedside ?? autoBedside },
                                        set: { pendingAutoBedside = $0 }
                                    ))
                                }
                                if UIDevice.current.userInterfaceIdiom == .pad {
                                    Section {
                                        BedsideDashboardOptions(
                                            dashboard: Binding(get: { pendingWide ?? wide }, set: { pendingWide = $0 }),
                                            graph: Binding(get: { pendingGraph ?? graph }, set: { pendingGraph = $0 }))
                                    }
                                }
                                BedsideStyleOptions(screen: $library.current)
                            case .layout: BedsideLayoutOptions(screen: $library.current)
                            case .readings: readingOptions
                            }
                        }
                        .environment(\.editMode, .constant(tab == .layout ? .active : .inactive))
                        .fitVerticalScroll(top: 4)
                        .id(library.selected)
                    }.frame(maxWidth: 720)
                }.frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Customize Bedside").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .principal) { screenMenu }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let data = try? JSONEncoder().encode(library) else { return }
                        stored = data
                        if let pendingAutoBedside { autoBedside = pendingAutoBedside }
                        if let pendingWide { wide = pendingWide }
                        if let pendingGraph { graph = pendingGraph }
                        dismiss()
                    }
                }
            }
            .alert("Name this screen", isPresented: $renaming) {
                TextField("Screen name", text: $name)
                Button("Cancel", role: .cancel) {}
                Button("Rename") { library.current.name = trimmed }.disabled(trimmed.isEmpty || duplicateName)
            } message: { Text(duplicateName ? String(localized: "You already have a screen with this name.") : String(localized: "Choose a name you’ll recognize at bedtime.")) }
            .confirmationDialog("Remove \(library.current.name)?", isPresented: $removing, titleVisibility: .visible) {
                Button("Remove screen", role: .destructive) { library.removeCurrent() }
            }
            .diagnosticCover(isPresented: $previewing) {
                VStack(spacing: 4) {
                    HStack {
                        Label("Sample preview", systemImage: "eye").font(.headline)
                        Spacer()
                        Button("Done") { previewing = false }.buttonStyle(.bordered).controlSize(.large)
                    }.padding(.horizontal)
                    BedsideFace(screen: library.current, snapshot: Self.example)
                    Text("Sample data").font(.callout.bold()).frame(minHeight: 44)
                }
                .padding(.vertical, 8)
                .background { BedsideSky(sky: library.current.sky, living: library.current.livingSky ?? true).ignoresSafeArea() }
                .preferredColorScheme(.dark)
            }
        }
    }

    private var screenMenu: some View {
        Menu {
            Picker("Choose a screen", selection: $library.selected) {
                ForEach(library.screens) { Text($0.name).tag($0.id) }
            }
            Section {
                Menu("New screen", systemImage: "plus") {
                    ForEach(BedsideScreen.Style.allCases, id: \.self) { style in
                        Button(style.localizedTitle) { library.add(BedsideScreen(style: style)) }
                    }
                }
                Button("Duplicate", systemImage: "square.on.square") { library.add(library.current) }
                Button("Rename", systemImage: "pencil") { name = library.current.name; renaming = true }
                Button("Restore \(library.current.style.localizedTitle) design", systemImage: "arrow.counterclockwise") {
                    library.resetCurrent()
                }
                Button("Remove screen", systemImage: "trash", role: .destructive) { removing = true }
                    .disabled(library.screens.count == 1)
            }
        } label: {
            HStack(spacing: 5) {
                Text(library.current.name).font(.headline).lineLimit(1)
                Image(systemName: "chevron.down.circle.fill").imageScale(.small)
            }.frame(minHeight: 44)
        }
        .accessibilityHint("Choose, add or rename a Bedside screen.")
    }

    @ViewBuilder private var tabs: some View {
        let picker = Picker("Customize", selection: $tab) {
            ForEach(Tab.allCases, id: \.self) { Text($0.localizedTitle).tag($0) }
        }
        if type.isAccessibilitySize { picker.pickerStyle(.menu) }
        else { picker.pickerStyle(.segmented) }
    }

    private func preview(size: CGSize) -> some View {
        Button { previewing = true } label: {
            ZStack {
                BedsideSky(sky: library.current.sky, living: library.current.livingSky ?? true)
                GeometryReader { proxy in
                    let face = CGSize(width: size.width, height: max(180, size.height - 70))
                    let scale = min(max(1, proxy.size.width - 88) / max(1, face.width), proxy.size.height / face.height)
                    BedsideFace(screen: library.current, snapshot: Self.example, animate: false)
                        .frame(width: face.width, height: face.height)
                        .allowsHitTesting(false)
                        .scaleEffect(scale)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                }.padding(6)
                VStack {
                    Spacer()
                    HStack {
                        Text("Sample").font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 5)
                            .background(.black.opacity(0.6), in: Capsule())
                        Spacer()
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .padding(10).background(.black.opacity(0.6), in: Circle())
                    }
                }.padding(10).foregroundStyle(.white).dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("See full screen preview with sample data")
        .overlay {
            if library.screens.count > 1 {
                HStack {
                    stepButton(forward: false)
                    Spacer()
                    stepButton(forward: true)
                }.padding(.horizontal, 4)
            }
        }
        .padding(.horizontal, 16).padding(.top, 6)
    }

    private func stepButton(forward: Bool) -> some View {
        Button { library.step(forward: forward) } label: {
            Image(systemName: forward ? "chevron.right" : "chevron.left")
                .font(.body.bold()).frame(width: 44, height: 44)
                .background(.black.opacity(0.52), in: Circle())
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(forward ? String(localized: "Next screen") : String(localized: "Previous screen"))
        .accessibilityValue(library.current.name)
    }

    // Examples stay inside the editor. No Bluetooth access or live-reading opt-in.
    private static let example: BedsideSnapshot = {
        let date = Calendar.current.date(bySettingHour: 6, minute: 8, second: 0, of: .now) ?? .now
        let sample = LiveReadings([["MaskPressure-100hz": [8.4], "Leak-50hz": [0.08], "RespiratoryRate": [13.0],
                                    "TidalVolume": [0.48], "MinuteVentilation": [6.2]]], now: date)
        return BedsideSnapshot(now: date, clock: SessionClock(since: date.addingTimeInterval(-22958)),
                               status: String(localized: "Therapy in progress"), warning: false, sample: sample)
    }()

    private var readingOptions: some View {
        Section {
            let visible = library.current.contains(.readings)
            Toggle("Show live readings", isOn: Binding(get: { library.current.contains(.readings) }, set: { show in
                if show { library.current.show(.readings) } else { library.current.hide(.readings) }
            }))
            if visible {
                ForEach(BedsideScreen.Metric.allCases) { metric in
                    let selected = library.current.metrics.contains(metric)
                    Button { library.current.toggleMetric(metric) } label: {
                        HStack {
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            Text(metric.localizedTitle).foregroundStyle(.primary)
                            Spacer()
                            Text(metric.unit).foregroundStyle(Color.detailText).font(.callout)
                        }.contentShape(Rectangle()).frame(minHeight: 44)
                    }
                    .disabled(selected && library.current.metrics.count == 1)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        } footer: {
            Text("Enable Live readings in Connection & activity.")
        }
    }
}
