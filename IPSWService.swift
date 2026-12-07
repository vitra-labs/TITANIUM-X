import Foundation
import FirmwareCatalogCore

struct IPSWFirmware: Decodable, Identifiable {
    var id: String { "\(identifier)-\(buildid)" }
    let identifier: String
    let version: String
    let buildid: String
    let releasedate: String?
    let uploaddate: String?
    let signed: Bool?
    let url: String?
    let filesize: Int64?
    let sha256sum: String?
}

struct OTAFirmware: Decodable, Identifiable {
    var id: String { "\(identifier)-\(buildid)-\(prerequisitebuildid ?? "full")" }
    let identifier: String
    let version: String
    let buildid: String
    let prerequisiteversion: String?
    let prerequisitebuildid: String?
    let releasedate: String?
    let uploaddate: String?
    let signed: Bool?
    let url: String?
    let filesize: Int64?
    let sha256sum: String?
}

enum IPSWDeviceFamily: String, CaseIterable, Identifiable {
    case iPhone
    case iPad
    case Mac
    case Watch
    case AppleTV
    case AudioAccessory
    case iPod
    case RealityDevice

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .iPhone: "iPhone"
        case .iPad: "iPad"
        case .Mac: "Mac"
        case .Watch: "Apple Watch"
        case .AppleTV: "Apple TV"
        case .AudioAccessory: "HomePod"
        case .iPod: "iPod"
        case .RealityDevice: "Apple Vision"
        }
    }
}

struct IPSWDevice: Decodable, Identifiable {
    let identifier: String
    let name: String?
    let product_type: String?
    let boardconfig: String?

    var id: String { identifier }

    var displayName: String {
        name.map { "\($0) · \(identifier)" } ?? identifier
    }
}

struct IPSWDeviceRecord: Decodable, Identifiable {
    let identifier: String
    let name: String?
    let product_type: String?
    let boardconfig: String?
    let platform: String?
    let apple_cpu: String?
    let introduction: String?
    let launch_os_version: String?
    let unsupported_os_version: String?
    let support_id: String?
    let models: [String]?

    var id: String { identifier }

    var displayName: String {
        name.map { "\($0) · \(identifier)" } ?? identifier
    }
}

struct IPSWDeviceDetails: Decodable {
    let identifier: String
    let name: String?
    let product_type: String?
    let boardconfig: String?
    let platform: String?
    let apple_cpu: String?
    let introduction: String?
    let launch_os_version: String?
    let unsupported_os_version: String?
    let support_id: String?
    let models: [String]?
    let firmwares: [IPSWFirmware]?
    let ota: [OTAFirmware]?
}

struct IPSWService {
    private let ipswMEBaseURL = URL(string: "https://api.ipsw.me/v4")!
    private let otaProviderBaseURL = URL(string: "https://ipsw.info/api/v1")!

