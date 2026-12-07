import Foundation

enum FirmwareInstallMode: String, CaseIterable, Identifiable {
    case update
    case restore

    var id: String { rawValue }
    var command: String { rawValue }
}

enum FirmwareInstallError: LocalizedError {
    case configuratorToolsMissing
    case invalidFirmware
    case missingDeviceIdentifier
    case commandFailed(String)

    var errorDescription: String? {
        switch self {
        case .configuratorToolsMissing:
            "cfgutil non è disponibile. Installa Apple Configurator e scegli Configurator > Install Automation Tools."
        case .invalidFirmware:
            "È necessario un file IPSW locale e scaricato completamente."
        case .missingDeviceIdentifier:
            "Non è stato possibile leggere l’identificativo hardware del dispositivo."
        case .commandFailed(let details):
            details.isEmpty ? "Apple Configurator non è riuscito a installare il firmware." : details
        }
    }
}

struct FirmwareInstallService {
    private let toolPaths = [
        "/usr/local/bin/cfgutil",
        "/opt/homebrew/bin/cfgutil",
        "/Applications/Apple Configurator.app/Contents/MacOS/cfgutil",
        "/Applications/Apple Configurator 2.app/Contents/MacOS/cfgutil"
    ]

    var isAvailable: Bool {
        toolPaths.contains { FileManager.default.isExecutableFile(atPath: $0) }
    }

    func install(_ firmware: URL, onECID ecid: String?, mode: FirmwareInstallMode) async throws -> String {
        let firmwareValues = try? firmware.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard firmware.pathExtension.lowercased() == "ipsw",
              firmwareValues?.isRegularFile == true,
              let fileSize = firmwareValues?.fileSize,
              fileSize > 0 else {
            throw FirmwareInstallError.invalidFirmware
        }
        guard let ecid, !ecid.isEmpty,
              ecid.allSatisfy({ $0.isNumber || ("abcdefABCDEFx".contains($0)) }) else {
            throw FirmwareInstallError.missingDeviceIdentifier
        }
        guard let executable = toolPaths.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            throw FirmwareInstallError.configuratorToolsMissing
        }

        let arguments = ["--ecid", ecid, "--progress", mode.command, "-I", firmware.path]
        return try await Task.detached(priority: .userInitiated) {
            try Self.run(executable: URL(fileURLWithPath: executable), arguments: arguments)
        }.value
    }

    private static func run(executable: URL, arguments: [String]) throws -> String {
        do {
            let result = try ExternalProcessRunner.run(
                executable: executable,
                arguments: arguments,
                timeout: 30 * 60
            )
            guard result.terminationStatus == 0 else {
                throw FirmwareInstallError.commandFailed(result.output)
            }
            return result.output
        } catch {
            if let installError = error as? FirmwareInstallError { throw installError }
            throw FirmwareInstallError.commandFailed(error.localizedDescription)
        }
    }
}

struct FirmwareBackupService {
    private let toolPaths = [
        "/opt/homebrew/bin/idevicebackup2",
        "/usr/local/bin/idevicebackup2",
        "/opt/local/bin/idevicebackup2"
    ]

    var isAvailable: Bool {
        toolPaths.contains { FileManager.default.isExecutableFile(atPath: $0) }
    }

    func createFullBackup(for deviceIdentifier: String, in directory: URL) async throws -> String {
        guard deviceIdentifier.allSatisfy({ $0.isNumber || ("abcdefABCDEF-".contains($0)) }),
              !deviceIdentifier.isEmpty else {
            throw FirmwareInstallError.missingDeviceIdentifier
        }
        guard let executable = toolPaths.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            throw FirmwareBackupError.toolMissing
        }
        let arguments = ["-u", deviceIdentifier, "backup", "--full", directory.path]
        return try await Task.detached(priority: .userInitiated) {
            try Self.run(executable: URL(fileURLWithPath: executable), arguments: arguments)
        }.value
    }

    private static func run(executable: URL, arguments: [String]) throws -> String {
        do {
            let result = try ExternalProcessRunner.run(
                executable: executable,
                arguments: arguments,
                timeout: 12 * 60 * 60
            )
            guard result.terminationStatus == 0 else {
                throw FirmwareBackupError.commandFailed(result.output)
            }
            return result.output
        } catch {
            if let backupError = error as? FirmwareBackupError { throw backupError }
            throw FirmwareBackupError.commandFailed(error.localizedDescription)
        }
    }
}

enum FirmwareBackupError: LocalizedError {
    case toolMissing
    case commandFailed(String)

    var errorDescription: String? {
        switch self {
        case .toolMissing:
            return "idevicebackup2 non è disponibile. Installa libimobiledevice con Homebrew."
        case .commandFailed(let details):
            return details.isEmpty ? "Il backup iPhone non è riuscito." : details
        }
    }
}
