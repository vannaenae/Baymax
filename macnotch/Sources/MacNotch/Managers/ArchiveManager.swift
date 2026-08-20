import Foundation

/// Zip/unzip via the stock system `/usr/bin/zip` and `/usr/bin/ditto`
/// binaries — no third-party compression library needed.
enum ArchiveManager {
    static func zip(_ urls: [URL], to destination: URL) throws {
        guard let firstParent = urls.first?.deletingLastPathComponent() else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        process.currentDirectoryURL = firstParent
        process.arguments = ["-r", destination.path] + urls.map(\.lastPathComponent)
        try process.run()
        process.waitUntilExit()
    }

    static func unzip(_ archive: URL, to destinationFolder: URL) throws {
        try FileManager.default.createDirectory(at: destinationFolder, withIntermediateDirectories: true)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-x", "-k", archive.path, destinationFolder.path]
        try process.run()
        process.waitUntilExit()
    }
}
