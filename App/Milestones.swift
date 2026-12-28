import SwiftUI

struct MilestoneLink: View {
    let archive: Archive
    @Environment(Library.self) private var library
    @Environment(\.reportBook) private var reportBook

    var body: some View {
        NavigationLink {
            Achievements(archive: archive, book: reportBook ?? library.book)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "medal.fill").font(.title2).foregroundStyle(Color.chartAmber)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Milestones").font(.headline)
                    Text("See your collection").foregroundStyle(Color.detailText).font(.subheadline)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(Color.detailText)
            }.panel().contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

private struct Achievements: View {
    let original: Archive
    let book: MachineLibrary
    @State private var selection: UUID?

    init(archive: Archive, book: MachineLibrary) {
        original = archive
        self.book = book
        _selection = State(initialValue: book.selected)
    }

    private func description(_ badge: Badge, _ collection: Milestones) -> (String, Color, String) {
        let streak = String(localized: "Longest run · \(collection.longest) nights")
        let hours = String(localized: "\(collection.minutes / 60) hours of therapy")
        let nights = Badge.nightGoals[badge].map { String(localized: "\(collection.nights) of \($0) nights") } ?? ""
        return switch badge {
        case .first: ("moon.stars.fill", .indigo, String(localized: "One night of therapy"))
        case .threeInARow: ("flame.fill", .orange, streak)
        case .week: ("sparkles", .teal, streak)
        case .fortnight: ("bolt.fill", .purple, streak)
        case .thirtyInARow: ("crown.fill", .orange, streak)
        case .hours: ("hourglass.bottomhalf.filled", .blue, hours)
        case .fiveHundredHours: ("clock.fill", .indigo, hours)
        case .thousandHours: ("timer", .teal, hours)
        case .ten: ("moon.fill", .blue, nights)
        case .month: ("calendar", .pink, nights)
        case .fifty: ("medal.fill", .mint, nights)
        case .hundred: ("trophy.fill", .purple, nights)
        case .oneEighty: ("sunrise.fill", .orange, nights)
        case .year: ("rosette", .pink, nights)
        case .travel: ("airplane", .cyan, String(localized: "Use a Micro or AirMini for one night"))
        case .perfect: ("star.fill", .orange, String(localized: "A score of 100"))
        }
    }

    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        // Changing the main selection would reset the navigation stack.
        let filtered = book.viewing(selection) ?? book
        let archive = original.isSample || selection == book.selected ? original : filtered.current ?? original
        let collection = Milestones(archive: archive, book: filtered)
        List {
            if !original.isSample && book.machines.count > 1 {
                Section { MachinePicker(machines: book.machines, selection: $selection) }
            }
            Section {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: type.isAccessibilitySize ? 260 : 145), spacing: 12, alignment: .top)], spacing: 18) {
                    ForEach(Badge.allCases) { badge in
                        let day = collection.earned[badge]
                        let (symbol, color, hint) = description(badge, collection)
                        let tint: Color = day == nil ? .gray : color
                        VStack(spacing: 8) {
                            ZStack {
                                Image(systemName: "bookmark.fill")
                                    .font(.system(size: 54)).foregroundStyle(tint.gradient)
                                    .offset(y: 14)
                                Circle().fill(tint.gradient)
                                    .overlay { Circle().inset(by: 4).stroke(.white.opacity(0.48), lineWidth: 1.5) }
                                    .shadow(color: tint.opacity(0.25), radius: 6, y: 3)
                                Image(systemName: symbol).font(.title.bold()).foregroundStyle(.white)
                                if day != nil {
                                    Image(systemName: "sparkle").font(.caption2).foregroundStyle(.white)
                                        .offset(x: 16, y: -16)
                                }
                            }.frame(width: 72, height: 72)
                                .compositingGroup().opacity(day == nil ? 0.5 : 1).padding(.bottom, 8)
                            Text(badge.localizedTitle).font(.headline)
                            Text(day.map { String(localized: "Earned \($0.label)") } ?? hint)
                                .font(.subheadline).foregroundStyle(Color.detailText)
                        }.multilineTextAlignment(.center).accessibilityElement(children: .combine)
                    }
                }.padding(.vertical, 12)
            } header: {
                Text("\(collection.earned.count) of \(Badge.allCases.count) collected")
            } footer: {
                Text("Based on completed nights in this view. Switch to All machines to include travel. Sample nights stay separate.")
            }
            if archive.best != nil || archive.streak != nil {
                Section("Streaks at export") {
                    if let count = archive.streak { LabeledContent("Current", value: String(localized: "\(count) nights")) }
                    if let count = archive.best { LabeledContent("Longest", value: String(localized: "\(count) nights")) }
                }
            }
            if !archive.awards.isEmpty {
                Section("Milestones from your reports") {
                    ForEach(archive.awards.indices, id: \.self) { i in
                        let award = archive.awards[i]
                        Label {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(award.localizedCaption.0).font(.headline)
                                if !award.detail.isEmpty { Text(award.localizedCaption.1).font(.subheadline) }
                                if let day = award.date { Text(day.label).font(.caption).foregroundStyle(Color.detailText) }
                            }
                        } icon: { Image(systemName: "medal.fill").foregroundStyle(Color.chartAmber) }
                    }
                }
            }
        }
        .fitVerticalScroll()
        .navigationTitle("Milestones").navigationBarTitleDisplayMode(.inline)
        .helpTools(.milestones)
    }
}
