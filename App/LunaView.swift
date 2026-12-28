import SwiftUI
import PhotosUI
import CoreImage
import ImageIO
#if !targetEnvironment(macCatalyst)
import AVFoundation
import VisionKit
#endif

extension LunaModel {
    var connection: Connection { self == .g3x ? .luna : .lunaBPAP }
}

struct LunaButtons: View {
    let library: Library

    var body: some View {
        ForEach(LunaModel.allCases, id: \.self) { model in
            Button(model.source.localizedLabel, systemImage: "qrcode.viewfinder") {
                library.connection = model.connection
            }
        }
    }
}

struct LunaPressureNotice: View {
    var body: some View {
        Link(destination: URL(string: "https://www.reacthealth.com/blog/post/medical-device-correction-update")!) {
            Label("Some 30VT units can report incorrect pressures with Targeted VT enabled. Read the React Health notice.",
                  systemImage: "exclamationmark.triangle")
                .font(.footnote).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct LunaView: View {
    let library: Library
    let model: LunaModel
    let received: (Archive) -> Void
    @State private var scan = LunaQR()
    @State private var photo: PhotosPickerItem?
    @State private var camera = false
    @State private var photoAfterCamera = false
    @State private var choosePhoto = false
    @State private var problem: String?
    @State private var report: Archive?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                ZStack(alignment: .bottomTrailing) {
                    MachineArt(model: model.modelType).frame(width: 210, height: 142)
                        .shadow(color: .black.opacity(0.4), radius: 9, y: 7)
                    Image(systemName: "qrcode").font(.system(size: 38, weight: .medium))
                        .padding(10).foregroundStyle(.black).background(.white, in: .rect(cornerRadius: 14))
                        .rotationEffect(.degrees(7)).offset(x: 8)
                }.accessibilityHidden(true)
                Text("Scan iCode QR+").font(.system(.title, design: .rounded, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 18) {
                    step(1, "In standby, turn the dial to Report and press it.")
                    if model == .bpap {
                        step(2, "Open iCode QR/QR+ if shown, then select iCode QR+.")
                    } else {
                        step(2, "Select iCode QR+ and keep the whole code in view.")
                    }
                    step(3, "If the screen shows several codes, scan each one.")
                }.padding(18).background(Color(bedside: 0x182C46), in: .rect(cornerRadius: 21))
                if let report {
                    Label("Ready to review", systemImage: "checkmark.circle.fill").foregroundStyle(Color.seafoam)
                    Button("Review import") { received(report) }.primaryAction()
                } else {
                    if scan.count > 0 { progress }
                    if let problem { Text(problem).foregroundStyle(.white.opacity(0.88)) }
                    if photo != nil { ProgressView("Reading screenshots…") }
                    #if !targetEnvironment(macCatalyst)
                    Button {
                        problem = nil
                        camera = true
                    } label: {
                        Label("Scan iCode QR+", systemImage: "qrcode.viewfinder")
                            .font(.headline).frame(maxWidth: .infinity, minHeight: 36)
                    }.primaryAction().disabled(photo != nil)
                    #endif
                    Button { choosePhoto = true } label: {
                        Label("Choose QR+ photo", systemImage: "photo")
                            .font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                            .background(.white.opacity(0.10), in: .rect(cornerRadius: 16))
                    }.disabled(photo != nil)
                }
                if scan.count > 0 {
                    Button("Start again") { reset() }.disabled(photo != nil)
                }
                Label("Read on this device. OpenSnooze saves only daily summaries.", systemImage: "lock.fill")
                    .font(.footnote).foregroundStyle(.white.opacity(0.88))
                if library.lunaReminder?.model == model {
                    LunaReminderToggle(library: library).padding().background(Color(bedside: 0x182C46), in: .rect(cornerRadius: 20))
                    if NotificationSettings.shared.issue != nil { NotificationIssue().panel() }
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: 500).padding(20).frame(maxWidth: .infinity)
        }
        .foregroundStyle(.white)
        .background(NightSky().ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .photosPicker(isPresented: $choosePhoto, selection: $photo, matching: .images)
        .task(id: photo) {
            guard let photo else { return }
            defer { self.photo = nil }
            guard let data = try? await photo.loadTransferable(type: Data.self),
                  let text = await Self.readPhoto(data), !Task.isCancelled else {
                problem = String(localized: "Couldn’t read iCode QR+. Try a clearer view of the entire code.")
                return
            }
            _ = accept(text)
        }
        #if !targetEnvironment(macCatalyst)
        .sheet(isPresented: $camera, onDismiss: {
            if photoAfterCamera {
                photoAfterCamera = false
                choosePhoto = true
            }
        }) {
            LunaCamera(choosePhoto: $photoAfterCamera) { text in
                if accept(text) { camera = false; return true }
                return false
            } status: {
                if scan.count > 0 { progress }
                if let problem { Text(problem) }
                else { Text("Select iCode QR+ and keep the whole code in view.") }
            }
        }
        #endif
    }

    private func step(_ number: Int, _ title: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(verbatim: String(number)).bold().foregroundStyle(Color.seafoam)
                .frame(width: 30, height: 30).background(Color.seafoam.opacity(0.14), in: .circle)
            Text(title).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
        }.accessibilityElement(children: .combine)
    }

    private var progress: some View {
        ProgressView(value: Double(scan.count), total: Double(scan.expected)) {
            Text("QR+ · \(scan.count) / \(scan.expected)").monospacedDigit()
        }.tint(.seafoam)
    }

    private func reset() {
        scan = LunaQR()
        report = nil
        problem = nil
    }

    private func accept(_ text: String?) -> Bool {
        guard report == nil else { return true }
        do {
            guard let text else { throw LunaQR.Problem.invalid }
            let added = try scan.add(text)
            problem = added ? nil : String(localized: "Already scanned. Show the next code.")
            if scan.complete {
                report = try scan.archive(model: model)
                return true
            }
        } catch LunaQR.Problem.mixed {
            problem = String(localized: "Use codes from the same report or start again.")
        } catch LunaQR.Problem.empty {
            if scan.complete { reset() }
            problem = String(localized: "No therapy nights found.")
        } catch {
            if scan.complete { reset() }
            problem = String(localized: "Unsupported code. Choose iCode QR+ on your Luna.")
        }
        return false
    }

    private nonisolated static func readPhoto(_ data: Data) async -> String? {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                       kCGImageSourceCreateThumbnailWithTransform: true,
                       kCGImageSourceThumbnailMaxPixelSize: 2600] as CFDictionary
        guard data.count <= 32 << 20, let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options),
              let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil,
                                        options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]) else { return nil }
        let codes = detector.features(in: CIImage(cgImage: image))
        guard codes.count == 1 else { return nil }
        return (codes.first as? CIQRCodeFeature)?.messageString
    }
}

