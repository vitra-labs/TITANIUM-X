import Foundation
import MonitorSecurity
import FirmwareCatalogCore

/// Apple GDMF is the official availability/applicability catalog.
/// IPSW.me supplies third-party IPSW metadata and direct Apple CDN URLs.
/// OTA metadata is handled separately by IPSW.info.
struct AppleGDMFCatalog: Decodable, Sendable {
    struct AssetSets: Decodable, Sendable {
        let iOS: [Asset]?
        let macOS: [Asset]?
        let visionOS: [Asset]?

        var all: [Asset] {
            (iOS ?? []) + (macOS ?? []) + (visionOS ?? [])
        }

        enum CodingKeys: String, CodingKey {
            case iOS
            case macOS
            case visionOS
        }
    }

    struct Asset: Decodable, Identifiable, Sendable {
        var id: String { "\(ProductVersion)-\(Build)" }
        let ProductVersion: String
        let Build: String
        let PostingDate: String?
        let ExpirationDate: String?
        let SupportedDevices: [String]?

        var platforms: Set<String> {
            Set((SupportedDevices ?? []).compactMap { identifier in
                if identifier.hasPrefix("iPhone") || identifier.hasPrefix("iPod") { return "iOS" }
                if identifier.hasPrefix("iPad") { return "iPadOS" }
                if identifier.hasPrefix("AppleTV") { return "tvOS" }
                if identifier.hasPrefix("Watch") { return "watchOS" }
                if identifier.hasPrefix("Mac") { return "macOS" }
                if identifier.hasPrefix("RealityDevice") { return "visionOS" }
                return nil
            })
        }

        func isAvailable(at date: Date = Date()) -> Bool {
            CatalogAssetAvailability.isActive(expirationDate: ExpirationDate, at: date)
        }
    }

    let PublicAssetSets: AssetSets?
    let AssetSets: AssetSets?
}

struct AppleCatalogSnapshot {
    let catalog: AppleGDMFCatalog
    let lastCheckedAt: Date
    let lastContentUpdateAt: Date
    let isStale: Bool
    let refreshError: String?
}

struct FirmwareCatalogService {
    private struct CachedCatalog: Codable, Sendable {
        let body: Data
        let lastContentUpdateAt: Date
        let etag: String?
        let lastModified: String?
    }

    private let catalogURL = URL(string: "https://gdmf.apple.com/v2/pmv")!

    func applePublicCatalogSnapshot() async throws -> AppleCatalogSnapshot {
        let cached = await loadCachedCatalog()
        var request = URLRequest(url: catalogURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 25)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let etag = cached?.etag { request.setValue(etag, forHTTPHeaderField: "If-None-Match") }
        if let lastModified = cached?.lastModified {
            request.setValue(lastModified, forHTTPHeaderField: "If-Modified-Since")
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            let checkedAt = Date()
            let body: Data
            do {
                body = try ConditionalCatalogResponse.body(
                    statusCode: http.statusCode,
                    responseBody: data,
                    cachedBody: cached?.body
                )
            } catch ConditionalCatalogResponseError.notModifiedWithoutCachedBody {
                throw FirmwareCatalogError.invalidCachedCatalog
            } catch ConditionalCatalogResponseError.httpStatus(let status) {
                throw FirmwareCatalogError.httpStatus(status)
            }
            let catalog = try await decodeCatalog(body)
            let contentUpdatedAt = http.statusCode == 304
                ? (cached?.lastContentUpdateAt ?? checkedAt)
                : checkedAt
            if http.statusCode != 304 {
                await saveCachedCatalog(CachedCatalog(
                    body: body,
                    lastContentUpdateAt: contentUpdatedAt,
                    etag: http.value(forHTTPHeaderField: "ETag"),
                    lastModified: http.value(forHTTPHeaderField: "Last-Modified")
                ))
            }
            return AppleCatalogSnapshot(
                catalog: catalog,
                lastCheckedAt: checkedAt,
                lastContentUpdateAt: contentUpdatedAt,
                isStale: false,
                refreshError: nil
            )
        } catch {
            if let cached, let catalog = try? await decodeCatalog(cached.body) {
                return AppleCatalogSnapshot(
                    catalog: catalog,
                    lastCheckedAt: Date(),
                    lastContentUpdateAt: cached.lastContentUpdateAt,
                    isStale: true,
                    refreshError: error.localizedDescription
                )
            }
            throw error
        }
    }

    func applePublicVersions() async throws -> AppleGDMFCatalog {
        try await applePublicCatalogSnapshot().catalog
    }

    private func loadCachedCatalog() async -> CachedCatalog? {
        guard let url = cacheURL else { return nil }
        return await Task.detached(priority: .utility) {
            guard let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(CachedCatalog.self, from: data)
        }.value
    }

    private func saveCachedCatalog(_ cached: CachedCatalog) async {
        guard let url = cacheURL else { return }
        do {
            try await Task.detached(priority: .utility) {
                let data = try JSONEncoder().encode(cached)
                try FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                try data.write(to: url, options: .atomic)
            }.value
        } catch {
            // Catalog access should remain available if local cache storage is read-only.
        }
    }

    private func decodeCatalog(_ data: Data) async throws -> AppleGDMFCatalog {
        try await Task.detached(priority: .utility) {
            try JSONDecoder().decode(AppleGDMFCatalog.self, from: data)
        }.value
    }

    private var cacheURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("iOSUpdateMonitor", isDirectory: true)
            .appendingPathComponent("apple-gdmf-cache.json")
    }

    /// Firmware metadata contains a direct CDN URL. Validate it before handing it
    /// to URLSession; do not resolve a 302 with data(for:), which could buffer a
    /// multi-gigabyte firmware payload in memory.
    static func isAppleDownloadURL(_ url: URL) -> Bool {
        AppleDownloadURLPolicy.isTrusted(url)
    }
}

enum FirmwareCatalogError: LocalizedError {
    case httpStatus(Int)
    case invalidCachedCatalog

    var errorDescription: String? {
        switch self {
        case .httpStatus(let status):
            "La sorgente firmware ha restituito HTTP \(status)."
        case .invalidCachedCatalog:
            "La cache GDMF locale non è leggibile; occorre una risposta completa del catalogo."
        }
    }
}

enum FirmwareDownloadError: LocalizedError {
    case untrustedDownloadHost
    case checksumMismatch
    case sizeMismatch(expected: Int64, actual: Int64)
    case httpStatus(Int)
    case invalidChecksum
    case missingDownloadURL
    case invalidDeviceIdentifier

    var errorDescription: String? {
        switch self {
        case .untrustedDownloadHost:
            return "Download bloccato: URL non HTTPS o host non appartenente ai CDN Apple autorizzati."
        case .checksumMismatch:
            return "Verifica SHA-256 non riuscita. Il file è stato scartato."
        case .sizeMismatch(let expected, let actual):
            return "Dimensione firmware non corrispondente: attesi \(expected) byte, ricevuti \(actual). Il file è stato scartato."
        case .httpStatus(let status):
            return "Il server Apple ha restituito HTTP \(status)."
        case .invalidChecksum:
            return "Checksum SHA-256 non valido: attesi 64 caratteri esadecimali."
        case .missingDownloadURL:
            return "URL del firmware non disponibile nei metadati."
        case .invalidDeviceIdentifier:
            return "Identificativo dispositivo non valido. Usa un identificativo Apple, ad esempio iPhone17,2."
        }
    }
}
