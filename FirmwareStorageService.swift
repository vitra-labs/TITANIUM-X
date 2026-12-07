import Foundation
import CryptoKit

struct FirmwareLibraryEntry: Codable, Identifiable, Hashable {
    let path: String
    let fileSize: Int64
    let modifiedAt: Date?
    var sha256: String?

    var id: String { path }
    var fileName: String { URL(fileURLWithPath: path).lastPathComponent }
}

struct FirmwareStorageService {
    func scan(directory: URL) async throws -> [FirmwareLibraryEntry] {
        try await Task.detached(priority: .utility) {
            try Self.scanSynchronously(directory: directory)
        }.value
    }

    func sha256(of file: URL) async throws -> String {
        try await Task.detached(priority: .utility) {
            try Self.sha256Synchronously(of: file)
        }.value
    }

    private static func scanSynchronously(directory: URL) throws -> [FirmwareLibraryEntry] {
        let manager = FileManager.default
        guard let enumerator = manager.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            throw FirmwareStorageError.cannotReadDirectory
        }

        var entries: [FirmwareLibraryEntry] = []
        while let item = enumerator.nextObject() {
            guard let file = item as? URL, file.pathExtension.lowercased() == "ipsw" else { continue }
            let values = try file.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey])
            guard values.isRegularFile == true else { continue }
            let fileSize = Int64(values.fileSize ?? 0)
            guard fileSize > 0 else { continue }
            entries.append(FirmwareLibraryEntry(
                path: file.path,
                fileSize: fileSize,
                modifiedAt: values.contentModificationDate,
                sha256: nil
            ))
        }
        return entries.sorted { $0.fileName.localizedStandardCompare($1.fileName) == .orderedAscending }
    }

    private static func sha256Synchronously(of file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let data = handle.readData(ofLength: 1024 * 1024)
            if data.isEmpty { break }
            hasher.update(data: data)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

enum FirmwareStorageError: LocalizedError {
    case cannotReadDirectory

    var errorDescription: String? {
        "Impossibile leggere la cartella selezionata."
    }
}
