import Foundation

struct ConnectedAppleDevice: Identifiable, Hashable {
    let id: String
    let ecid: String?
    let name: String
    let productType: String?
    let systemVersion: String?
    let buildVersion: String?
    let currentCapacity: Int?
    let batteryHealth: Int?
    let cycleCount: Int?
    let isCharging: Bool?
    let storageTotalBytes: Int64?
    let storageAvailableBytes: Int64?
}

enum DeviceDiagnosticsError: LocalizedError {
    case toolNotInstalled
    case noDevice
    case commandFailed(String)
    case invalidOutput

    var errorDescription: String? {
        switch self {
        case .toolNotInstalled:
            return "Libimobiledevice non è installato. Installa il pacchetto con Homebrew: brew install libimobiledevice"
        case .noDevice:
            return "Nessun iPhone rilevato via USB. Sblocca il dispositivo, collegalo con un cavo dati e autorizza il Mac."
        case .commandFailed(let details):
            return details.isEmpty ? "La comunicazione con il dispositivo non è riuscita. Sblocca l'iPhone e autorizza questo Mac." : details
        case .invalidOutput:
            return "Il dispositivo ha restituito dati diagnostici in un formato non riconosciuto."
        }
    }
}

/// Read-only diagnostics through the optional open-source libimobiledevice command line tools.
/// No serial number or UDID is shown in the interface.
struct DeviceDiagnosticsService {
    private let toolDirectoryCandidates = [
        "/opt/homebrew/bin",
        "/usr/local/bin",
        "/opt/local/bin"
    ]

    func inspectConnectedDevices() async throws -> [ConnectedAppleDevice] {
        let paths = toolDirectoryCandidates
        return try await Task.detached(priority: .utility) {
            guard let ideviceID = Self.executable(named: "idevice_id", in: paths),
                  let ideviceInfo = Self.executable(named: "ideviceinfo", in: paths) else {
                throw DeviceDiagnosticsError.toolNotInstalled
            }

            let ideviceDiagnostics = Self.executable(named: "idevicediagnostics", in: paths)
            let deviceIDs = try Self.run(ideviceID, arguments: ["-l"])
                .split(whereSeparator: \.isNewline)
                .map(String.init)
                .filter { !$0.isEmpty }
            guard !deviceIDs.isEmpty else { throw DeviceDiagnosticsError.noDevice }

            return try deviceIDs.map { deviceID in
                let base = try Self.readProperties(executable: ideviceInfo, arguments: ["-u", deviceID])
                let storage = (try? Self.readProperties(
                    executable: ideviceInfo,
                    arguments: ["-u", deviceID, "-q", "com.apple.disk_usage"]
                )) ?? [:]
                var battery = (try? Self.readProperties(
                    executable: ideviceInfo,
                    arguments: ["-u", deviceID, "-q", "com.apple.mobile.battery"]
                )) ?? [:]
                if let ideviceDiagnostics,
                   let output = try? Self.run(ideviceDiagnostics, arguments: ["-u", deviceID, "diagnostics", "GasGauge"]),
                   let diagnostics = Self.propertyListProperties(from: output) {
                    battery.merge(diagnostics) { _, diagnosticValue in diagnosticValue }
                }

                return ConnectedAppleDevice(
                    id: deviceID,
                    ecid: base["UniqueChipID"],
                    name: base["DeviceName"] ?? base["ProductType"] ?? "iPhone",
                    productType: base["ProductType"],
                    systemVersion: base["ProductVersion"],
                    buildVersion: base["BuildVersion"],
                    currentCapacity: Self.integer(in: battery, keys: ["BatteryCurrentCapacity", "CurrentCapacity"]),
                    batteryHealth: Self.batteryHealth(from: battery),
                    cycleCount: Self.integer(in: battery, keys: ["BatteryCycleCount", "CycleCount"]),
                    isCharging: Self.boolean(in: battery, keys: ["BatteryIsCharging", "ExternalConnected"]),
                    storageTotalBytes: Self.byteCount(in: storage, keys: ["TotalDiskCapacity", "TotalDataCapacity"]),
                    storageAvailableBytes: Self.byteCount(in: storage, keys: ["AmountDataAvailable", "AvailableDiskSpace"])
                )
            }
        }.value
    }

    private static func executable(named name: String, in directories: [String]) -> URL? {
        directories
            .map { URL(fileURLWithPath: $0, isDirectory: true).appendingPathComponent(name) }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    private static func run(_ executable: URL, arguments: [String]) throws -> String {
        do {
            let result = try ExternalProcessRunner.run(
                executable: executable,
                arguments: arguments,
                timeout: 15
            )
            guard result.terminationStatus == 0 else {
                throw DeviceDiagnosticsError.commandFailed(result.output)
            }
            return result.output
        } catch {
            if let diagnosticsError = error as? DeviceDiagnosticsError { throw diagnosticsError }
            throw DeviceDiagnosticsError.commandFailed(error.localizedDescription)
        }
    }

    private static func readProperties(executable: URL, arguments: [String]) throws -> [String: String] {
        let output = try run(executable, arguments: arguments)
        return Dictionary(output.split(whereSeparator: \.isNewline).compactMap { line in
            guard let separator = line.firstIndex(of: ":") else { return nil }
            let key = line[..<separator].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: separator)...].trimmingCharacters(in: .whitespaces)
            guard !key.isEmpty else { return nil }
            return (key, value)
        }, uniquingKeysWith: { first, _ in first })
    }

    private static func propertyListProperties(from xml: String) -> [String: String]? {
        guard let data = xml.data(using: .utf8),
              let root = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dictionary = root as? [String: Any] else { return nil }
        var result: [String: String] = [:]
        flatten(dictionary, into: &result)
        return result
    }

    private static func flatten(_ dictionary: [String: Any], into result: inout [String: String]) {
        for (key, value) in dictionary {
            if let nested = value as? [String: Any] {
                flatten(nested, into: &result)
            } else if let values = value as? [Any] {
                for element in values {
                    if let nested = element as? [String: Any] { flatten(nested, into: &result) }
                }
            } else if let number = value as? NSNumber {
                result[key] = number.stringValue
            } else if let string = value as? String {
                result[key] = string
            }
        }
    }

    private static func integer(in properties: [String: String], keys: [String]) -> Int? {
        for key in keys {
            if let value = properties[key], let number = Int(value) { return number }
        }
        return nil
    }

    private static func byteCount(in properties: [String: String], keys: [String]) -> Int64? {
        for key in keys {
            if let value = properties[key], let number = Int64(value), number >= 0 { return number }
        }
        return nil
    }

    private static func boolean(in properties: [String: String], keys: [String]) -> Bool? {
        for key in keys {
            guard let value = properties[key]?.lowercased() else { continue }
            if ["true", "yes", "1"].contains(value) { return true }
            if ["false", "no", "0"].contains(value) { return false }
        }
        return nil
    }

    private static func batteryHealth(from properties: [String: String]) -> Int? {
        let maximum = integer(in: properties, keys: ["AppleRawMaxCapacity", "NominalChargeCapacity", "MaximumCapacity"])
        let design = integer(in: properties, keys: ["DesignCapacity"])
        guard let maximum, let design, design > 0 else { return nil }
        return min(100, max(0, Int((Double(maximum) / Double(design) * 100).rounded())))
    }
}
