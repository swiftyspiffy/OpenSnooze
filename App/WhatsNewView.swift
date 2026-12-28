import SwiftUI

struct WhatsNewView: View {
    let release: WhatsNew
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.strongContrast) private var contrast
    @State private var appeared = false

    var body: some View {
        GeometryReader { space in
            let short = space.size.height < 500
            VStack(spacing: 0) {
                ReportPages(centered: true, singlePage: true, maximumWidth: 520) { _ in
                    VStack(spacing: 3) {
                        WelcomeLandscape()
                            .frame(height: short ? 90 : min(210, space.size.height * 0.19))
                            .mask {
                                if space.size.width > 552 {
                                    LinearGradient(colors: [.clear, .white, .white, .white, .white, .white, .clear],
                                                   startPoint: .leading, endPoint: .trailing)
                                } else {
                                    Rectangle()
                                }
                            }
                            .padding(.horizontal, -16)
                            .padding(.bottom, -12)
                        Text("What’s New")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: "OpenSnooze \(release.id)")
                            .font(.headline).foregroundStyle(Color.seafoam)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                } detail: { _ in
                    VStack(spacing: 12) {
                        ForEach(release.patches) { patch in
                            if patch.id == release.id {
                                rows(patch)
                            } else {
                                DisclosureGroup {
                                    rows(patch).padding(.top, 8)
                                } label: {
                                    Text(verbatim: "OpenSnooze \(patch.id)").font(.headline)
                                }
                                .tint(.white)
                            }
                        }
                    }
                    .accessibilityIdentifier("whatsNew.items")
                }
                Button(action: close) {
                    Text("Continue")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .foregroundStyle(.white)
                        .background(Color.actionFill, in: .capsule)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("whatsNew.continue")
                .frame(maxWidth: 520)
                .padding(.horizontal, 16)
                .padding(.vertical, short ? 6 : 12)
            }
            .frame(maxHeight: 860)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(.white)
        .background {
            LinearGradient(colors: [Color("WelcomeNight"), .dusk, Color("WelcomeNight")],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .preferredColorScheme(.dark)
        .onAppear { appeared = true }
    }

    private func rows(_ patch: WhatsNew.Patch) -> some View {
        VStack(spacing: 12) {
            ForEach(Array(patch.features.enumerated()), id: \.offset) { index, feature in
                row(feature)
                    .opacity(appeared || reduceMotion ? 1 : 0)
                    .offset(y: appeared || reduceMotion ? 0 : 12)
                    .animation(reduceMotion ? nil : .spring(duration: 0.48).delay(Double(index) * 0.07),
                               value: appeared)
            }
        }
    }

    @ViewBuilder private func row(_ feature: WhatsNew.Feature) -> some View {
        switch feature {
        case .bluetooth:
            #if targetEnvironment(macCatalyst)
            card("antenna.radiowaves.left.and.right", .seafoam, "Experimental Bluetooth",
                 "Read completed sessions from your DreamStation 2.")
            #else
            card("antenna.radiowaves.left.and.right", .seafoam, "Experimental Bluetooth",
                 "Read completed sessions from your AirMini or DreamStation 2.")
            #endif
        case .microSync:
            card("arrow.triangle.2.circlepath", Color(bedside: 0xADB6FF), "Sync after therapy",
                 "Let OpenSnooze reconnect to your Transcend Micro and save new sessions automatically.")
        case .weeklyGoal:
            card("target", Color(bedside: 0xFFCC83), "Weekly goal",
                 "Set a nightly target in History and see how often you meet it.")
        case .shareGraph:
            card("square.and.arrow.up", Color(bedside: 0xFFA6C4), "Share graph",
                 "Share a single graph without dates, machine names or journal notes.")
        }
    }

    private func card(_ icon: String, _ tint: Color, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 14) {
            if !type.isAccessibilitySize {
                Image(systemName: icon).font(.title3.weight(.semibold))
                    .foregroundStyle(tint)
                    .frame(width: 44, height: 44)
                    .background(tint.opacity(0.14), in: .rect(cornerRadius: 13))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.white.opacity(contrast ? 1 : 0.82))
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(.white.opacity(0.065), in: .rect(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(contrast ? 0.6 : 0.1)) }
        .accessibilityElement(children: .combine)
    }
}

struct WhatsNewButton: View {
    let release: WhatsNew
    var preview = false
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            Label("What’s New", systemImage: "sparkles")
        }
        .diagnosticCover(isPresented: $showing) {
            WhatsNewView(release: release) { showing = false }
                .onAppear { if !preview { _ = release.claim() } }
        }
    }
}
