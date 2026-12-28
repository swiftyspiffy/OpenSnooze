import SwiftUI

extension VisitBookmark {
    var label: String {
        let local = TimeZone.autoupdatingCurrent.identifier
        return day.iso + (time.map { " · " + clock($0, local, seconds: true) + " " + local } ?? "")
    }
}

struct BookmarkEditor: View {
    let store: NotebookStore
    let machine: UUID?
    let day: Day
    let time: Date?
    let zone: String
    @Environment(\.dismiss) private var dismiss
    @State private var question = ""

    var body: some View {
        NavigationStack {
            List {
                Section(day.label) {
                    if let time {
                        let local = TimeZone.autoupdatingCurrent.identifier
                        Text(clock(time, local, seconds: true) + " · " + local)
                    }
                    TextField("Question for my appointment", text: $question, axis: .vertical)
                        .lineLimit(2...5)
                    Button("Add bookmark") {
                        let mark = VisitBookmark(day: day, machine: machine, time: time, zone: zone,
                                                 question: question.trimmingCharacters(in: .whitespacesAndNewlines))
                        if store.update({ $0.bookmarks = ($0.bookmarks ?? []) + [mark] }) { dismiss() }
                    }.disabled(question.count > 160)
                    Text("\(question.count) / 160").font(.caption)
                }
                ForEach(store.book.bookmarks ?? []) { mark in
                    if mark.day == day && mark.machine == machine {
                        VStack(alignment: .leading) {
                            Text(mark.label).font(.caption)
                            Text(mark.question)
                        }.swipeActions {
                            Button("Remove", role: .destructive) { store.update { $0.bookmarks?.removeAll { $0.id == mark.id } } }
                        }
                    }
                }
            }
            .navigationTitle("Appointment bookmarks").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) }
            .modifier(NotebookAccess(store: store))
        }
    }
}

struct VisitReview: View {
    let archive: Archive
    let book: MachineLibrary
    let notebook: NotebookStore
    @State var first: Date
    @State var last: Date
    @State private var include = Set<UUID>()
    @State private var combined = false
    @AppStorage("goal.minutes") private var minutes = 240
    @AppStorage("goal.percent") private var percent = 70
    @AppStorage("goal.enabled") private var goal = false
    @Environment(\.dismiss) private var dismiss

    private var start: Day { Day(local: first, zone: .gmt) }
    private var end: Day { Day(local: last, zone: .gmt) }
    private var span: Int { 1 + Int(end.value.timeIntervalSince(start.value) / 86400) }
    private var available: [VisitBookmark] {
        guard !archive.isSample else { return [] }
        return (notebook.book.bookmarks ?? []).filter {
            $0.machine == (combined ? nil : book.selected) && $0.day >= start && $0.day <= end
        }.sorted { $0.day < $1.day }
    }

