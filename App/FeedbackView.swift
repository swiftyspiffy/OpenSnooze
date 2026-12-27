import SwiftUI
import PhotosUI
import ImageIO
import UniformTypeIdentifiers

private extension FeedbackKind {
    var title: String {
        switch self {
        case .problem: String(localized: "Something went wrong")
        case .idea: String(localized: "Suggest an improvement")
        case .question: String(localized: "Ask a question")
        case .other: String(localized: "Something else")
        }
    }
}

struct FeedbackView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: FeedbackDraft
    @State private var preview: FeedbackReport?
    @State private var photo: PhotosPickerItem?
    @State private var photoError = false
    @State private var sending = false
    @State private var preparing = false
    @State private var savedRecording = false
    @State private var emptyLog = false
    @State private var sent = false
    @State private var failure: String?
    @State private var discarding = false
    @State private var copied = false
    @State private var showingExtras = false
    private let support: AppSupport

    init(kind: FeedbackKind, context: ReportContext, support: AppSupport, developer: Bool = false,
         request: SupportRequest? = nil) {
        self.support = support
        var draft = FeedbackDraft(category: kind, context: context, app: support.details, screens: support.screens,
                                  request: request)
        if developer { draft.includeContext = false }
        _savedRecording = State(initialValue: developer)
        _draft = State(initialValue: draft)
    }

    private var edited: Bool {
        !draft.requestedName.isEmpty || !draft.message.isEmpty || !draft.email.isEmpty || photo != nil
    }

    var body: some View {
        NavigationStack {
            Group {
                if sent {
                    ContentUnavailableView {
                        Label("Thank you", systemImage: "checkmark.circle.fill")
                    } description: {
                        Text("Your feedback was received.")
                    } actions: {
                        Button("Done") { dismiss() }.buttonStyle(.borderedProminent)
                    }
                } else if let preview {
                    review(preview)
                } else {
                    compose.disabled(preparing)
                }
            }
            .navigationTitle(!support.canSubmit ? String(localized: "Preview") :
                                sent ? String(localized: "Feedback sent") : preview != nil ? String(localized: "Review before sending") :
                                draft.request?.localizedTitle ?? (draft.category == .problem ? String(localized: "Report a problem") : String(localized: "Send feedback")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !sent {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(preview == nil ? String(localized: "Cancel") : String(localized: "Edit")) {
                            if preview != nil { preview = nil; failure = nil; copied = false }
                            else if edited { discarding = true }
                            else { dismiss() }
                        }.keyboardShortcut(.cancelAction).disabled(sending || preparing)
                    }
                }
            }
        }
        .interactiveDismissDisabled(!sent && (edited || preparing || sending || preview != nil))
        .confirmationDialog("Discard this message?", isPresented: $discarding, titleVisibility: .visible) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
        .task(id: photo) {
            guard let photo else { return }
            do {
                guard let data = try await photo.loadTransferable(type: Data.self),
                      let jpeg = await Self.prepareImage(data) else { throw SupportAPI.Failure.tooLarge }
                try Task.checkCancellation()
                photoError = false
                draft.screenshotJPEG = jpeg
            } catch {
                guard !Task.isCancelled else { return }
                self.photo = nil
                photoError = true
            }
        }
    }

    private var compose: some View {
        Form {
            if !support.canSubmit { previewNotice }
            Section {
                if let request = draft.request {
                    Text(request == .machine ? String(localized: "Which machine would you like to use?") : String(localized: "Which app or file type would you like to use?"))
                        .font(.headline)
                    TextField(request == .machine ? String(localized: "Brand and model") : String(localized: "App or file type"), text: $draft.requestedName)
                        .autocorrectionDisabled()
                    TextField("Anything else? (optional)", text: $draft.message, axis: .vertical).lineLimit(2...10)
                } else {
                    Picker("Topic", selection: $draft.category) {
                        ForEach(FeedbackKind.allCases, id: \.self) { Text($0.title).tag($0) }
                    }.pickerStyle(.menu)
                    if let issue = draft.context.issue {
                        Label(issue.localizedTitle, systemImage: "exclamationmark.circle").foregroundStyle(Color.detailText)
                    }
                    let optional = draft.category == .problem && draft.context.issue != nil && draft.includeContext && !draft.wantsReply
                    TextField(optional ? String(localized: "Add a note (optional)") : draft.category == .problem ? String(localized: "What happened?") : String(localized: "Your message"),
                              text: $draft.message, axis: .vertical)
                        .lineLimit(3...10)
                }
            } footer: {
                Text(draft.request == nil ? String(localized: "A few words are enough. Please leave out health details, passwords and pairing codes.") :
                     String(localized: "Please leave out serial numbers, health details, passwords and pairing codes."))
                    .foregroundStyle(Color.detailText)
            }

            Section {
                Toggle("I’d like an email reply", isOn: $draft.wantsReply)
                    .onChange(of: draft.wantsReply) {
                        emptyLog = false
                        if draft.wantsReply {
                            draft.includeActivity = false
                            draft.includeDeveloperLogs = false
                            draft.includeScreens = false
                        }
                    }
                if draft.wantsReply {
                    TextField("Your email address", text: $draft.email)
                        .keyboardType(.emailAddress).textContentType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                }
            } footer: {
                Text(draft.wantsReply
                     ? String(localized: "Only your topic, message and email will be sent. Turn off replies to include a screenshot or technical details instead.")
                     : String(localized: "No email address will be sent. If you ask for a reply, attachments stay on this device."))
                    .foregroundStyle(Color.detailText)
            }

            #if OVERNIGHT_TEST
            if !draft.wantsReply, draft.request == nil, !BedsideBattery.shared.data.samples.isEmpty {
                Section {
                    Toggle(String(localized: "Include battery report"), isOn: Binding(
                        get: { draft.powerReport != nil },
                        set: { draft.powerReport = $0 ? BedsideBattery.shared.data.report : nil }
                    ))
                    if let power = draft.powerReport {
                        Text(power.components(separatedBy: "\nBattery is device-wide").first ?? power)
                            .monospacedDigit().font(.callout)
                    }
                } footer: {
                    Text(String(localized: "Includes battery, charging, screen brightness, heat, CPU and memory during Bedside mode. No clock times or therapy readings. You can check the details before sending."))
                }
            }
            #endif
            if !draft.wantsReply && draft.request != nil && !showingExtras {
                Section {
                    Button { showingExtras = true } label: {
                        Label("Add a screenshot or details", systemImage: "plus.circle")
                    }
                }
            } else if !draft.wantsReply {
                attachments
            }
            Section {
                if draft.report.message.unicodeScalars.count > 5000 {
                    Text("Shorten your message to fit 5,000 characters, including any report.")
                }
                if emptyLog {
                    Label("No eligible entries. Try reproducing the issue or choose another log.", systemImage: "exclamationmark.triangle")
                }
                if preparing {
                    ProgressView("Preparing logs…")
                } else {
                    Button("Review message") { prepareReview() }
                        .disabled(!draft.canSend || (!draft.wantsReply && photo != nil && draft.screenshotJPEG == nil))
                        .frame(maxWidth: .infinity, minHeight: 44).font(.headline)
                }
            } footer: {
                if support.canSubmit {
                    Text("Nothing is sent until you review and tap Send. Feedback is kept for up to 90 days. You can ask to have it deleted sooner.")
                        .foregroundStyle(Color.detailText)
                }
                PrivacyPolicyLink()
            }
        }
        .fitVerticalScroll()
        .scrollDismissesKeyboard(.interactively)
    }

    private func prepareReview() {
        guard !preparing else { return }
        preparing = true
        emptyLog = false
        let log = DeveloperLog.shared
        let detailed = draft.includeDeveloperLogs && !draft.wantsReply
        let activity = draft.includeActivity && !draft.wantsReply
        let steps = detailed ? (savedRecording ? log.entries : log.recentEntries()) : []
        let events = activity ? ActivityHistory.shared.diagnostics : []
        Task {
            let report = await draft.snapshot(activity: events, developer: steps)
            preparing = false
            if (detailed && report.developerLogs?.isEmpty != false) || (activity && report.logs?.isEmpty != false) {
                emptyLog = true
                return
            }
            preview = report
        }
    }

    private var attachments: some View {
        Section {
            Toggle(isOn: $draft.includeDeveloperLogs) {
                detail(String(localized: "Include detailed logs"), String(localized: "Recent steps, screens, processing counts, errors and timings can reveal app use and session lengths. No readings, names, addresses or credentials."))
            }
            .accessibilityIdentifier("feedback.includeLogs")
            if draft.includeDeveloperLogs {
                if !DeveloperLog.shared.entries.isEmpty {
                    Picker("Log source", selection: $savedRecording) {
                        Text("Recent steps").tag(false)
                        Text("Saved recording").tag(true)
                    }
                }
                if savedRecording && DeveloperLog.shared.storageError {
                    Text("Only entries available on this device can be included. Check them before sending.")
                } else if !savedRecording {
                    Text("Up to 2,000 steps from the last two hours stay in memory until the app closes. Use timed recording to keep steps across launches.").font(.footnote).foregroundStyle(Color.detailText)
                }
            }
            Toggle(isOn: $draft.includeContext) {
                detail(String(localized: "Where it happened"), draft.context.description)
            }
            Toggle(isOn: $draft.includeApp) {
                detail(String(localized: "App and device"), draft.app.description)
            }
            if !draft.screens.isEmpty {
                Toggle(isOn: $draft.includeScreens) {
                    detail(String(localized: "Recent screens"), screenList(draft.screens))
                }
            }
            if !ActivityHistory.shared.records.isEmpty {
                Toggle(isOn: $draft.includeActivity) {
                    detail(String(localized: "Include app logs"), String(localized: "Saved events with elapsed times, including session changes, connection types and errors. No readings, addresses or passwords."))
                }
                if draft.includeActivity && ActivityHistory.shared.storageError {
                    Text("Some earlier events couldn’t be loaded or saved. You can review all available entries before sending.")
                        .font(.subheadline).foregroundStyle(Color.detailText)
                }
            }
            if let jpeg = draft.screenshotJPEG {
                screenshot(jpeg)
                Button("Remove image", role: .destructive) { draft.screenshotJPEG = nil; photo = nil }
            } else if photo != nil {
                HStack {
                    ProgressView("Preparing image…")
                    Spacer()
                    Button("Cancel") { photo = nil }
                }
            } else {
                PhotosPicker(selection: $photo, matching: .images) {
                    Label("Add a screenshot", systemImage: "photo")
                }
                screenshotReminder
                if photoError { Text("Couldn’t open that image. Try another one.").foregroundStyle(Color.detailText) }
            }
        } header: {
            Text("What to include")
        } footer: {
            Text("Your CPAP report and Apple Health records aren’t attached automatically.")
                .foregroundStyle(Color.detailText)
        }
    }

    private var previewNotice: some View {
        Label("Preview only. This build can’t send feedback.", systemImage: "eye")
    }

    private func review(_ report: FeedbackReport) -> some View {
        List {
            if support.canSubmit {
                Section {
                    Label("This will go to Cole, the developer, through opensnooze.app.", systemImage: "paperplane")
                    Text(report.email == nil
                         ? String(localized: "No reply email is attached. Check that your message and any attachments don’t identify you.")
                         : String(localized: "Your email is included so Cole can reply. No files or technical details will be sent."))
                        .font(.callout).foregroundStyle(Color.detailText)
                }
            } else {
                previewNotice
            }
            Section(report.category.title) {
                if let power = draft.powerReport, report.email == nil {
                    if !draft.message.isEmpty { Text(verbatim: draft.message).textSelection(.enabled) }
                    NavigationLink("Review battery report") {
                        ScrollView { Text(verbatim: power).font(.callout.monospaced()).textSelection(.enabled).padding() }
                            .navigationTitle("Battery report")
                    }
                } else if !report.message.isEmpty { Text(verbatim: report.message).textSelection(.enabled) }
                if let email = report.email { detail(String(localized: "Reply to"), email) }
                if let context = report.context { detail(String(localized: "Where it happened"), context.description) }
                if let app = report.app { detail(String(localized: "App and device"), app.description) }
                if let screens = report.recentScreens { detail(String(localized: "Recent screens"), screenList(screens)) }
                if let logs = report.logs {
                    NavigationLink {
                        List(logs.indices, id: \.self) { index in
                            let entry = logs[index]
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.kind.localizedTitle).font(.headline)
                                if !entry.summary.isEmpty { Text(entry.summary) }
                                Text(FeedbackDraft.elapsed(entry.at)).font(.footnote.monospacedDigit()).foregroundStyle(Color.detailText)
                            }
                        }.navigationTitle("App logs · elapsed time").navigationBarTitleDisplayMode(.inline)
                    } label: {
                        detail(String(localized: "View all \(logs.count) log entries"), String(localized: "Includes intervals between events. Tap Edit to leave these out."))
                    }
                }
                if let entries = report.developerLogs {
                    LabeledContent("Log source", value: savedRecording ? String(localized: "Saved recording") : String(localized: "Recent steps"))
                    NavigationLink { DeveloperEntries(entries: entries, relative: true) } label: {
                        detail(String(localized: "View all \(entries.count) developer entries"), String(localized: "This includes elapsed times and screens. Tap Edit to leave these out."))
                    }
                }
                if let jpeg = report.screenshotJPEG { screenshot(jpeg) }
            }
            Section {
                if let failure {
                    Label(failure, systemImage: "exclamationmark.triangle")
                        .accessibilityAddTraits(.isStaticText)
                }
                if !support.canSubmit {
                    Button("Done") { dismiss() }.frame(maxWidth: .infinity, minHeight: 44)
                } else if sending {
                    ProgressView("Sending…").frame(maxWidth: .infinity, minHeight: 44)
                } else {
                    Button {
                        guard !sending else { return }
                        sending = true
                        failure = nil
                        Task { await send(report) }
                    } label: {
                        Label(failure == nil ? String(localized: "Send") : String(localized: "Try again"), systemImage: "paperplane.fill")
                            .font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                    }
                    if failure != nil {
                        Button(copied ? String(localized: "Report text copied") : String(localized: "Copy report text")) {
                            let fields = [report.category.title, report.message, report.email,
                                          report.context?.description, report.app?.description,
                                          report.recentScreens.map(screenList)]
                            UIPasteboard.general.setItems(
                                [[UTType.plainText.identifier: fields.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")]],
                                options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(600)])
                            copied = true
                        }
                        Link("Open the website feedback form", destination: URL(string: "https://opensnooze.app/feedback")!)
                        Text("Only your text and selected app details are copied. The website opens a blank form. Logs and images stay here.")
                            .font(.footnote).foregroundStyle(Color.detailText)
                    }
                }
            }
        }
        .fitVerticalScroll()
    }

    private func send(_ report: FeedbackReport) async {
        defer { sending = false }
        do {
            try await support.submit(report)
            sent = true
        } catch SupportAPI.Failure.tooLarge {
            failure = String(localized: "This message is too large. Tap Edit to remove the image or shorten your note.")
        } catch SupportAPI.Failure.invalidEmail {
            failure = String(localized: "Tap Edit to check your email address or turn off replies.")
        } catch SupportAPI.Failure.rateLimited {
            failure = String(localized: "Too many attempts. Please wait 10 minutes before trying again.")
        } catch SupportAPI.Failure.invalidReport {
            failure = String(localized: "The server couldn’t read this report. Tap Edit to check your details, or copy your message and use the website.")
        } catch SupportAPI.Failure.unavailable {
            failure = String(localized: "The feedback service isn’t available. Your message is still here. Copy it to keep a backup.")
        } catch let error as URLError where error.code == .notConnectedToInternet {
            failure = String(localized: "You’re offline. Your message is still here. Try again when you’re connected.")
        } catch {
            failure = String(localized: "We couldn’t confirm delivery. Your message is still here. Try again later.")
        }
    }

    private func detail(_ title: String, _ description: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            Text(verbatim: description).font(.subheadline).foregroundStyle(Color.detailText)
        }.fixedSize(horizontal: false, vertical: true).padding(.vertical, 4)
    }

    private func screenList(_ screens: [AppScreen]) -> String {
        screens.map(\.localizedTitle).joined(separator: " → ")
    }

    private var screenshotReminder: some View {
        Label("Don’t share identifying or medical information. Crop out names, faces, email addresses, serial numbers and sleep results.", systemImage: "hand.raised.fill")
            .font(.callout).foregroundStyle(Color.detailText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func screenshot(_ data: Data) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 320)
                    .accessibilityLabel("Selected image")
            }
            screenshotReminder
        }
    }

    // Encode pixels only. Never send the source file, its metadata or its name.
    private nonisolated static func prepareImage(_ data: Data) async -> Data? {
        guard data.count <= 25_000_000, let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                       kCGImageSourceCreateThumbnailWithTransform: true,
                       kCGImageSourceThumbnailMaxPixelSize: 1600] as CFDictionary
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { return nil }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.82] as CFDictionary)
        guard CGImageDestinationFinalize(destination), output.length <= 3_000_000 else { return nil }
        return output as Data
    }
}

private extension ReportContext {
    var description: String { [screen.localizedTitle, issue?.localizedTitle].compactMap { $0 }.joined(separator: " · ") }
}

private extension AppDetails {
    var description: String { release + " · " + system }
}
