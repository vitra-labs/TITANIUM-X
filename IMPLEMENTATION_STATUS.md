# Implementation status

Last updated: 2026-12-06.

## Milestones

| Milestone | Status | Evidence |
|---|---|---|
| 0 Audit and baseline | PARTIAL | Architecture/package/source review, pre-change Xcode build and 21 tests; app run verified through Xcode. Instruments/process metrics, physical-device and live-network audits unavailable. |
| 1 Bug fixes and stabilization | PARTIAL | HTTP error interpolation, bounded IPSW manifest read, and off-main-actor release-cache I/O; cache persistence and existing suite pass, while queue/analyzer integration tests remain missing. |
| 2 Firmware catalog | PARTIAL | GDMF ETag/Last-Modified cache, stale-data reporting and GDMF expiration filtering added; historical observation store, full source comparison and complete release-channel model missing. |
| 3 Download engine | PARTIAL | Serial queue and checks exist; concurrency/Range/retry tests missing. |
| 4 Device engine | PARTIAL | USB scan/history and JSON audit exist; Recovery/DFU and broader hardware support missing. |
| 5 Flash/recovery | PARTIAL | Configurator delegation exists; no recovery assistant/state-machine validation. |
| 6 Backup | PARTIAL | Optional device full backup exists; app backup center and restore verification missing. |
| 7 Diagnostics/utilities | PARTIAL | Basic network, storage, logs, file and hash tools exist. |
| 8 Liquid Glass UX | PARTIAL | Grouped sidebar, interactive glass search, redesigned dashboard and shared headers across firmware, device, utility and network screens; build and tests pass. Screenshot/UI automation, Reduce Transparency and full VoiceOver validation remain outstanding. |
| 9 Automation/API/plugins | MISSING | Not implemented. |
| 10 Security/privacy | PARTIAL | URL policy, TLS defaults, redacted audit export; no comprehensive threat model or automated security audit. |
| 11 Performance | PARTIAL | Build/test/launch baseline recorded; release-cache I/O moved off MainActor. CPU/RAM/GPU/energy/SSD/network profiling remains blocked, so no measured optimization claim. |
| 12 Test suite | PARTIAL | 22 unit tests pass; no integration/UI/hardware suite. |
| 13 Packaging/distribution | PARTIAL | Hand-assembled `.app` has valid plist and ad-hoc signature, but Launch Services rejects it (`kLSNoExecutableErr`) and direct launch exits 134; package product launches from Xcode. SwiftPM packaging script is sandbox-blocked; no Developer ID signature/notarization. |

## Latest verified changes

- Catalog HTTP status error message fix.
- Device Audit: read-only USB scan, GDMF source timestamp, compatibility observations, JSON export with UDID redacted by default.
- Firmware caution index: explicit per-check passed/failed/unknown states and heuristic methodology; not Apple certification.
- Conditional GDMF cache validators and stale fallback; freshness is shown in catalog UI and audit export.
- IPSW manifest extraction reads a bounded stream from the archive without extracting the archive.
- Added a passing-path boundary test for the firmware caution index.
- Current catalog views and device audit omit GDMF assets with a verifiably expired `ExpirationDate`; missing or malformed dates remain visible as unknown.
- Xcode build passed; all 22 tests passed. Shared Titanium Glass page-header restyle compiled and retained the existing screen actions. The previously assembled local ad-hoc `.app` remains rejected by Launch Services.