    var body: some View {
        let trip = combined ? TripReport(book) : nil
        let report = trip?.archive ?? archive
        let nights = report.period(ending: end, days: span)
        let progress = UsageProgress(nights: nights, days: span, minutes: minutes, percent: percent)
        let marks = available.filter { include.contains($0.id) }
        let document = TherapyReport(archive: report, nights: nights, start: start, end: end,
                                     goal: goal ? progress.pdf(minutes, percent) : nil, bookmarks: marks,
                                     trip: trip?.rows(start: start, days: span) ?? [])
        NavigationStack {
            List {
                Section("Report dates") {
                    DatePicker("From", selection: $first, in: Day("1900-01-01")!.value...last, displayedComponents: .date)
                    DatePicker("Through", selection: $last, in: first...Day("2200-12-31")!.value, displayedComponents: .date)
                    LabeledContent("Recorded nights", value: "\(nights.count) / \(span)")
                    if !archive.isSample {
                        if book.machines.count > 1 {
                            Toggle("Combine all machines in PDF", isOn: $combined)
                                .onChange(of: combined) { include.removeAll() }
                            if combined {
                                Text("Includes all machine names, usage and missing dates. Overlapping or untimed reports use the longest record.")
                                    .font(.footnote).foregroundStyle(Color.detailText)
                            }
                        }
                        NavigationLink("Review travel nights") { TripReview(book: book, notebook: notebook, start: start, end: end) }
                    }
                }
                Section {
                    Toggle("Personal usage goal", isOn: $goal)
                    if goal {
                        Stepper(Measure.usage.format(Double(minutes)), value: $minutes, in: 15...1440, step: 15)
                        Stepper("\(percent)%", value: $percent, in: 5...100, step: 5)
                        ProgressView(value: Double(min(progress.met, progress.required)), total: Double(progress.required))
                        Text(progress.summary)
                        Text(progress.outcome).font(.subheadline.bold())
                    }
                } footer: {
                    if goal { Text("Unknown includes missing, partial, estimated and conflicting dates. This is a personal goal, not proof of compliance.") }
                }
                if !archive.isSample {
                    Section { ManufacturerReports() }
                }
                Section("Nightly averages") {
                    ForEach(Measure.allCases) { item in
                        LabeledContent(item.localizedTitle, value: item.format(item.average(nights)))
                    }
                }
                if !available.isEmpty {
                    Section {
                        ForEach(available) { mark in
                            Toggle(isOn: Binding(get: { include.contains(mark.id) }, set: { on in
                                if on { include.insert(mark.id) } else { include.remove(mark.id) }
                            })) {
                                VStack(alignment: .leading) {
                                    Text(mark.label).font(.caption)
                                    Text(mark.question)
                                }
                            }
                        }
                    } header: { Text("Appointment bookmarks") }
                    footer: { Text("Only checked bookmarks will appear in this PDF.") }
                }
                Section {
                    #if targetEnvironment(macCatalyst)
                    DesktopExport(report: document)
                        .disabled(nights.isEmpty)
                    #endif
                    ShareLink(item: document,
                              preview: SharePreview(String(localized: "Therapy report"))) { Label("Share PDF", systemImage: "doc") }
                        .disabled(nights.isEmpty)
                } footer: {
                    Text("This PDF contains personal therapy information for the selected dates. Share it only with someone you trust. It is an independent summary.")
                }
            }
            .environment(\.timeZone, .gmt)
            .navigationTitle("Therapy report").navigationBarTitleDisplayMode(.inline)
            .helpTools(.pdf, placement: .topBarLeading)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) } }
        }
    }
}

struct WeeklyGoal: View {
    let archive: Archive
    let end: Day
    @AppStorage("weekly.enabled") private var enabled = false
    @AppStorage("weekly.nights") private var nights = 5
    @AppStorage("weekly.minutes") private var minutes = 240
    @State private var editing = false

    var body: some View {
        let week = UsageProgress(weekEnding: end, archive: archive, minutes: minutes, nights: nights)
        VStack(alignment: .leading, spacing: 10) {
            DisclosureGroup(isExpanded: $editing) {
                Toggle("Weekly usage goal", isOn: $enabled)
                if enabled {
                    Stepper(Measure.usage.format(Double(minutes)), value: $minutes, in: 15...1440, step: 15)
                    Stepper("\(nights) nights", value: $nights, in: 1...7)
                    Text("Missing, partial, estimated and overlapping nights stay unknown. Your score and PDF goal stay unchanged.")
                        .font(.footnote).foregroundStyle(Color.detailText)
                }
            } label: {
                Label("Weekly goal", systemImage: "target").font(.headline)
            }
            if enabled {
                Text(end.advanced(-6).short + " – " + end.short + " · " + Measure.usage.format(Double(minutes)))
                    .font(.subheadline)
                ProgressView(value: Double(min(week.met, week.required)), total: Double(week.required)).tint(.lagoon)
                Text(week.summary).font(.footnote).foregroundStyle(Color.detailText)
                Text(week.outcome).font(.subheadline.bold())
            }
        }.panel()
    }
}

