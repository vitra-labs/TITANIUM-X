import Foundation

public struct DownloadQueueArchive<Job: Codable, Download: Codable>: Codable {
    public let schemaVersion: Int
    public var jobs: [Job]
    public var pending: [Download]
    public var paused: [Download]

    public init(schemaVersion: Int, jobs: [Job], pending: [Download], paused: [Download]) {
        self.schemaVersion = schemaVersion
        self.jobs = jobs
        self.pending = pending
        self.paused = paused
    }
}
