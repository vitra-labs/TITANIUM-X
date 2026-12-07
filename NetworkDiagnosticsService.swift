import Foundation
import MonitorSecurity
import os

struct NetworkProbeResult: Identifiable {
    let name: String
    let url: URL
    let checkedAt: Date
    let latencyMilliseconds: Double?
    let httpStatus: Int?
    let bytesReceived: Int?
    let errorDescription: String?

    var id: String { name }
    var isSuccessful: Bool { httpStatus.map { (200..<300).contains($0) } ?? false }

    var diagnosis: String {
        if let httpStatus {
            return (200..<300).contains(httpStatus)
                ? "HTTP \(httpStatus)"
                : "HTTP \(httpStatus) · server raggiunto, richiesta non riuscita"
        }
        return errorDescription ?? "Nessuna risposta"
    }
}

struct NetworkDiagnosticsService {
    private var endpoints: [(String, URL)] {
        [
            ("Apple Developer RSS", "https://developer.apple.com/news/releases/rss/"),
            ("Apple GDMF", "https://gdmf.apple.com/v2/pmv"),
            ("IPSW.info API · sorgente esterna", "https://ipsw.info/api/v1/stats")
        ].compactMap { name, value in URL(string: value).map { (name, $0) } }
    }

    func runSourceChecks() async -> [NetworkProbeResult] {
        await withTaskGroup(of: NetworkProbeResult.self) { group in
            for (name, url) in endpoints {
                group.addTask { await Self.probe(name: name, url: url, method: "GET") }
            }
            var results: [NetworkProbeResult] = []
            for await result in group { results.append(result) }
            return results.sorted { $0.name < $1.name }
        }
    }

    func checkAppleCDNURL(_ url: URL) async -> NetworkProbeResult {
        guard AppleDownloadURLPolicy.isTrusted(url) else {
            return NetworkProbeResult(
                name: "Apple CDN", url: url, checkedAt: Date(), latencyMilliseconds: nil,
                httpStatus: nil, bytesReceived: nil,
                errorDescription: "URL rifiutato: è richiesto un host HTTPS Apple attendibile."
            )
        }
        return await Self.probe(name: "Apple CDN · HTTPS HEAD", url: url, method: "HEAD")
    }

    private static func probe(name: String, url: URL, method: String) async -> NetworkProbeResult {
        let start = ContinuousClock.now
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("iOSUpdateMonitor/1.0 macOS", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let duration = start.duration(to: .now)
            let milliseconds = Double(duration.components.seconds) * 1_000
                + Double(duration.components.attoseconds) / 1e15
            let status = (response as? HTTPURLResponse)?.statusCode
            if let status, !(200..<300).contains(status) {
                Logger(subsystem: "com.iosupdatemonitor.mac", category: "network-diagnostics")
                    .error("Network probe received HTTP \(status) from \(url.host ?? "unknown", privacy: .public)")
            }
            return NetworkProbeResult(
                name: name, url: url, checkedAt: Date(), latencyMilliseconds: milliseconds,
                httpStatus: status, bytesReceived: method == "HEAD" ? nil : data.count,
                errorDescription: nil
            )
        } catch {
            Logger(subsystem: "com.iosupdatemonitor.mac", category: "network-diagnostics")
                .error("Network probe failed for \(url.host ?? "unknown", privacy: .public): \(error.localizedDescription, privacy: .public)")
            return NetworkProbeResult(
                name: name, url: url, checkedAt: Date(), latencyMilliseconds: nil,
                httpStatus: nil, bytesReceived: nil, errorDescription: Self.diagnosis(for: error)
            )
        }
    }

    private static func diagnosis(for error: Error) -> String {
        guard let urlError = error as? URLError else { return error.localizedDescription }
        return switch urlError.code {
        case .cannotFindHost, .dnsLookupFailed: "Errore DNS: \(urlError.localizedDescription)"
        case .notConnectedToInternet: "Mac non connesso a Internet."
        case .timedOut: "Timeout HTTPS."
        case .secureConnectionFailed, .serverCertificateUntrusted, .serverCertificateHasBadDate:
            "Errore TLS/certificato: \(urlError.localizedDescription)"
        case .cannotConnectToHost: "Connessione al server rifiutata."
        default: urlError.localizedDescription
        }
    }
}
