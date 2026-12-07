# Architecture

## Current structure

- Swift Package executable: `Sources/IOSUpdateMonitor` (SwiftUI macOS app, macOS 14+).
- `MonitorSecurity`: URL policy, artifact validation, manifest parsing, hash utilities, and firmware evidence scoring.
- `MonitorPersistence`: atomic JSON storage, download queue archive, and device connection history.
- `FirmwareCatalogCore`: marketing-version ordering independent from build identifiers.
- UI and app services are currently in one executable target; there are no separate feature packages yet.

## Data flow

SwiftUI views call service types directly or through `DashboardViewModel`. Release data is cached as JSON. Download state and USB history use atomic JSON stores under Application Support. Firmware and device metadata are fetched on demand. No Core Data/SwiftData database is configured.

## Constraints

Keep Apple sources and third-party catalog data labeled separately. Do not treat a locally calculated digest as authenticity evidence. External process backends must stay explicit and optional. A later refactor should extract service protocols before introducing persistence or workflow engines.
