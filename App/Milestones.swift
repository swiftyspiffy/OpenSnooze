import SwiftUI

struct MilestoneLink: View {
    let archive: Archive
    @Environment(Library.self) private var library
    @Environment(\.reportBook) private var reportBook

    var body: some View {
        NavigationLink {
            Achievements(archive: archive, collection: Milestones(archive: archive, book: reportBook ?? library.book))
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
    let archive: Archive
    let collection: Milestones

    private func description(_ badge: Badge) -> (String, Color, String) {
        switch badge {
        case .first: ("moon.stars.fill", .indigo, String(localized: "One night of therapy"))
        case .week: ("sparkles", .teal, String(localized: "Longest run · \(collection.longest) nights"))
        case .hours: ("hourglass.bottomhalf.filled", .blue, String(localized: "\(collection.minutes / 60) hours of therapy"))
        case .month: ("calendar", .pink, String(localized: "\(collection.nights) of 30 nights"))
        case .travel: ("airplane", .cyan, String(localized: "Use a Micro or AirMini for one night"))
        case .perfect: ("star.fill", .orange, String(localized: "A score of 100"))
        case .hundred: ("trophy.fill", .purple, String(localized: "\(collection.nights) of 100 nights"))
        }
    }

    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        List {
            Section {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: type.isAccessibilitySize ? 260 : 145), spacing: 12, alignment: .top)], spacing: 18) {
                    ForEach(Badge.allCases) { badge in
                        let day = collection.earned[badge]
                        let (symbol, color, hint) = description(badge)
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
                            }.frame(width: 72, height: 72).opacity(day == nil ? 0.5 : 1).padding(.bottom, 8)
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
