import Foundation

public enum ConditionalCatalogResponseError: Error, Equatable {
    case notModifiedWithoutCachedBody
    case httpStatus(Int)
}

/// Resolves conditional HTTP catalog responses without treating a 304 body as new data.
public enum ConditionalCatalogResponse {
    public static func body(statusCode: Int, responseBody: Data, cachedBody: Data?) throws -> Data {
        if statusCode == 304 {
            guard let cachedBody else { throw ConditionalCatalogResponseError.notModifiedWithoutCachedBody }
            return cachedBody
        }
        guard (200..<300).contains(statusCode) else {
            throw ConditionalCatalogResponseError.httpStatus(statusCode)
        }
        return responseBody
    }
}
