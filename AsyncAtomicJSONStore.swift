import Foundation

/// Performs atomic JSON persistence away from the caller's actor.
public actor AsyncAtomicJSONStore<Value: Codable & Sendable> {
    private let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func load() async throws -> Value? {
        let fileURL = self.fileURL
        return try await Task.detached(priority: .utility) {
            try AtomicJSONStore<Value>(fileURL: fileURL).load()
        }.value
    }

    public func save(_ value: Value) async throws {
        let fileURL = self.fileURL
        try await Task.detached(priority: .utility) {
            try AtomicJSONStore<Value>(fileURL: fileURL).save(value)
        }.value
    }
}
