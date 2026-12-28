#if !targetEnvironment(macCatalyst)
import AVFoundation
import SwiftUI
import VisionKit

struct HomeAssistantScanner: View {
    let scanned: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @State private var camera: Camera = .checking
    @State private var wrongCode = false

    private enum Camera { case checking, ready, denied, unavailable }

    var body: some View {
        NavigationStack {
            Group {
                switch camera {
                case .checking:
                    ProgressView("Opening camera…")
                case .ready:
                    QRReader { code in
                        guard phase == .active else { return false }
                        if let address = code.flatMap(HomeSettings.pairingAddress(from:)) {
                            ActivityHistory.shared.log(.qr, .succeeded)
                            scanned(address)
                            return true
                        }
                        if !wrongCode { ActivityHistory.shared.log(.qr, .invalid); wrongCode = true }
                        return false
                    } unavailable: {
                        ActivityHistory.shared.log(.qr, .unavailable)
                        camera = .unavailable
                    }
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        Text(wrongCode
                             ? String(localized: "This code needs a secure Home Assistant link. Check for https:// or tap Cancel and paste the secure webhook address.")
                             : String(localized: "Point the camera at the OpenSnooze QR code in Home Assistant."))
                            .font(.headline).multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity).padding().background(.regularMaterial)
                    }
                case .denied, .unavailable:
                    ContentUnavailableView {
                        Label(camera == .denied ? String(localized: "Camera access is off") : String(localized: "Camera unavailable"),
                              systemImage: "camera.fill")
                    } description: {
                        Text(camera == .denied
                             ? String(localized: "Allow camera access in Settings to scan, or paste the address from Home Assistant.")
                             : String(localized: "You can still connect. Copy the address beside the QR code in Home Assistant and paste it here."))
                    } actions: {
                        if camera == .denied {
                            Button("Open Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                                .primaryAction()
                        }
                        Button("Enter manually") { dismiss() }
                    }
                }
            }
            .navigationTitle("Scan QR code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
            }
        }
        .task(id: phase) {
            guard phase == .active else { camera = .checking; return }
            guard DataScannerViewController.isSupported else { camera = .unavailable; return }
            if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
                _ = await AVCaptureDevice.requestAccess(for: .video)
            }
            guard !Task.isCancelled else { return }
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized:
                camera = DataScannerViewController.isAvailable ? .ready : .unavailable
            case .denied: camera = .denied
            default: camera = .unavailable
            }
        }
    }
}

struct QRReader: UIViewControllerRepresentable {
    let received: (String?) -> Bool
    let unavailable: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr])],
            qualityLevel: .accurate, recognizesMultipleItems: false, isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        Task { @MainActor [weak scanner] in
            guard let scanner, scanner.delegate != nil else { return }
            do { try scanner.startScanning() }
            catch { unavailable() }
        }
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        context.coordinator.reader = self
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.delegate = nil
        scanner.stopScanning()
    }

    @MainActor final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var reader: QRReader
        init(_ reader: QRReader) { self.reader = reader }

        func dataScanner(_ scanner: DataScannerViewController, didAdd items: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            read(items, scanner)
        }

        // Some screens cycle codes without leaving the camera frame.
        func dataScanner(_ scanner: DataScannerViewController, didUpdate items: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            read(items, scanner)
        }

        private var previous: String?
        private func read(_ items: [RecognizedItem], _ scanner: DataScannerViewController) {
            guard scanner.delegate != nil, case let .barcode(code) = items.first,
                  let payload = code.payloadStringValue, payload != previous else { return }
            previous = payload
            if reader.received(payload) {
                scanner.delegate = nil
                scanner.stopScanning()
            }
        }

        func dataScanner(_ scanner: DataScannerViewController,
                         becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            reader.unavailable()
        }
    }
}
#endif
