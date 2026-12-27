import AppKit
import PDFKit

@objc(SnoozeDesktop) final class Desktop: NSObject, DesktopInterface {
    override init() { super.init() }
    private var item: NSStatusItem?
    private let popover = NSPopover()
    private weak var mainWindow: NSWindow?

    func restoreFrame() {
        guard mainWindow == nil, let window = NSApp.mainWindow else { return }
        mainWindow = window
        window.setFrameAutosaveName("OpenSnooze Main")
    }

    func update(title: String?, lines: [String], open: String) {
        guard let title else {
            popover.close()
            popover.contentViewController = nil
            if let item { NSStatusBar.system.removeStatusItem(item) }
            item = nil
            return
        }
        if item == nil { item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength) }
        item?.button?.image = NSImage(systemSymbolName: "moon.stars.fill", accessibilityDescription: "OpenSnooze")
        item?.button?.imagePosition = .imageLeading
        item?.button?.title = " " + title
        item?.button?.target = self
        item?.button?.action = #selector(toggle)
        popover.behavior = .transient
        let view = NSStackView()
        view.orientation = .vertical
        view.alignment = .leading
        view.spacing = 8
        view.edgeInsets = NSEdgeInsets(top: 16, left: 18, bottom: 16, right: 18)
        for (index, line) in lines.enumerated() {
            let label = NSTextField(labelWithString: line)
            label.font = index == 0 ? .boldSystemFont(ofSize: 15) : .monospacedDigitSystemFont(ofSize: 14, weight: .regular)
            view.addArrangedSubview(label)
        }
        view.addArrangedSubview(NSButton(title: open, target: self, action: #selector(show)))
        let controller = NSViewController()
        controller.view = view
        controller.preferredContentSize = view.fittingSize
        popover.contentViewController = controller
    }

    @objc private func toggle() {
        guard let button = item?.button else { return }
        if popover.isShown { popover.performClose(nil) }
        else { popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY) }
    }

    @objc private func show() {
        popover.close()
        NSApp.activate()
        if let mainWindow {
            mainWindow.makeKeyAndOrderFront(nil)
        } else {
            NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: .init(), completionHandler: nil)
        }
    }

    func save(_ data: Data, name: String, reveal: String) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.canCreateDirectories = true
        let check = NSButton(checkboxWithTitle: reveal, target: nil, action: nil)
        check.sizeToFit()
        panel.accessoryView = check
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url, options: .atomic)
            if check.state == .on { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        } catch { NSApp.presentError(error) }
    }

    func printPDF(_ data: Data) {
        guard let document = PDFDocument(data: data),
              let job = document.printOperation(for: .shared, scalingMode: .pageScaleToFit, autoRotate: true) else { return }
        job.showsPrintPanel = true
        job.printPanel.options.insert(.showsPreview)
        job.run()
    }
}