private extension UsageProgress {
    var summary: String {
        String(localized: "Target \(required) nights · \(met) met · \(below) below · \(unknown) unknown")
    }
    var outcome: String {
        if met >= required { return String(localized: "Goal reached") }
        return met + unknown >= required ? String(localized: "Insufficient data") : String(localized: "Below goal")
    }
    func pdf(_ minutes: Int, _ percent: Int) -> String {
        Measure.usage.format(Double(minutes)) + " · \(percent)% · " + summary
    }
}

struct TripReview: View {
    let book: MachineLibrary
    let notebook: NotebookStore
    let start, end: Day
    var body: some View {
        let merged = book.viewing(nil)?.current?.nights ?? []
        let results = Dictionary(uniqueKeysWithValues: merged.map { ($0.day, $0) })
        let originals = book.machines.map { machine in
            (machine.name, Dictionary(uniqueKeysWithValues: AirSenseSummary.nightly(machine.archive).nights.map { ($0.day, $0) }))
        }
        let count = 1 + Int(end.value.timeIntervalSince(start.value) / 86400)
        List {
            Section {
                ForEach(originals.indices, id: \.self) { i in
                    let total = originals[i].1.values.filter { $0.day >= start && $0.day <= end && $0.minutes > 0 }.count
                    LabeledContent(originals[i].0, value: "\(total) / \(count)")
                }
            } footer: { Text("All machines. Overlapping or untimed reports use the longest record. Check the originals below.") }
            let tagged = Set(notebook.book.entries.filter { $0.tags.contains("Travel") }.map(\.day))
            let trip = results.keys.filter { $0 >= start && $0 <= end && results[$0]!.minutes > 0 }
            Section {
                Button("Tag recorded nights as Travel", systemImage: "airplane") {
                    notebook.update { $0.tagTravel(trip) }
                }.disabled(trip.isEmpty || trip.allSatisfy { tagged.contains($0) })
                ManufacturerReports()
            }
            ForEach(0..<count, id: \.self) { i in
                let date = end.advanced(-i)
                VStack(alignment: .leading, spacing: 5) {
                    LabeledContent(date.label, value: results[date]?.usageLabel ?? String(localized: "No record")).bold()
                    if tagged.contains(date) { Label("Travel", systemImage: "airplane") }
                    if let night = results[date] {
                        if night.ambiguousUsage != true && night.provisional != true && night.readingScope != .pdfChart {
                            Label("Complete", systemImage: "checkmark.circle").foregroundStyle(Color.lagoon)
                        }
                        if night.ambiguousUsage == true { Label("Check overlap", systemImage: "exclamationmark.triangle") }
                        if night.provisional == true { Text("Partial report") }
                        if night.readingScope == .pdfChart { Text("Estimates from PDF") }
                        ForEach(originals.indices, id: \.self) { j in
                            if let row = originals[j].1[date] {
                                LabeledContent(originals[j].0, value: row.usageLabel).font(.subheadline)
                            }
                        }
                    }
                }
            }
        }.navigationTitle("Review travel nights")
        .onAppear { DeveloperLog.shared.log(.trip, .ready) }
            .modifier(NotebookAccess(store: notebook))
    }
}

private struct ManufacturerReports: View {
    var body: some View {
        DisclosureGroup("Manufacturer reports") {
            Text("AirSense 11").bold()
            Text("Open Library in myAir and download your sleep therapy report.")
            Link("myAir", destination: URL(string: "https://myair.resmed.com/")!)
            Text("AirMini").bold()
            Text("Sync in AirMini, check the Dashboard dates and ask your provider about a report from AirView.")
            Link("AirMini", destination: URL(string: "https://apps.apple.com/us/app/airmini-by-resmed/id1167793399")!)
            Text("Transcend Micro").bold()
            Text("Sync with MySleepDash or use Transcend desktop software to select a date range and export a report.")
            Link("MySleepDash", destination: URL(string: "https://www.mytranscend.com/pages/mysleepdash")!)
            Link("Transcend", destination: URL(string: "https://www.mytranscend.com/pages/desktop-software")!)
        }
    }
}