#if !targetEnvironment(macCatalyst)
private struct LunaCamera<Status: View>: View {
    @Binding var choosePhoto: Bool
    let received: (String?) -> Bool
    @ViewBuilder let status: () -> Status
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.openURL) private var openURL
    @State private var ready: Bool?

    var body: some View {
        NavigationStack {
            Group {
                if ready == true, phase == .active {
                    QRReader(received: received, unavailable: { ready = false })
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            VStack(spacing: 12) { status() }
                                .font(.headline).multilineTextAlignment(.center)
                                .padding().frame(maxWidth: .infinity).background(.regularMaterial)
                        }
                } else if ready == false {
                    let denied = AVCaptureDevice.authorizationStatus(for: .video) == .denied
                    ContentUnavailableView {
                        Label(denied ? String(localized: "Camera access is off") : String(localized: "Camera unavailable"),
                              systemImage: "camera.fill")
                    } actions: {
                        if denied { Button("Open Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) } }
                        Button("Choose QR+ photo") { choosePhoto = true; dismiss() }
                    }
                } else { ProgressView("Opening camera…") }
            }
            .navigationTitle("Scan iCode QR+").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }.task(id: phase) {
            guard phase == .active else { ready = nil; return }
            guard DataScannerViewController.isSupported else { ready = false; return }
            if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
                _ = await AVCaptureDevice.requestAccess(for: .video)
            }
            guard !Task.isCancelled else { return }
            ready = AVCaptureDevice.authorizationStatus(for: .video) == .authorized && DataScannerViewController.isAvailable
        }
    }
}
#endif

struct LunaReminderToggle: View {
    let library: Library
    private let settings = NotificationSettings.shared
    @State private var saving = false

    var body: some View {
        Toggle(isOn: Binding(get: { settings.lunaEnabled }, set: { enabled in
            saving = true
            Task {
                await settings.setLunaReminder(enabled, library: library)
                saving = false
            }
        })) {
            Label("Weekly Luna scan reminder", systemImage: "bell.badge")
                .multilineTextAlignment(.leading)
        }.disabled(saving)
    }
}
