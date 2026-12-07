import CryptoKit
import Foundation

public enum FirmwareArtifactValidation {
    public static func isValidSHA256(_ value: String) -> Bool {
        guard value.count == 64 else { return false }
        let hexadecimal = CharacterSet(charactersIn: "0123456789abcdefABCDEF")
        return value.unicodeScalars.allSatisfy(hexadecimal.contains)
    }

    public static func matchesSHA256(expected: String, actual: String) -> Bool {
        isValidSHA256(expected) && actual.caseInsensitiveCompare(expected) == .orderedSame
    }

    public static func matchesFileSize(expected: Int64, actual: Int64) -> Bool {
        expected > 0 && actual == expected
    }
}

public struct FirmwareManifestMetadata: Equatable {
    public let productVersion: String?
    public let buildVersion: String?
    public let supportedProductTypes: [String]

    public init(productVersion: String?, buildVersion: String?, supportedProductTypes: [String]) {
        self.productVersion = productVersion
        self.buildVersion = buildVersion
        self.supportedProductTypes = supportedProductTypes
    }
}

public enum FirmwareManifestParser {
    public static func parse(_ data: Data) throws -> FirmwareManifestMetadata {
        guard let propertyList = try? PropertyListSerialization.propertyList(
            from: data,
            options: [],
            format: nil
        ), let manifest = propertyList as? [String: Any] else {
            throw FirmwareManifestParserError.invalidPropertyList
        }

        let productVersion = manifest["ProductVersion"] as? String
        let buildVersion = manifest["ProductBuildVersion"] as? String
        guard productVersion != nil || buildVersion != nil else {
            throw FirmwareManifestParserError.missingVersionMetadata
        }

        return FirmwareManifestMetadata(
            productVersion: productVersion,
            buildVersion: buildVersion,
            supportedProductTypes: manifest["SupportedProductTypes"] as? [String] ?? []
        )
    }
}

public enum FirmwareManifestParserError: Error {
    case invalidPropertyList
    case missingVersionMetadata
}

public struct FileHashDigests: Equatable, Sendable {
    public let sha256: String
    public let sha1: String
    public let sha512: String
    public let md5: String

    public init(sha256: String, sha1: String, sha512: String, md5: String) {
        self.sha256 = sha256
        self.sha1 = sha1
        self.sha512 = sha512
        self.md5 = md5
    }
}

public enum FileHashGeneratorError: LocalizedError {
    case notARegularFile

    public var errorDescription: String? {
        "Seleziona un file regolare accessibile."
    }
}

/// Computes all supported file digests in one sequential read.
public enum FileHashGenerator {
    public static func hash(fileURL: URL) throws -> FileHashDigests {
        let values = try fileURL.resourceValues(forKeys: [.isRegularFileKey])
        guard values.isRegularFile == true else {
            throw FileHashGeneratorError.notARegularFile
        }

        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }

        var sha256 = SHA256()
        var sha1 = Insecure.SHA1()
        var sha512 = SHA512()
        var md5 = Insecure.MD5()

        while true {
            let chunk = try handle.read(upToCount: 1024 * 1024) ?? Data()
            if chunk.isEmpty { break }
            sha256.update(data: chunk)
            sha1.update(data: chunk)
            sha512.update(data: chunk)
            md5.update(data: chunk)
        }

        return FileHashDigests(
            sha256: sha256.finalize().hexString,
            sha1: sha1.finalize().hexString,
            sha512: sha512.finalize().hexString,
            md5: md5.finalize().hexString
        )
    }
}

private extension Sequence where Element == UInt8 {
    var hexString: String {
        map { String(format: "%02x", $0) }.joined()
    }
}
