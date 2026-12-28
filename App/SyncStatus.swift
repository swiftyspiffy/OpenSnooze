import SwiftUI

struct SyncStatus: View {
    enum Source { case airSense, micro, dreamStation, travelPAP, server }
    let title: String
    var source = Source.airSense
    var connecting = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                machine.frame(width: 62, height: 44)
                TimelineView(.animation(minimumInterval: 1 / 18, paused: reduceMotion || phase != .active)) { tick in
                    HStack(spacing: 7) {
                        ForEach(0..<5, id: \.self) { i in
                            let beat = sin(tick.date.timeIntervalSinceReferenceDate * 4.5 - Double(i))
                            Circle().fill(Color.lagoon)
                                .frame(width: 7, height: 7)
                                .scaleEffect(reduceMotion ? 1 : 0.9 + 0.24 * beat)
                                .opacity(reduceMotion ? 0.8 : 0.64 + beat * 0.34)
                        }
                    }
                }
                Image(systemName: UIDevice.current.deviceSymbol)
                    .font(.system(size: 38, weight: .medium)).foregroundStyle(Color.lagoon)
            }
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            Text(title).font(.headline).multilineTextAlignment(.center)
            TransferSteps(stage: connecting ? 0 : 1)
        }.frame(maxWidth: .infinity).padding(.vertical, 6)
    }

    @ViewBuilder private var machine: some View {
        switch source {
        case .airSense: MachineArt(model: "airsense_11")
        case .travelPAP: MachineArt(model: TravelPAP.modelType)
        case .dreamStation: MachineArt(model: DreamStationLog.model)
        case .micro: MachineArt(model: "transcend_micro")
        case .server:
            Image(systemName: "server.rack").font(.largeTitle).foregroundStyle(Color.lagoon)
        }
    }
}

/// Observe the touched pane without claiming the tap from a List row or a control.
struct NoticeLocation: UIGestureRecognizerRepresentable {
    let enabled: Bool
    @Binding var point: CGPoint?

    final class Observer: NSObject, UIGestureRecognizerDelegate {
        let point: Binding<CGPoint?>

        init(_ point: Binding<CGPoint?>) { self.point = point }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            point.wrappedValue = touch.location(in: touch.window)
            return false
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Observer { Observer($point) }

    func makeUIGestureRecognizer(context: Context) -> UITapGestureRecognizer {
        let tap = UITapGestureRecognizer()
        tap.delegate = context.coordinator
        tap.isEnabled = enabled
        return tap
    }

    func updateUIGestureRecognizer(_ recognizer: UITapGestureRecognizer, context: Context) {
        recognizer.isEnabled = enabled
    }
}

/// Only a committed import can issue this acknowledgement. A successful read still needs review.
struct SaveNotice: View {
    let library: Library
    let open: (ReportDestination) -> Void
    private var receipt: Library.Receipt? { library.receipt }
    @State private var undoing = false
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var visible = false
    @State private var confirmed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if visible, let receipt {
                VStack(spacing: 6) {
                    HStack {
                        Label {
                            Text(receipt.message)
                        } icon: {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.seafoam)
                                .symbolEffect(.bounce, options: .nonRepeating, value: confirmed)
                        }.font(.headline)
                        if receipt.imported != nil {
                            Spacer(minLength: 4)
                            Button("Close", systemImage: "xmark.circle.fill") { visible = false }
                                .labelStyle(.iconOnly).frame(width: 44, height: 44)
                        }
                    }
                    if let target = receipt.imported {
                        HStack(spacing: 16) {
                            Button("View imported nights") { visible = false; open(target) }
                            if let undo = library.undoImport {
                                Spacer(minLength: 0)
                                Button("Undo") { undoing = true }
                                    .confirmationDialog("Undo the last import from \(undo.source.localizedLabel)?",
                                                        isPresented: $undoing, titleVisibility: .visible) {
                                        Button("Undo import", role: .destructive) { library.undoLastImport() }
                                    } message: {
                                        Text("Restore the reports on this device to just before this import. This removes equipment entries for newly added machines. Copies already sent or synced can’t be recalled and may sync back.")
                                    }
                            }
                        }.frame(minHeight: 44).font(.subheadline.bold()).tint(.white)
                    }
                }
                .foregroundStyle(.white).tint(.white)
                .padding(.vertical, receipt.imported == nil ? 13 : 5).padding(.horizontal, 18)
                .frame(maxWidth: receipt.imported == nil ? nil : 440)
                .background(Color.dusk, in: .rect(cornerRadius: 22)).shadow(radius: 5, y: 2)
                .padding(.horizontal).padding(.bottom, 12)
                .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .allowsHitTesting(visible && receipt?.imported != nil)
        .task(id: receipt?.date) {
            visible = false
            confirmed = false
            guard let receipt, Date.now.timeIntervalSince(receipt.date) < 5 else { return }
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.24)) { visible = true }
            AccessibilityNotification.Announcement(receipt.message).post()
            try? await Task.sleep(for: .milliseconds(240))
            guard !Task.isCancelled else { return }
            if !reduceMotion { confirmed = true }
            if voiceOver && receipt.imported != nil { return }
            try? await Task.sleep(for: .seconds(receipt.imported == nil ? 3 : 9))
            if undoing { return }
            if !Task.isCancelled { withAnimation { visible = false } }
        }
    }
}

struct TransferSteps: View {
    let stage: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var size
    private let titles = [String(localized: "Connect"), String(localized: "Read"), String(localized: "Review"), String(localized: "Save")]
    var body: some View {
        if size.isAccessibilitySize {
            Text("Step \(stage + 1) of 4 · \(titles[stage])").font(.callout)
        } else {
            HStack(alignment: .top, spacing: 4) {
                ForEach(titles.indices, id: \.self) { index in
                    VStack(spacing: 5) {
                        Capsule().fill(index <= stage ? Color.lagoon : Color.secondary.opacity(0.24))
                            .frame(height: 5)
                            .opacity(index == stage ? 0.8 : 1)
                            .overlay {
                                if !reduceMotion && index == stage {
                                    Capsule().fill(Color.lagoon).phaseAnimator([false, true]) { content, on in
                                        content.opacity(on ? 1 : 0.2)
                                    }
                                }
                            }
                        Text(titles[index]).font(.caption.weight(index == stage ? .bold : .regular))
                    }.frame(maxWidth: .infinity)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Step \(stage + 1) of 4. \(titles[stage])")
            .animation(reduceMotion ? nil : .easeInOut, value: stage)
        }
    }
}
