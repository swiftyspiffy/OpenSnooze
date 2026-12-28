import SwiftUI

// Each guide has an example with invented values. The same view renders the
// pictures in the written guides, without a device, account or saved reports.
enum GuideExample: String, CaseIterable {
    case airSense, dreamStation, travelPAP, prisma, machines, sync, bedside, supplies
    case morning, schedule, siri, stages, missing, appointment, backup
    case shades, doors, homeOnly, trace, lamp, nightlyLog, mqtt

    var icon: String {
        switch self {
        case .airSense, .dreamStation, .prisma, .travelPAP: "antenna.radiowaves.left.and.right"
        case .machines: "suitcase.fill"
        case .sync: "ipad.and.iphone"
        case .bedside: "clock.fill"
        case .supplies: "facemask.fill"
        case .morning: "sunrise.fill"
        case .schedule: "calendar"
        case .siri: "waveform"
        case .stages: "bed.double.fill"
        case .missing: "magnifyingglass"
        case .appointment: "doc.text.fill"
        case .backup: "externaldrive.fill"
        case .shades: "blinds.horizontal.open"
        case .doors: "lock.fill"
        case .homeOnly: "house.and.flag.fill"
        case .trace: "clock.arrow.circlepath"
        case .lamp: "lightbulb.fill"
        case .nightlyLog: "tablecells"
        case .mqtt: "chart.bar.fill"
        }
    }
}

struct GuideIllustration: View {
    let example: GuideExample
    var canEnlarge = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type
    @ScaledMetric private var diagramWidth: CGFloat = 610

