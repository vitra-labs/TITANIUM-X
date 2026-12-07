import Foundation

struct SoftwareRelease: Identifiable, Codable, Hashable, Sendable {
    var id: String { link.isEmpty ? "\(title)-\(publishedAt.timeIntervalSince1970)" : link }
    let title: String
    let link: String
    let publishedAt: Date
    let summary: String

    var platform: String {
        let lower = title.lowercased()
        if lower.contains("ios") { return "iOS" }
        if lower.contains("ipados") { return "iPadOS" }
        if lower.contains("macos") { return "macOS" }
        if lower.contains("watchos") { return "watchOS" }
        if lower.contains("tvos") { return "tvOS" }
        if lower.contains("visionos") { return "visionOS" }
        return "Apple"
    }

    var channel: String {
        let lower = title.lowercased()
        if lower.contains("beta") { return "Beta" }
        if lower.contains("release candidate") || lower.contains(" rc") { return "Release Candidate" }
        return "Release"
    }
}
