import Foundation
import CryptoKit
import MonitorSecurity

struct FirmwareAnalysisReport: Codable {
    let fileName: String
    let fileSize: Int64
    let sha256: String
    let productVersion: String?
    let buildVersion: String?
    let supportedProductTypes: [String]
    let analyzedAt: Date
    var archiveIntegrityValid: Bool?
}

enum FirmwareAnalyzerError: LocalizedError {
    case invalidIPSW
    case unzipUnavailable
    case manifestMissing
    case manifestTooLarge
    case invalidManifest
    case archiveInvalid

    var errorDescription: String? {
        switch self {
        case .invalidIPSW:
            "Seleziona un file IPSW locale esistente."
        case .unzipUnavailable:
            "Lo strumento di lettura ZIP di macOS non è disponibile."
        case .manifestMissing:
            "BuildManifest.plist non è presente nell’IPSW."
        case .manifestTooLarge:
            "Il manifest supera il limite di sicurezza per l’analisi."
        case .invalidManifest:
            "BuildManifest.plist non contiene metadati riconosciuti."
        case .archiveInvalid:
            "Il test dell’archivio ZIP non è riuscito."
        }
    }
}

struct FirmwareAnalyzerService {
    private let unzipPath = "/usr/bin/unzip"

    func analyze(_ file: URL) async throws -> FirmwareAnalysisReport {
        guard file.pathExtension.lowercased() == "ipsw",
              FileManager.default.fileExists(atPath: file.path) else {
            throw FirmwareAnalyzerError.invalidIPSW
        }

        return try await Task.detached(priority: .utility) {
            let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
            let fileSize = (attributes[.size] as? NSNumber)?.int64Value ?? 0
            let manifestData = try Self.readManifest(from: file, unzipPath: unzipPath)
            let manifest = try FirmwareManifestParser.parse(manifestData)
            let digest = try Self.sha256(of: file)
            return FirmwareAnalysisReport(
                fileName: file.lastPathComponent,
                fileSize: fileSize,
                sha256: digest,
                productVersion: manifest.productVersion,
                buildVersion: manifest.buildVersion,
                supportedProductTypes: manifest.supportedProductTypes,
                analyzedAt: Date(),
                archiveIntegrityValid: nil
            )
        }.value
    }

    func verifyArchive(_ file: URL) async throws {
        guard file.pathExtension.lowercased() == "ipsw",
              FileManager.default.fileExists(atPath: file.path) else {
            throw FirmwareAnalyzerError.invalidIPSW
        }
        guard FileManager.default.isExecutableFile(atPath: unzipPath) else {
            throw FirmwareAnalyzerError.unzipUnavailable
        }

        try await Task.detached(priority: .utility) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: unzipPath)
            process.arguments = ["-t", file.path]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            process.standardInput = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else {
                throw FirmwareAnalyzerError.archiveInvalid
            }
        }.value
    }

    private static func readManifest(from file: URL, unzipPath: String) throws -> Data {
        guard FileManager.default.isExecutableFile(atPath: unzipPath) else {
            throw FirmwareAnalyzerError.unzipUnavailable
        }

        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: unzipPath)
        process.arguments = ["-p", file.path, "BuildManifest.plist"]
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            throw FirmwareAnalyzerError.manifestMissing
        }

        let output = pipe.fileHandleForReading
        let maximumSize = 16 * 1024 * 1024
        var data = Data()
        do {
            while let chunk = try output.read(upToCount: 64 * 1024), !chunk.isEmpty {
                guard data.count <= maximumSize - chunk.count else {
                    process.terminate()
                    output.closeFile()
                    process.waitUntilExit()
                    throw FirmwareAnalyzerError.manifestTooLarge
                }
                data.append(chunk)
            }
        } catch {
            if process.isRunning { process.terminate() }
            output.closeFile()
            process.waitUntilExit()
            throw error
        }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw FirmwareAnalyzerError.manifestMissing
        }
        return data
    }

    private static func sha256(of file: URL) throws -> String {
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
