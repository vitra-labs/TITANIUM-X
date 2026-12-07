import Foundation

public struct DeviceConnectionSnapshot: Codable, Equatable, Sendable {
    public let identifier: String
    public let name: String
    public let productType: String?
    public let systemVersion: String?
    public let buildVersion: String?

    public init(
        identifier: String,
        name: String,
        productType: String?,
        systemVersion: String?,
        buildVersion: String?
    ) {
        self.identifier = identifier
        self.name = name
        self.productType = productType
        self.systemVersion = systemVersion
        self.buildVersion = buildVersion
    }
}

public enum DeviceConnectionEventKind: String, Codable, Sendable {
    case connected
    case disconnected
    case updated
}

public struct DeviceConnectionEvent: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let kind: DeviceConnectionEventKind
    public let device: DeviceConnectionSnapshot
    public let occurredAt: Date

    public init(
        id: UUID = UUID(),
        kind: DeviceConnectionEventKind,
        device: DeviceConnectionSnapshot,
        occurredAt: Date
    ) {
        self.id = id
        self.kind = kind
        self.device = device
        self.occurredAt = occurredAt
    }
}

public struct DeviceConnectionHistory: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public private(set) var schemaVersion: Int
    public private(set) var connectedDevices: [DeviceConnectionSnapshot]
    public private(set) var events: [DeviceConnectionEvent]

    public init(
        schemaVersion: Int = currentSchemaVersion,
        connectedDevices: [DeviceConnectionSnapshot] = [],
        events: [DeviceConnectionEvent] = []
    ) {
        self.schemaVersion = schemaVersion
        self.connectedDevices = connectedDevices
        self.events = events
    }

    /// Records changes only after a successful scan. An empty successful scan represents disconnection.
    @discardableResult
    public mutating func recordSuccessfulScan(
        _ snapshots: [DeviceConnectionSnapshot],
        at date: Date = Date(),
        maximumEvents: Int = 2_000
    ) -> [DeviceConnectionEvent] {
        let previous = Dictionary(connectedDevices.map { ($0.identifier, $0) }, uniquingKeysWith: { first, _ in first })
        let current = Dictionary(snapshots.map { ($0.identifier, $0) }, uniquingKeysWith: { first, _ in first })
        var changes: [DeviceConnectionEvent] = []

        for snapshot in current.values.sorted(by: { $0.identifier < $1.identifier }) {
            if let old = previous[snapshot.identifier] {
                if old != snapshot {
                    changes.append(DeviceConnectionEvent(kind: .updated, device: snapshot, occurredAt: date))
                }
            } else {
                changes.append(DeviceConnectionEvent(kind: .connected, device: snapshot, occurredAt: date))
            }
        }

        for old in previous.values.sorted(by: { $0.identifier < $1.identifier })
        where current[old.identifier] == nil {
            changes.append(DeviceConnectionEvent(kind: .disconnected, device: old, occurredAt: date))
        }

        connectedDevices = current.values.sorted { $0.identifier < $1.identifier }
        if maximumEvents > 0 {
            events.append(contentsOf: changes)
            if events.count > maximumEvents {
                events.removeFirst(events.count - maximumEvents)
            }
        }
        return changes
    }
}
