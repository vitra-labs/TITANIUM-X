// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "iOSUpdateMonitor",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "iOSUpdateMonitor", targets: ["iOSUpdateMonitor"])
    ],
    targets: [
        .target(
            name: "MonitorSecurity",
            path: "Sources/MonitorSecurity"
        ),
        .target(
            name: "MonitorPersistence",
            path: "Sources/MonitorPersistence"
        ),
        .target(
            name: "FirmwareCatalogCore",
            path: "Sources/FirmwareCatalogCore"
        ),
        .executableTarget(
            name: "iOSUpdateMonitor",
            dependencies: ["MonitorSecurity", "MonitorPersistence", "FirmwareCatalogCore"],
            path: "Sources/IOSUpdateMonitor"
        ),
        .testTarget(
            name: "MonitorSecurityTests",
            dependencies: ["MonitorSecurity"],
            path: "Tests/MonitorSecurityTests"
        ),
        .testTarget(
            name: "MonitorPersistenceTests",
            dependencies: ["MonitorPersistence"],
            path: "Tests/MonitorPersistenceTests"
        ),
        .testTarget(
            name: "MonitorFirmwareTests",
            dependencies: ["FirmwareCatalogCore"],
            path: "Tests/MonitorFirmwareTests"
        )
    ]
)
