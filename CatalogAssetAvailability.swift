import Foundation

public enum CatalogAssetAvailability {
    /// Unknown or malformed expiration values stay visible without being claimed as expired.
    public static func isActive(expirationDate: String?, at date: Date = Date()) -> Bool {
        guard let expirationDate, !expirationDate.isEmpty else { return true }
        guard let parsed = parse(expirationDate) else { return true }
        return parsed > date
    }

    private static func parse(_ value: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) { return date }

        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: value)
    }
}
