import Foundation

enum LocalFile {
    static func prepare(_ directory: URL) throws {
        let manager = FileManager.default
        #if targetEnvironment(macCatalyst) || os(macOS)
        try manager.createDirectory(at: directory, withIntermediateDirectories: true,
                                    attributes: [.posixPermissions: 0o700])
        #else
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        #endif
        #if os(iOS)
        var dir = directory
        var fields = URLResourceValues()
        fields.isExcludedFromBackup = true
        try dir.setResourceValues(fields)
        #endif
    }

    /// Catalyst runs inside the Mac sandbox. Requesting iOS Complete protection
    /// there can fail when Foundation creates the temporary file for an atomic save.
    static func options(_ protection: Data.WritingOptions = .completeFileProtection) -> Data.WritingOptions {
        #if os(iOS) && !targetEnvironment(macCatalyst)
        [.atomic, protection]
        #else
        .atomic
        #endif
    }

    /// Short-lived queued updates and diagnostic events can be written while locked.
    static func save(_ value: some Encodable, to file: URL) throws {
        try prepare(file.deletingLastPathComponent())
        try JSONEncoder().encode(value).write(to: file, options: options(.completeFileProtectionUntilFirstUserAuthentication))
    }
}
