# Changelog

## 0.3.1 (Build 5) — 2026-12-07

- Fixed the macOS window close behavior: closing the last window now terminates the app.
- Refined Liquid Glass usage around interactive navigation and controls; sidebar selection morphs through a shared glass identity inside a tuned GlassEffectContainer.
- Reduced heavy glass composition on information cards, using native system materials for static content to improve rendering consistency.
- Added motion-aware, short interactions and scoped transitions; added ⌘R refresh alongside the ⌘K command palette.
- Added an update-aware release notes sheet, shown once after an app build change and available from Quick Actions.
- Reduced IPSW library scan I/O: metadata indexing is immediate and SHA-256 runs only when requested.
- Replaced an unavailable SF Symbol used by a dashboard card with a supported symbol to prevent a runtime symbol lookup fault.
- Rebuilt `dist/iOSUpdateMonitor.app` from the successful Xcode build; verified its executable, Info.plist, and ad-hoc code signature.
- Fixed reverse alphabetical ordering in IPSW.me device search results.
- Added generation checks to Firmware Center catalog refreshes so late responses from a previous device or catalog type cannot overwrite current data.
- Prevented stale device-search results from replacing results for a newer query.
- Reworked external process output handling to drain stdout/stderr while commands run, preventing pipe-buffer deadlocks; added bounded timeouts and forced termination if a tool ignores graceful termination.
- Validated IPSW paths as non-empty regular files before invoking Apple Configurator.
- Xcode build passed with no reported errors or warnings. Launch Services opening remains unverified in this environment because `open` fails on the system Calculator with the same -10827 error.

## 2026-12-06

- Switched device search, device lists, details, and full IPSW catalog requests to the live IPSW.me v4 API; firmware is sorted newest-first by release date and numeric marketing version.
- Kept OTA requests on IPSW.info because the verified IPSW.me v4 device response does not include OTA records, and made both provider sources visible in the Firmware Center.
- Moved GDMF cache file I/O and JSON encoding/decoding to utility-priority background tasks to reduce synchronous work in SwiftUI refresh paths.
- Moved Apple RSS parsing to a utility-priority task and reused its date formatter for each feed.
- Routed deletion of an active download through its cancellation flow so URLSession callbacks can release task and security-scope resources safely.
- Extended the Titanium Glass restyle across Firmware Center, Device Fleet, System Utilities and Network Diagnostics with a shared responsive page header. Existing actions, models and service wiring are preserved. Xcode build succeeds and all 22 tests pass.
- Moved release-feed cache I/O and JSON serialization off the main-actor view model using a utility-priority asynchronous atomic store; preserved legacy array-cache decoding and added persistence coverage. Build succeeds with no warnings; all 22 tests pass.
- Excluded GDMF assets with an expired `ExpirationDate` from current-release summaries and device audits; missing/malformed expiration stays visible as unknown. Added deterministic expiration tests.
- Fixed the firmware catalog HTTP error message to show the actual status code.
- Added read-only One-click Device Audit using the existing USB service and Apple GDMF. JSON export redacts UDID by default; the report records source and timestamp and documents GDMF limits.
- Added a transparent firmware caution index with per-check evidence states, capped at 100. Unknown evidence is distinct from failure; the report warns that the index is not Apple certification.
- Added conditional Apple GDMF caching with ETag/Last-Modified, a stale-data fallback and explicit source freshness in Firmware Center and device audit reports.
- Added bounded streaming of BuildManifest.plist from IPSW archives; analysis reads the selected member without extracting the archive.
- Added tests for conditional 304 responses and risk-score unknown/failed evidence.
- Added a passing-evidence boundary test for the risk index; the suite now contains 19 tests.
- Packaging follow-up: the current Xcode build is now packaged at `dist/iOSUpdateMonitor.app` and its ad-hoc signature is verified. Earlier notes about packaging being blocked described the state at that time.
