import Foundation
import FirmwareCatalogCore

struct AppleReleaseFeedService {
    // Apple Developer News — Releases RSS feed.
    private let feedURL = URL(string: "https://developer.apple.com/news/releases/rss/")!

    func fetchReleases() async throws -> [SoftwareRelease] {
        var request = URLRequest(
            url: feedURL,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: 30
        )
        request.setValue("iOSUpdateMonitor/0.1 (macOS)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/rss+xml, application/xml;q=0.9", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        guard data.count <= 10 * 1_024 * 1_024 else {
            throw URLError(.dataLengthExceedsMaximum)
        }
        return try await Task.detached(priority: .utility) {
            try AppleRSSParser().parse(data)
        }.value
    }
}

private final class AppleRSSParser: NSObject, XMLParserDelegate {
    private var results: [SoftwareRelease] = []
    private var currentField: String?
    private var title = ""
    private var link = ""
    private var pubDate = ""
    private var summary = ""
    private var insideItem = false
    func parse(_ data: Data) throws -> [SoftwareRelease] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.shouldResolveExternalEntities = false
        guard parser.parse() else {
            throw parser.parserError ?? URLError(.cannotParseResponse)
        }
        return results.sorted { $0.publishedAt > $1.publishedAt }
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        if elementName == "item" {
            insideItem = true
            title = ""; link = ""; pubDate = ""; summary = ""
        } else if insideItem, ["title", "link", "pubDate", "description"].contains(elementName) {
            currentField = elementName
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        append(string, to: currentField)
    }

    func parser(_ parser: XMLParser, foundCDATA data: Data) {
        guard let string = String(data: data, encoding: .utf8) else { return }
        append(string, to: currentField)
    }

    private func append(_ string: String, to field: String?) {
        guard insideItem else { return }
        switch field {
        case "title": title += string
        case "link": link += string
        case "pubDate": pubDate += string
        case "description": summary += string
        default: break
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == currentField {
            currentField = nil
        }
        guard elementName == "item", insideItem else { return }
        insideItem = false
        guard let date = AppleRSSDateParser.parse(pubDate) else { return }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanTitle.isEmpty {
            results.append(SoftwareRelease(
                title: cleanTitle,
                link: link.trimmingCharacters(in: .whitespacesAndNewlines),
                publishedAt: date,
                summary: summary.trimmingCharacters(in: .whitespacesAndNewlines)
            ))
        }
    }
}
