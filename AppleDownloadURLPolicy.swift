import Foundation

public enum AppleDownloadURLPolicy {
    private static let exactHosts: Set<String> = [
        "appldnld.apple.com",
        "updates.cdn-apple.com",
        "updates-http.cdn-apple.com"
    ]

    public static func isTrusted(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https",
              url.user == nil,
              url.password == nil,
              url.port == nil || url.port == 443,
              let host = url.host?.lowercased() else {
            return false
        }

        return exactHosts.contains(host) || host.hasSuffix(".cdn-apple.com")
    }
}