    private func validatedIdentifier(_ identifier: String) throws -> String {
        let cleaned = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789,")
        guard !cleaned.isEmpty,
              cleaned.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            throw FirmwareDownloadError.invalidDeviceIdentifier
        }
        return cleaned
    }

    private func get<T: Decodable>(_ type: T.Type, endpoint: URL) async throws -> T {
        var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.setValue("no-cache", forHTTPHeaderField: "Pragma")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw FirmwareCatalogError.httpStatus(http.statusCode)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    func searchDevices(matching query: String) async throws -> [IPSWDevice] {
        let cleaned = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count >= 2 else { return [] }
        let url = ipswMEBaseURL.appendingPathComponent("devices")
        let devices = try await get([IPSWDevice].self, endpoint: url)
        let matches = devices.filter { device in
            device.identifier.localizedCaseInsensitiveContains(cleaned)
                || (device.name?.localizedCaseInsensitiveContains(cleaned) ?? false)
                || (device.boardconfig?.localizedCaseInsensitiveContains(cleaned) ?? false)
        }
        return matches.sorted { lhs, rhs in
            let leftRank = searchRank(lhs, query: cleaned)
            let rightRank = searchRank(rhs, query: cleaned)
            if leftRank != rightRank { return leftRank < rightRank }
            return (lhs.name ?? lhs.identifier).localizedStandardCompare(rhs.name ?? rhs.identifier)
                == .orderedAscending
        }
    }

    func devices(in family: IPSWDeviceFamily) async throws -> [IPSWDeviceRecord] {
        let url = ipswMEBaseURL.appendingPathComponent("devices")
        let devices = try await get([IPSWDeviceRecord].self, endpoint: url)
        return devices.filter { family.matches(identifier: $0.identifier) }
    }

    func deviceDetails(for identifier: String) async throws -> IPSWDeviceDetails {
        let cleaned = try validatedIdentifier(identifier)
        var components = URLComponents(
            url: ipswMEBaseURL.appendingPathComponent("device").appendingPathComponent(cleaned),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [URLQueryItem(name: "type", value: "ipsw")]
        guard let url = components?.url else { throw URLError(.badURL) }
        return try await get(IPSWDeviceDetails.self, endpoint: url)
    }

    func firmware(for deviceIdentifier: String, includeUnsigned: Bool = false) async throws -> [IPSWFirmware] {
        let identifier = try validatedIdentifier(deviceIdentifier)
        var components = URLComponents(
            url: ipswMEBaseURL.appendingPathComponent("device").appendingPathComponent(identifier),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [URLQueryItem(name: "type", value: "ipsw")]
        guard let url = components?.url else { throw URLError(.badURL) }
        let details = try await get(IPSWDeviceDetails.self, endpoint: url)
        let results = details.firmwares ?? []
        let selected = includeUnsigned ? results : results.filter { $0.signed == true }
        return Self.sortedNewestFirst(selected)
    }

    func ota(for deviceIdentifier: String, includeUnsigned: Bool = false) async throws -> [OTAFirmware] {
        let identifier = try validatedIdentifier(deviceIdentifier)
        var components = URLComponents(
            url: otaProviderBaseURL.appendingPathComponent("ota").appendingPathComponent(identifier),
            resolvingAgainstBaseURL: false
        )
        if !includeUnsigned {
            components?.queryItems = [URLQueryItem(name: "signed", value: "1")]
        }
        guard let url = components?.url else { throw URLError(.badURL) }
        return try await get([OTAFirmware].self, endpoint: url)
    }

    private static func sortedNewestFirst(_ firmwares: [IPSWFirmware]) -> [IPSWFirmware] {
        let isoFormatter = ISO8601DateFormatter()
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let dateValues = firmwares.map { firmware in
            let rawValue = firmware.releasedate ?? firmware.uploaddate
            let date = rawValue.flatMap { isoFormatter.date(from: $0) ?? dateFormatter.date(from: $0) }
            return (firmware, date)
        }
        return dateValues.sorted { lhs, rhs in
            if let leftDate = lhs.1, let rightDate = rhs.1, leftDate != rightDate {
                return leftDate > rightDate
            }
            if (lhs.1 == nil) != (rhs.1 == nil) {
                return lhs.1 != nil
            }
            let left = lhs.0
            let right = rhs.0
            let versionOrder = FirmwareVersionOrdering.compare(left.version, right.version)
            if versionOrder != .orderedSame {
                return versionOrder == .orderedDescending
            }
            return left.buildid.localizedStandardCompare(right.buildid) == .orderedDescending
        }.map(\.0)
    }

    private func searchRank(_ device: IPSWDevice, query: String) -> Int {
        if device.identifier.caseInsensitiveCompare(query) == .orderedSame { return 0 }
        if device.name?.caseInsensitiveCompare(query) == .orderedSame { return 1 }
        if device.identifier.localizedCaseInsensitiveContains(query) { return 2 }
        if device.name?.localizedCaseInsensitiveContains(query) == true { return 3 }
        return 4
    }
}

private extension IPSWDeviceFamily {
    func matches(identifier: String) -> Bool {
        switch self {
        case .iPhone: identifier.hasPrefix("iPhone")
        case .iPad: identifier.hasPrefix("iPad")
        case .Mac: ["Mac", "MacBook", "Macmini", "MacPro", "MacStudio", "iMac", "Xserve"]
                .contains { identifier.hasPrefix($0) }
        case .Watch: identifier.hasPrefix("Watch")
        case .AppleTV: identifier.hasPrefix("AppleTV")
        case .AudioAccessory: identifier.hasPrefix("AudioAccessory")
        case .iPod: identifier.hasPrefix("iPod")
        case .RealityDevice: identifier.hasPrefix("RealityDevice")
        }
    }
}
