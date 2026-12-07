import Foundation
import Testing
import MonitorPersistence

@Suite
struct AtomicJSONStoreTests {
    private struct Fixture: Codable, Equatable, Sendable {
        let queue: [String]
        let revision: Int
    }

    @Test
    func asyncStoreRoundTripsWithoutChangingTheArchiveFormat() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ioum-async-store-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appendingPathComponent("state.json")
        let store = AsyncAtomicJSONStore<Fixture>(fileURL: fileURL)
        let value = Fixture(queue: ["first", "second"], revision: 3)

        #expect(try await store.load() == nil)
        try await store.save(value)
        #expect(try await store.load() == value)
        #expect(try AtomicJSONStore<Fixture>(fileURL: fileURL).load() == value)
    }

    @Test
    func savesAndRestoresCodableStateAtomically() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ioum-store-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = AtomicJSONStore<Fixture>(fileURL: directory.appendingPathComponent("state.json"))

        #expect(try store.load() == nil)
        let initial = Fixture(queue: ["a", "b"], revision: 1)
        try store.save(initial)
        #expect(try store.load() == initial)

        let replacement = Fixture(queue: ["c"], revision: 2)
        try store.save(replacement)
        #expect(try store.load() == replacement)
    }

    @Test
    func preservesQueuedAndPausedDownloadMetadata() throws {
        struct Job: Codable, Equatable {
            let id: UUID
            let status: String
        }
        struct Download: Codable, Equatable {
            let id: UUID
            let source: URL
            let destination: URL
            let resumeData: Data?
        }

        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ioum-queue-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appendingPathComponent("queue.json")
        let store = AtomicJSONStore<DownloadQueueArchive<Job, Download>>(fileURL: fileURL)
        let queuedID = UUID()
        let pausedID = UUID()
        let queuedURL = try #require(URL(string: "https://updates.cdn-apple.com/firmware.ipsw"))
        let pausedURL = try #require(URL(string: "https://updates.cdn-apple.com/paused.ipsw"))
        let queued = Download(
            id: queuedID,
            source: queuedURL,
            destination: directory,
            resumeData: nil
        )
        let paused = Download(
            id: pausedID,
            source: pausedURL,
            destination: directory,
            resumeData: Data([1, 2, 3])
        )
        let archive = DownloadQueueArchive(
            schemaVersion: 1,
            jobs: [Job(id: queuedID, status: "In coda"), Job(id: pausedID, status: "In pausa")],
            pending: [queued],
            paused: [paused]
        )

        try store.save(archive)
        let loaded = try store.load()
        let restored = try #require(loaded)
        #expect(restored.schemaVersion == 1)
        #expect(restored.pending == [queued])
        #expect(restored.paused == [paused])
        #expect(restored.jobs == archive.jobs)
    }

    @Test
    func recordsDeviceConnectionsUpdatesAndDisconnections() throws {
        let first = DeviceConnectionSnapshot(
            identifier: "device-a",
            name: "Phone",
            productType: "Phone1,1",
            systemVersion: "18.0",
            buildVersion: "22A1"
        )
        let connectedAt = Date(timeIntervalSince1970: 1_000)
        var history = DeviceConnectionHistory()

        let connected = history.recordSuccessfulScan([first], at: connectedAt)
        #expect(connected.map(\.kind) == [.connected])
        #expect(history.connectedDevices == [first])

        let updated = DeviceConnectionSnapshot(
            identifier: "device-a",
            name: "Phone",
            productType: "Phone1,1",
            systemVersion: "18.1",
            buildVersion: "22B1"
        )
        let updatedEvents = history.recordSuccessfulScan([updated], at: connectedAt.addingTimeInterval(30))
        #expect(updatedEvents.map(\.kind) == [.updated])
        #expect(history.events.count == 2)

        let disconnectedEvents = history.recordSuccessfulScan([], at: connectedAt.addingTimeInterval(60))
        #expect(disconnectedEvents.map(\.kind) == [.disconnected])
        #expect(disconnectedEvents.first?.device == updated)
        #expect(history.connectedDevices.isEmpty)

        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ioum-device-history-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = AtomicJSONStore<DeviceConnectionHistory>(fileURL: directory.appendingPathComponent("history.json"))
        try store.save(history)
        #expect(try store.load() == history)
    }

    @Test
    func boundsDeviceEventHistory() {
        let snapshot = DeviceConnectionSnapshot(
            identifier: "device-a",
            name: "Phone",
            productType: nil,
            systemVersion: nil,
            buildVersion: nil
        )
        var history = DeviceConnectionHistory(
            connectedDevices: [snapshot],
            events: (0..<3).map { index in
                DeviceConnectionEvent(
                    kind: .connected,
                    device: snapshot,
                    occurredAt: Date(timeIntervalSince1970: Double(index))
                )
            }
        )

        history.recordSuccessfulScan([], at: Date(timeIntervalSince1970: 10), maximumEvents: 2)
        #expect(history.events.count == 2)
        #expect(history.events.map(\.kind) == [.connected, .disconnected])
        #expect(history.events.last?.device == snapshot)
    }
}
