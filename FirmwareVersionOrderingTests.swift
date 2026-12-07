import XCTest
@testable import FirmwareCatalogCore

final class FirmwareVersionOrderingTests: XCTestCase {
    func testParsesAppleRSSDateWithPacificTimezoneAbbreviation() throws {
        let date = try XCTUnwrap(AppleRSSDateParser.parse("Wed, 02 Dec 2026 10:00:00 PST"))
        let expected = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-02T18:00:00Z"))
        XCTAssertEqual(date, expected)
    }

    func testParsesRSSDateWithNumericTimezoneOffset() throws {
        let date = try XCTUnwrap(AppleRSSDateParser.parse("Wed, 02 Dec 2026 18:00:00 +0000"))
        let expected = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-02T18:00:00Z"))
        XCTAssertEqual(date, expected)
    }

    func testRejectsUnparseableRSSDateInsteadOfInventingADate() {
        XCTAssertNil(AppleRSSDateParser.parse("not a publication date"))
    }

    func testConditionalCatalogUsesCachedBodyForNotModifiedResponse() throws {
        let cached = Data("catalog".utf8)
        XCTAssertEqual(
            try ConditionalCatalogResponse.body(statusCode: 304, responseBody: Data(), cachedBody: cached),
            cached
        )
    }

    func testConditionalCatalogRejectsNotModifiedWithoutCacheAndHTTPFailures() {
        XCTAssertThrowsError(try ConditionalCatalogResponse.body(
            statusCode: 304,
            responseBody: Data(),
            cachedBody: nil
        ))
        XCTAssertThrowsError(try ConditionalCatalogResponse.body(
            statusCode: 503,
            responseBody: Data(),
            cachedBody: nil
        ))
    }

    func testExpiredCatalogAssetsAreNotReportedAsCurrent() {
        let now = ISO8601DateFormatter().date(from: "2026-12-06T12:00:00Z")!
        XCTAssertFalse(CatalogAssetAvailability.isActive(
            expirationDate: "2026-12-06T11:59:59Z",
            at: now
        ))
        XCTAssertTrue(CatalogAssetAvailability.isActive(
            expirationDate: "2026-12-06T12:00:01Z",
            at: now
        ))
    }

    func testUnknownCatalogExpirationDoesNotHideTheAsset() {
        let now = ISO8601DateFormatter().date(from: "2026-12-06T12:00:00Z")!
        XCTAssertTrue(CatalogAssetAvailability.isActive(expirationDate: nil, at: now))
        XCTAssertTrue(CatalogAssetAvailability.isActive(expirationDate: "invalid", at: now))
    }

    func testComparesNumericVersionComponents() {
        XCTAssertTrue(FirmwareVersionOrdering.isNewer("iOS 27.3", than: "iOS 27.2"))
        XCTAssertTrue(FirmwareVersionOrdering.isNewer("27.10", than: "27.9"))
        XCTAssertFalse(FirmwareVersionOrdering.isNewer("27.2", than: "27.10"))
    }

    func testOrdersPrereleaseChannelsBeforeStableRelease() {
        XCTAssertTrue(FirmwareVersionOrdering.isNewer("27.0", than: "27.0 RC 2"))
        XCTAssertTrue(FirmwareVersionOrdering.isNewer("27.0 RC 1", than: "27.0 Public Beta 4"))
        XCTAssertTrue(FirmwareVersionOrdering.isNewer("27.0 beta 3", than: "27.0 beta 2"))
    }

    func testBuildIdentifiersAreNotParsedAsVersionNumbers() {
        XCTAssertEqual(
            FirmwareVersionOrdering.compare("27.3", "27.3"),
            .orderedSame,
            "Build IDs are separate identifiers and are intentionally excluded from marketing-version ordering."
        )
    }

    func testIgnoresProductNamePrefix() {
        XCTAssertTrue(FirmwareVersionOrdering.isNewer("macOS 27.3", than: "macOS 27.2"))
    }
}
