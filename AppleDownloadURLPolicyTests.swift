import Foundation
import Testing
@testable import MonitorSecurity

struct AppleDownloadURLPolicyTests {
    @Test
    func acceptsHTTPSAppleCDNHosts() {
        #expect(AppleDownloadURLPolicy.isTrusted(URL(string: "https://updates.cdn-apple.com/file.ipsw")!))
        #expect(AppleDownloadURLPolicy.isTrusted(URL(string: "https://edge.cdn-apple.com/file.ipsw")!))
        #expect(AppleDownloadURLPolicy.isTrusted(URL(string: "https://appldnld.apple.com/file.ipsw")!))
        #expect(AppleDownloadURLPolicy.isTrusted(URL(string: "https://updates.cdn-apple.com:443/file.ipsw")!))
    }

    @Test
    func validatesFirmwareChecksumsAndSizes() {
        let digest = String(repeating: "a", count: 64)
        #expect(FirmwareArtifactValidation.isValidSHA256(digest))
        #expect(FirmwareArtifactValidation.matchesSHA256(expected: digest, actual: digest.uppercased()))
        #expect(!FirmwareArtifactValidation.isValidSHA256("not-a-digest"))
        #expect(!FirmwareArtifactValidation.matchesSHA256(expected: digest, actual: String(repeating: "b", count: 64)))
        #expect(FirmwareArtifactValidation.matchesFileSize(expected: 1_024, actual: 1_024))
        #expect(!FirmwareArtifactValidation.matchesFileSize(expected: 1_024, actual: 1_023))
        #expect(!FirmwareArtifactValidation.matchesFileSize(expected: 0, actual: 0))
    }

    @Test
    func parsesFirmwareManifestMetadata() throws {
        let manifest: [String: Any] = [
            "ProductVersion": "26.1",
            "ProductBuildVersion": "23B85",
            "SupportedProductTypes": ["iPhone17,2", "iPhone17,1"]
        ]
        let data = try PropertyListSerialization.data(
            fromPropertyList: manifest,
            format: .xml,
            options: 0
        )

        let metadata = try FirmwareManifestParser.parse(data)
        #expect(metadata.productVersion == "26.1")
        #expect(metadata.buildVersion == "23B85")
        #expect(metadata.supportedProductTypes == ["iPhone17,2", "iPhone17,1"])
    }

    @Test
    func rejectsManifestWithoutVersionMetadata() throws {
        let manifest: [String: Any] = ["SupportedProductTypes": ["iPhone17,2"]]
        let data = try PropertyListSerialization.data(
            fromPropertyList: manifest,
            format: .xml,
            options: 0
        )
        #expect(throws: FirmwareManifestParserError.self) {
            try FirmwareManifestParser.parse(data)
        }
    }

    @Test
    func rejectsUntrustedSchemesHostsAndURLComponents() {
        #expect(!AppleDownloadURLPolicy.isTrusted(URL(string: "http://updates.cdn-apple.com/file.ipsw")!))
        #expect(!AppleDownloadURLPolicy.isTrusted(URL(string: "https://cdn-apple.com/file.ipsw")!))
        #expect(!AppleDownloadURLPolicy.isTrusted(URL(string: "https://cdn-apple.com.attacker.invalid/file.ipsw")!))
        #expect(!AppleDownloadURLPolicy.isTrusted(URL(string: "https://updates.cdn-apple.com.attacker.invalid/file.ipsw")!))
        #expect(!AppleDownloadURLPolicy.isTrusted(URL(string: "https://user:pass@updates.cdn-apple.com/file.ipsw")!))
        #expect(!AppleDownloadURLPolicy.isTrusted(URL(string: "https://updates.cdn-apple.com:8443/file.ipsw")!))
    }

    @Test
    func generatesStandardHashesForFixtureFile() throws {
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("ioum-hash-fixture-\(UUID().uuidString).txt")
        defer { try? FileManager.default.removeItem(at: file) }
        try Data("abc".utf8).write(to: file)

        let hashes = try FileHashGenerator.hash(fileURL: file)
        #expect(hashes.sha256 == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(hashes.sha1 == "a9993e364706816aba3e25717850c26c9cd0d89d")
        #expect(hashes.sha512 == "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f")
        #expect(hashes.md5 == "900150983cd24fb0d6963f7d28e17f72")
    }

    @Test
    func firmwareRiskIndexSeparatesUnknownEvidenceFromFailures() {
        let unknown = FirmwareRiskEngine.assess(FirmwareRiskEvidence(
            archiveIntegrityValid: nil,
            manifestMetadataComplete: true,
            sourceIsTrusted: nil,
            referenceHashMatches: nil,
            expectedSizeMatches: nil,
            signatureReportedActive: nil
        ))
        #expect(unknown.score == 42)
        #expect(unknown.checks.filter { $0.state == .unknown }.count == 5)
        #expect(unknown.checks.first(where: { $0.id == "manifest" })?.state == .passed)
    }

    @Test
    func firmwareRiskIndexReportsKnownFailuresWithoutCallingLocalHashAuthenticity() {
        let failed = FirmwareRiskEngine.assess(FirmwareRiskEvidence(
            archiveIntegrityValid: false,
            manifestMetadataComplete: false,
            sourceIsTrusted: false,
            referenceHashMatches: false,
            expectedSizeMatches: false,
            signatureReportedActive: false
        ))
        #expect(failed.score == 100)
        #expect(failed.checks.allSatisfy { $0.state == .failed })
        #expect(failed.methodology.contains("Non è una certificazione Apple"))
    }

    @Test
    func firmwareRiskIndexHasZeroCautionWhenEveryCheckPasses() {
        let assessment = FirmwareRiskEngine.assess(FirmwareRiskEvidence(
            archiveIntegrityValid: true,
            manifestMetadataComplete: true,
            sourceIsTrusted: true,
            referenceHashMatches: true,
            expectedSizeMatches: true,
            signatureReportedActive: true
        ))

        #expect(assessment.score == 0)
        #expect(assessment.checks.count == 6)
        #expect(assessment.checks.allSatisfy { $0.state == .passed })
    }
}
