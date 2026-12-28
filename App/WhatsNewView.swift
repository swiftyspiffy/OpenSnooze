import SwiftUI

struct WhatsNewView: View {
    let release: WhatsNew
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.strongContrast) private var contrast
    @State private var appeared = false

    var body: some View {
        ScrollViewReader { scroll in
            GeometryReader { space in
                page(space, scroll: scroll)
            }
        }
        .foregroundStyle(.white)
        .background {
            LinearGradient(colors: [Color("WelcomeNight"), .dusk, Color("WelcomeNight")],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .preferredColorScheme(.dark)
        .onAppear { appeared = true }
    }

    private func page(_ space: GeometryProxy, scroll: ScrollViewProxy) -> some View {
        let short = space.size.height < 500
        return VStack(spacing: 0) {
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
                .id(release.id)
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
            HStack(spacing: 12) {
                if let topics = release.patches.first?.topics, !topics.isEmpty {
                    Menu {
                        Button("What’s New") { scroll.scrollTo(release.id, anchor: .top) }
                        ForEach(topics) { topic in
                            Button { scroll.scrollTo(topic.id, anchor: .top) } label: { heading(topic.id) }
                        }
                    } label: {
                        Group {
                            if type.isAccessibilitySize {
                                Image(systemName: "list.bullet").accessibilityLabel("More")
                            } else {
                                Label("More", systemImage: "list.bullet").labelStyle(.titleAndIcon)
                            }
                        }
                        .font(.headline)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 52)
                        .background(.white.opacity(0.12), in: .capsule)
                    }
                    .tint(.white)
                    .accessibilityIdentifier("whatsNew.topics")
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
            }
            .frame(maxWidth: 520)
            .padding(.horizontal, 16)
            .padding(.vertical, short ? 6 : 12)
        }
        .frame(maxHeight: 860)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func rows(_ patch: WhatsNew.Patch) -> some View {
        VStack(spacing: 12) {
            ForEach(Array(patch.features.enumerated()), id: \.element) { index, feature in
                row(feature)
                    .opacity(appeared || reduceMotion ? 1 : 0)
                    .offset(y: appeared || reduceMotion ? 0 : 12)
                    .animation(reduceMotion ? nil : .spring(duration: 0.48).delay(Double(index) * 0.07),
                               value: appeared)
            }
            ForEach(patch.topics) { topic in
                heading(topic.id)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 14)
                    .accessibilityAddTraits(.isHeader)
                    .id(topic.id)
                ForEach(topic.features, id: \.self) { feature in
                    row(feature)
                }
            }
        }
    }

    private func heading(_ topic: WhatsNew.Topic.Kind) -> Text {
        switch topic {
        case .machines: Text("Machines")
        case .night: Text("Night")
        case .history: Text("History")
        case .bedside: Text("Bedside mode")
        case .devices: Text("Your devices")
        case .support: Text("Help & feedback")
        }
    }

    @ViewBuilder private func row(_ feature: WhatsNew.Feature) -> some View {
        switch feature {
        case .setup:
            card("sparkles", .periwinkle, "Guided setup",
                 "Get step-by-step help with your CPAP, files, SD card, CpapDash or HMS-CPAP. You can also request support for another source.")
        case .bluetooth:
            #if targetEnvironment(macCatalyst)
            card("antenna.radiowaves.left.and.right", .seafoam, "Experimental Bluetooth",
                 "Read nightly usage from DreamStation 2, Luna TravelPAP or prisma plus/max.")
            #else
            card("antenna.radiowaves.left.and.right", .seafoam, "Experimental Bluetooth",
                 "Read nightly usage from AirMini, DreamStation 2, Luna TravelPAP or prisma plus/max.")
            #endif
        case .weeklyGoal:
            card("target", Color(bedside: 0xFFCC83), "Weekly goal",
                 "Set a nightly target in History and see how often you meet it.")
        case .shareGraph:
            card("square.and.arrow.up", Color(bedside: 0xFFA6C4), "Share graph",
                 "Share a single graph without dates, machine names or journal notes.")
        case .card:
            card("sdcard", Color(bedside: 0xFFA6C4), "AirSense 10 & 11 · SD card",
                 "Import a folder or ZIP to inspect airflow breath by breath alongside pressure, leak and events. Matching summaries can show the same waveform.")
        case .prisma:
            card("sdcard", .seafoam, "Löwenstein prisma",
                 "Import SMART and SOFT summaries and waveforms from an SD card. On plus and max, use Bluetooth for live readings and automatic usage sync.")
        case .luna:
            card("qrcode.viewfinder", .seafoam, "Luna G3X & G3 BPAP",
                 "Import daily summaries from an iCode QR+ photo or scan on iPhone or iPad. Set weekly reminders. BPAP reports can show both IPAP and EPAP.")
        case .travelPAP:
            card("antenna.radiowaves.left.and.right", .seafoam, "Luna TravelPAP",
                 "Read LT2000 reports over Bluetooth. Review pressure and leak, then check your LightTrip score for one night or a date range.")
        case .dreamStation:
            card("antenna.radiowaves.left.and.right", .seafoam, "DreamStation 2",
                 "Follow illustrated pairing steps, review mask time and events, or reread all sessions. Saved details survive a summary-only update.")
        case .airMiniStatus:
            card("dot.radiowaves.left.and.right", Color(bedside: 0xADB6FF), "AirMini · Bluetooth",
                 "On iPhone and iPad, check a paired AirMini’s status or read up to 30 days. Leak uses L/min. Interrupted reads leave saved nights intact.")
        case .airMini:
            card("photo.stack", Color(bedside: 0xFFCC83), "AirMini · Dashboard",
                 "Review up to 30 screenshots or try importing a usage log. Skip duplicates, correct a saved night and sync the correction.")
        case .microSync:
            card("arrow.triangle.2.circlepath", Color(bedside: 0xADB6FF), "Sync after therapy",
                 "Let OpenSnooze reconnect to your Transcend Micro and save new sessions automatically.")
        case .micro:
            card("moon.stars", .seafoam, "Micro estimate",
                 "See how usage, events and sessions contribute to your Micro score. Total leak stays separate. Matching events in the same minute show a count.")
        case .home:
            card("location.circle", Color(bedside: 0xADB6FF), "Home and travel",
                 "Set a home radius to choose the machine for connection shortcuts, missing reports and Micro sync. Otherwise the last machine used takes priority.")
        case .missing:
            card("arrow.clockwise", Color(bedside: 0xFFCC83), "Missing report",
                 "See the last check and saved night, tell when a report is still pending and retry the right machine from Night or a reminder.")
        case .imports:
            card("square.and.arrow.down", Color(bedside: 0xFFA6C4), "Review import",
                 "Choose a machine and preview new, updated and unchanged nights. Retry, open the imported dates or undo the import without losing your selection.")
        case .navigation:
            card("calendar", .seafoam, "Calendar",
                 "Swipe between nights or jump to the latest. Spot partial and travel nights. Switch between scores and hours, plus AHI, leak, pressure and machine on iPad and Mac.")
        case .layout:
            card("rectangle.grid.1x2", Color(bedside: 0xADB6FF), "Just the numbers",
                 "Ready for tonight and Customize Night moved to Settings. Show only usage, events and leak, then restore your layout. Enjoy clearer charts and white button text.")
        case .details:
            card("waveform.path.ecg", Color(bedside: 0xFFCC83), "Night details",
                 "Review event counts, pressure ranges and peak samples. Charts, events and bookmarks use local time without changing report dates.")
        case .compare:
            card("rectangle.split.2x1", Color(bedside: 0xFFA6C4), "Compare nights",
                 "Change either date to see differences between nights. On iPad and Mac, align graphs by clock time or elapsed time.")
        case .health:
            card("heart.fill", .seafoam, "Apple Health",
                 "On iPhone and iPad, compare heart rate, blood oxygen and sleep stages with therapy. See time asleep before, during, between and after sessions.")
        case .milestones:
            card("trophy", Color(bedside: 0xADB6FF), "Milestones",
                 "Explore 16 awards for one machine or all machines without changing the report you’re viewing.")
        case .journal:
            card("book.closed", Color(bedside: 0xFFCC83), "Sleep journal",
                 "Add notes, tags and a morning rating from History. Drafts survive app lock and sync. Compare rest and therapy over 90 days.")
        case .masks:
            card("facemask", Color(bedside: 0xFFA6C4), "Compare masks",
                 "Log your mask to compare usage, events, leak and morning ratings. Compare nights before and after replacing a part, or undo a replacement.")
        case .travel:
            card("airplane", .seafoam, "Review travel nights",
                 "Check totals by machine, review missing or overlapping dates and tag recorded nights as travel.")
        case .pdf:
            card("bookmark", Color(bedside: 0xADB6FF), "Appointment bookmarks",
                 "Save questions in History. Pick dates, a personal goal and bookmarks for a PDF. Combine machines, check daily totals and find manufacturer reports.")
        case .bedside:
            card("bed.double", Color(bedside: 0xFFCC83), "Customize Bedside",
                 "Open Bedside when AirSense therapy starts or from the alert. Swipe to dim, tap to cycle colors and see live readings in landscape. Edit each palette with RGB or hex codes.")
        case .pause:
            card("pause.circle", Color(bedside: 0xFFA6C4), "Therapy paused",
                 "Short breaks pause the timer and Live Activity without restarting alerts or smart home routines. The default allowance is now 5 minutes.")
        case .workspace:
            card("rectangle.split.3x1", .seafoam, "iPad or Mac",
                 "Resize panels, pin the calendar, customize the toolbar and try compact mode or keyboard shortcuts. Open nights in separate windows or drop files, folders and screenshots into the app.")
        case .table:
            card("tablecells", Color(bedside: 0xADB6FF), "Table",
                 "On iPad and Mac, search and sort History, resize or hide columns, and copy a summary from a night’s menu.")
        case .explore:
            card("chart.xyaxis.line", Color(bedside: 0xFFCC83), "Explore graphs",
                 "On iPad and Mac, zoom in, inspect events, measure a range or bookmark a moment. On iPad, double-tap Apple Pencil to add a question.")
        case .mac:
            card("desktopcomputer", Color(bedside: 0xFFA6C4), "Mac",
                 "Sync with a nearby iPhone. On Mac, use the menu bar, open files from Finder, save dated exports and print reports. Paste a Home Assistant address to connect.")
        case .ipad:
            card("ipad.landscape", .seafoam, "Landscape dashboard",
                 "On iPad, move controls to the left and try the wide Bedside dashboard with a live pressure graph.")
        case .duo:
            card("rectangle.split.2x1", Color(bedside: 0xADB6FF), "iPhone Duo",
                 "Pin the calendar, compare nights side by side and keep your place as you fold. Use tabletop controls for graphs or tent mode for the clock.")
        case .watch:
            card("applewatch", Color(bedside: 0xFFCC83), "Apple Watch",
                 "On a watch paired with iPhone, show usage on the watch face and send a morning rating to your sleep journal.")
        case .alerts:
            card("bell", Color(bedside: 0xFFA6C4), "Notifications",
                 "Open the matching night, week or equipment item from an alert. New alerts hide dates and readings until you choose to show them.")
        case .logs:
            card("list.bullet.rectangle", .seafoam, "Connection & activity",
                 "Filter activity by errors, Bluetooth, sync or smart home. Review recent steps or a timed diagnostic recording before attaching it to feedback.")
        case .feedback:
            card("bubble.left.and.bubble.right", Color(bedside: 0xADB6FF), "Send feedback",
                 "Attach up to 10 items, including 2 videos of up to 15 seconds each. Asking for an email reply keeps attachments and technical details available.")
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
