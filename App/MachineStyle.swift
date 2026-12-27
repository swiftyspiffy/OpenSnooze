import SwiftUI

extension MachineProfile {
    static let palettes: [(String, Color)] = [
        (String(localized: "Lagoon"), .lagoon), (String(localized: "Ocean"), .blue), (String(localized: "Iris"), .indigo), (String(localized: "Plum"), .purple), (String(localized: "Rose"), .pink), (String(localized: "Forest"), .green)
    ]
    static let emblems = [(String(localized: "Machine"), "facemask.fill"), (String(localized: "Home"), "house.fill"), (String(localized: "Travel"), "airplane"),
                          (String(localized: "Bed"), "bed.double.fill"), (String(localized: "Moon"), "moon.stars.fill"), (String(localized: "Star"), "star.fill")]
    var tint: Color {
        if let color = Self.palettes.first(where: { $0.0 == tintName })?.1 { return color }
        return modelType == "transcend_micro" || modelType == "airmini" ? .indigo : .lagoon
    }
    var symbol: String {
        emblem ?? (modelType == "transcend_micro" || modelType == "airmini" ? "airplane" : "house.fill")
    }
}

struct MachineBadge: View {
    let machine: MachineProfile
    var body: some View {
        Label {
            Text(machine.name).fontWeight(.semibold)
        } icon: {
            Image(systemName: machine.symbol).foregroundStyle(machine.tint)
        }
        .labelStyle(.titleAndIcon)
    }
}

struct MachineStyleEditor: View {
    let library: Library
    @State var draft: MachineProfile
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                VStack(spacing: 12) {
                    MachineArt(model: draft.modelType).frame(width: 148, height: 94)
                    MachineBadge(machine: draft).font(.title3)
                }.frame(maxWidth: .infinity).padding(.vertical, 12)
                    .listRowBackground(draft.tint.opacity(0.12))
                Section("Nickname") { TextField("Machine name", text: $draft.name) }
                Section("Picture") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
                        ForEach(MachineProfile.emblems, id: \.0) { name, icon in
                            Button { draft.emblem = icon } label: {
                                VStack {
                                    Image(systemName: icon).font(.title2).foregroundStyle(draft.tint)
                                    Text(name).font(.callout).foregroundStyle(.primary)
                                }.frame(maxWidth: .infinity, minHeight: 72)
                                    .background(draft.tint.opacity(0.08), in: .rect(cornerRadius: 14))
                                    .overlay { if draft.symbol == icon { RoundedRectangle(cornerRadius: 14).stroke(draft.tint, lineWidth: 3) } }
                            }.buttonStyle(.plain).accessibilityAddTraits(draft.symbol == icon ? .isSelected : [])
                        }
                    }
                }
                Section("Color on this device") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 48))]) {
                        ForEach(MachineProfile.palettes, id: \.0) { name, color in
                            Button { draft.tintName = name } label: {
                                Circle().fill(color).frame(width: 44, height: 44)
                                    .overlay {
                                        if draft.tint == color {
                                            Image(systemName: "checkmark").bold().foregroundStyle(.primary).padding(4).background(.background, in: Circle())
                                        }
                                    }
                            }.buttonStyle(.plain).accessibilityLabel(name).accessibilityAddTraits(draft.tint == color ? .isSelected : [])
                        }
                    }
                }
            }
            .navigationTitle("Personalize machine").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        library.change { $0.customize(draft.id, name: draft.name, emblem: draft.symbol,
                                                       tint: MachineProfile.palettes.first { $0.1 == draft.tint }?.0 ?? String(localized: "Lagoon")) }
                        dismiss()
                    }.disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

extension MachineLibrary {
    func profile(for night: Night) -> MachineProfile? {
        if machines.count == 1 { return machines.first }
        if let selected { return machines.first { $0.id == selected } }
        guard let origin = night.origin else { return nil }
        let matches = machines.filter { origin == $0.name || origin == $0.name + " · longest report" }
        return matches.count == 1 ? matches.first : nil
    }
}

extension Night {
    var displayOrigin: String? {
        let suffix = " · longest report"
        guard let origin, origin.hasSuffix(suffix) else { return origin }
        return String(origin.dropLast(suffix.count)) + String(localized: " · longest report")
    }
}