    private var dark: Bool { scheme == .dark }
    private var accent: Color {
        dark ? Color(red: 0.48, green: 0.94, blue: 0.83) : Color(red: 0.01, green: 0.38, blue: 0.36)
    }
    private var paper: Color {
        dark ? Color(red: 0.09, green: 0.15, blue: 0.23) : .white
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Example")
                Spacer(minLength: 4)
                if canEnlarge {
                    ViewThatFits(in: .horizontal) {
                        Label("Enlarge", systemImage: "plus.magnifyingglass").fixedSize()
                        Image(systemName: "plus.magnifyingglass")
                    }
                }
            }.font(.subheadline.bold()).foregroundStyle(accent)
            VStack(alignment: .leading, spacing: 12) {
                illustration
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(paper, in: .rect(cornerRadius: 16))
        }
        .labelStyle(.titleAndIcon)
        .font(.body)
        .foregroundStyle(dark ? Color.white : Color(red: 0.07, green: 0.12, blue: 0.20))
        .multilineTextAlignment(.leading)
        .padding(14)
        .background(accent.opacity(dark ? 0.11 : 0.09), in: .rect(cornerRadius: 22))
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var illustration: some View {
        switch example {
        case .airSense:
            setting(String(localized: "Keep connected"))
            Divider()
            setting(String(localized: "Save nights automatically"))
        case .prisma:
            Text("Löwenstein prisma").font(.headline)
            MachineArt(model: "prisma").frame(width: 156)
            Divider()
            Label("SD card", systemImage: "sdcard")
            Label("plus · max", systemImage: "antenna.radiowaves.left.and.right").foregroundStyle(accent)
        case .travelPAP:
            Text("Luna TravelPAP").font(.headline)
            adaptiveRow {
                MachineArt(model: "luna_travelpap").frame(width: 134)
                VStack(spacing: 6) {
                    Image(systemName: "timer").font(.title2)
                    Text(verbatim: "00:30").font(.system(.headline, design: .rounded))
                }.foregroundStyle(accent)
            }.frame(maxWidth: .infinity)
            Divider()
            Label("Find my TravelPAP", systemImage: "antenna.radiowaves.left.and.right").foregroundStyle(accent)
        case .dreamStation:
            Text("DreamStation 2").font(.headline)
            adaptiveRow {
                MachineArt(model: "dreamstation_2").frame(width: 102)
                Image(systemName: type.isAccessibilitySize ? "arrow.up.arrow.down" : "arrow.left.arrow.right").foregroundStyle(accent)
                VStack(spacing: 5) {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                    Text(verbatim: "PR BT ••••").font(.system(.caption, design: .monospaced))
                }.foregroundStyle(accent)
            }.frame(maxWidth: .infinity)
            Divider()
            Label("Check the pairing code", systemImage: "checkmark.circle").foregroundStyle(accent)
        case .machines:
            Text("Show nights from").font(.headline)
            choice(String(localized: "All machines"))
            choice(String(localized: "Home"), selected: false)
            choice(String(localized: "Travel"), selected: false)
        case .sync:
            adaptiveRow {
                device("iphone", "iPhone")
                Image(systemName: type.isAccessibilitySize ? "arrow.up.arrow.down" : "arrow.left.arrow.right")
                    .foregroundStyle(accent).frame(maxWidth: type.isAccessibilitySize ? .infinity : nil)
                #if targetEnvironment(macCatalyst)
                device("desktopcomputer", "Mac")
                #else
                device("ipad", "iPad")
                #endif
            }
            Divider()
            setting(String(localized: "Sync nearby reports"))
        case .bedside:
            HStack {
                Image(systemName: "moon.stars.fill").foregroundStyle(.mint)
                Text("10:30").monospacedDigit()
            }
            .font(.system(.largeTitle, design: .rounded, weight: .medium))
            .foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(Color(red: 0.05, green: 0.09, blue: 0.18), in: .rect(cornerRadius: 12))
            setting(String(localized: "Keep screen on"))
        case .supplies:
            value(String(localized: "Equipment care"), String(localized: "Sun 9 AM"))
            message(String(localized: "Check your mask, tubing and supplies."))
        case .morning:
            choice(String(localized: "After a session ends"))
            value(String(localized: "Wait"), String(localized: "0 hours   10 min"))
            Divider()
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    choice(String(localized: "Duration")).fixedSize()
                    choice(String(localized: "Score")).fixedSize()
                }
                VStack(alignment: .leading) {
                    choice(String(localized: "Duration"))
                    choice(String(localized: "Score"))
                }
            }
        case .schedule:
            choice(String(localized: "At a set time"))
            value(String(localized: "Time"), String(localized: "8:00 AM"))
            days
        case .siri:
            setting(String(localized: "Shortcuts"))
            Label("“Siri, read my latest night in OpenSnooze.”", systemImage: "waveform")
                .font(.title3.weight(.medium)).foregroundStyle(accent)
        case .stages:
            sleepChart
            Text("The gap in therapy lines up with time awake.").font(.callout)
        case .missing:
            value(String(localized: "Last contact"), String(localized: "Today"))
            value(String(localized: "Last sync"), String(localized: "Yesterday"))
            Divider()
            Label("Read last 14 days", systemImage: "arrow.down.circle").font(.headline).foregroundStyle(accent)
        case .appointment:
            ViewThatFits(in: .horizontal) {
                HStack { range("7d"); range("30d", selected: true); range("90d"); range("365d") }
                choice("30d")
            }
            value(String(localized: "Ends"), String(localized: "Dec 30"))
            Divider()
            route(String(localized: "Report"), String(localized: "Share PDF"))
        case .backup:
            Label("Selected report · JSON", systemImage: "externaldrive").font(.headline)
            route(String(localized: "Save to Files"), String(localized: "Import from Files"))
            Label("Keep the file private.", systemImage: "lock.fill").font(.callout)
        case .shades:
            flow("moon.stars.fill", String(localized: "Session ended"),
                 "sunrise.fill", String(localized: "Between 6 AM and 1 PM"),
                 "blinds.horizontal.open", String(localized: "Open bedroom shades"))
        case .doors:
            flow("bed.double.fill", String(localized: "Session started"),
                 "door.garage.open", String(localized: "Garage door is open"),
                 "bell.fill", String(localized: "Send a reminder"))
        case .homeOnly:
            setting(String(localized: "Only selected machines"))
            Divider()
            Text("Use just one machine").font(.headline)
            choice(String(localized: "Only Home"))
            choice(String(localized: "Only Travel"), selected: false)
            Divider()
            Label("Travel stays off", systemImage: "airplane").font(.callout)
        case .trace:
            flow("moon.fill", String(localized: "Session ended"),
                 "paperplane.fill", String(localized: "Smart home update sent"),
                 "house.fill", String(localized: "Check the automation in Home Assistant"))
        case .lamp:
            flow("bed.double.fill", String(localized: "Session started"),
                 "line.3.horizontal.decrease.circle", String(localized: "Skip test events"),
                 "lightbulb.fill", String(localized: "Dim the lamp to 15%"))
        case .nightlyLog:
            choice(String(localized: "Usage time"))
            value(String(localized: "Dec 21"), String(localized: "6h 30m"))
            Divider()
            Label("One row in n8n", systemImage: "tablecells").font(.headline)
            value(String(localized: "Dec 21"), String(localized: "6.5 hours"))
        case .mqtt:
            choice(String(localized: "Usage time"))
            route(String(localized: "Review & send latest night"), String(localized: "Check your dashboard"))
            value(String(localized: "Therapy time"), String(localized: "6h 30m"))
        }
    }

    private var adaptiveRow: AnyLayout {
        type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 10))
    }

    // The switch is a drawing. Its label and state can be read with VoiceOver.
    private func setting(_ name: String) -> some View {
        adaptiveRow {
            Text(name).fontWeight(.medium).frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Text("On").font(.headline).foregroundStyle(accent)
                Capsule().fill(accent).frame(width: 45, height: 28)
                    .overlay(alignment: .trailing) { Circle().fill(paper).padding(3) }
            }.fixedSize()
        }
        .accessibilityElement(children: .combine)
    }

    private func device(_ symbol: String, _ name: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol).resizable().scaledToFit().frame(height: 48).foregroundStyle(accent)
            Text(name).font(.headline)
        }.frame(maxWidth: .infinity)
    }

    private func value(_ name: String, _ value: String) -> some View {
        let label = Text(name)
        let reading = Text(value).font(.headline).monospacedDigit().foregroundStyle(accent)
        return ViewThatFits(in: .horizontal) {
            HStack { label.fixedSize(); Spacer(minLength: 6); reading.fixedSize() }
            VStack(alignment: .leading, spacing: 4) { label; reading }
        }.accessibilityElement(children: .combine)
    }

    private func choice(_ title: String, selected: Bool = true) -> some View {
        Label(title, systemImage: selected ? "checkmark.circle.fill" : "circle")
            .fontWeight(selected ? .semibold : .regular)
            .foregroundStyle(selected ? accent : .primary)
            .accessibilityValue(selected ? String(localized: "Selected") : String(localized: "Not selected"))
    }

    private func message(_ text: String) -> some View {
        Label(text, systemImage: "bell.fill").padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(accent.opacity(0.10), in: .rect(cornerRadius: 12))
    }

    private func range(_ text: String, selected: Bool = false) -> some View {
        Text(text).font(.headline).fixedSize()
            .frame(maxWidth: .infinity).padding(.vertical, 8)
            .foregroundStyle(selected ? paper : .primary)
            .background(selected ? accent : accent.opacity(0.08), in: .rect(cornerRadius: 9))
            .accessibilityValue(selected ? String(localized: "Selected") : String(localized: "Not selected"))
    }

    private var days: some View {
        VStack(alignment: .leading, spacing: 8) {
            if type < .accessibility1 {
                HStack(spacing: 4) {
                    let calendar = Calendar.current
                    let letters = calendar.veryShortStandaloneWeekdaySymbols
                    ForEach(0..<7, id: \.self) { index in
                        let day = (calendar.firstWeekday - 1 + index) % 7
                        range(letters[day], selected: day == 2 || day == 5)
                    }
                }.accessibilityHidden(true)
            }
            Text("Tuesday and Friday").fontWeight(.medium)
        }
    }

    private var sleepChart: some View {
        Grid(horizontalSpacing: 3, verticalSpacing: 8) {
            bar(String(localized: "Therapy"), .teal, [0, 1, 2, 4, 5, 6, 7])
            bar(String(localized: "Awake"), .orange, [3])
            bar(String(localized: "Core"), .blue, [0, 1, 2, 4, 5, 6, 7])
        }.accessibilityHidden(true)
    }

    private func bar(_ title: String, _ color: Color, _ values: Set<Int>) -> some View {
        Group {
            if type.isAccessibilitySize {
                GridRow { Text(title).gridCellColumns(8).gridCellAnchor(.leading) }
            }
            GridRow {
                if !type.isAccessibilitySize {
                    Text(title).fixedSize().gridColumnAlignment(.leading).padding(.trailing, 5)
                }
                ForEach(0..<8, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 4).fill(values.contains(index) ? color : .secondary.opacity(0.12))
                        .frame(height: 20)
                }
            }
        }
    }

    private func route(_ first: String, _ next: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(first).fixedSize()
                Image(systemName: "arrow.right").accessibilityHidden(true)
                Text(next).fixedSize()
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(first)
                Image(systemName: "arrow.down").accessibilityHidden(true)
                Text(next)
            }
        }.font(.headline).foregroundStyle(accent)
    }

    private func flow(_ start: String, _ event: String, _ middle: String, _ condition: String,
                      _ end: String, _ action: String) -> some View {
        ViewThatFits(in: .horizontal) {
            diagram(start, event, middle, condition, end, action, wide: true)
                .frame(minWidth: diagramWidth, idealWidth: diagramWidth)
            diagram(start, event, middle, condition, end, action, wide: false)
        }
    }

    private func diagram(_ start: String, _ event: String, _ middle: String, _ condition: String,
                         _ end: String, _ action: String, wide: Bool) -> some View {
        let layout = wide ? AnyLayout(HStackLayout(alignment: .top)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
        let arrow = Image(systemName: wide ? "arrow.right" : "arrow.down")
            .font(.body.bold()).foregroundStyle(accent)
            .frame(width: 42, height: wide ? 42 : nil).accessibilityHidden(true)
        return layout {
            node(start, event, wide: wide)
            arrow
            node(middle, condition, wide: wide)
            arrow
            node(end, action, wide: wide)
        }
    }

    private func node(_ symbol: String, _ name: String, wide: Bool) -> some View {
        let layout = wide ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Image(systemName: symbol).font(.title3).foregroundStyle(accent).frame(width: 42, height: 42)
                .background(accent.opacity(0.12), in: Circle()).accessibilityHidden(true)
            Text(name).fontWeight(.semibold).multilineTextAlignment(wide ? .center : .leading)
        }
        .frame(maxWidth: wide ? .infinity : nil)
    }
}
