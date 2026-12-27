import Foundation

#if targetEnvironment(macCatalyst) || os(macOS)
@objc(SnoozeDesktopInterface) @MainActor protocol DesktopInterface: NSObjectProtocol {
    init()
    func update(title: String?, lines: [String], open: String)
    func save(_ data: Data, name: String, reveal: String)
    func printPDF(_ data: Data)
    func restoreFrame()
}
#endif
