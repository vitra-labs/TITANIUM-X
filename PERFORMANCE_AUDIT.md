# Performance and source audit baseline

Date: 2026-12-06. This is a source review and environment-limited baseline, not a completed Instruments study.

## Project inventory

- Swift Package executable targeting macOS 14+, with `MonitorSecurity`, `MonitorPersistence`, and `FirmwareCatalogCore` modules and three test targets.
- Swift tools manifest declares 5.9; installed compiler is Apple Swift 6.4.2, macOS SDK 27.2, host target arm64 macOS 27.3.
- 29 Swift files under `Sources`; application UI is SwiftUI with `NavigationSplitView`, shared `@StateObject` models, and existing Liquid Glass/fallback helpers.
- Network providers: Apple release RSS, Apple GDMF, IPSW.me v4 for full IPSW/device catalog, IPSW.info v1 for OTA. Device and flash operations delegate to optional external tools (`libimobiledevice`, `cfgutil`).
- Persistence uses atomic JSON files; there is no relational database or migration framework.
- No separate `.xcodeproj` target was enumerated by Xcode; the active build is Swift Package based.

## Baseline

- Xcode BuildProject: passed, 0 reported errors and 0 warnings.
- Xcode RunAllTests: 21 passed, 0 failed.
- Xcode RunProject: app launched; reported build-and-launch duration 0.42 s (not an isolated cold-start measurement). App was stopped afterward.
- Packaged bundle launch: `open -n` returned Launch Services `kLSNoExecutableErr`; the bundle's executable exists, is executable ARM64 Mach-O, and its plist/signature validate. Direct executable launch terminated with status 134 in this environment. Xcode's Swift Package RunProject launch succeeds. Treat the hand-assembled `.app` launch path as unresolved.
- Instruments/xctrace: unavailable. The CLI crashes before listing templates because the environment denies writes to its Instruments Analysis Core cache. Retrying with elevated command execution and an alternate temporary home did not change this.
- Process CPU/RSS sampling: unavailable because process enumeration via `ps` is denied in this environment. No numeric CPU, memory, GPU, disk, network-throughput, energy or thermal baseline is claimed.

## Source review findings

- Large-file hashing and IPSW manifest reads use bounded chunks and run off the UI actor.
- Download delegate progress is throttled to at most four UI updates per second; the queue is serial and persists JSON state.
- Release-feed cache I/O already uses the asynchronous atomic store. GDMF cache I/O and JSON decoding were synchronous in a UI-owned refresh path; this follow-up moved those operations to utility-priority detached tasks.
- Apple RSS XML parsing previously resumed on the caller's UI actor and created a date formatter for every item. Parsing now runs on a utility task and reuses a formatter per feed.
- Release and catalog refresh use periodic SwiftUI tasks; verify cancellation/lifecycle behavior and duplicate fetch suppression during UI redesign.
- Network diagnostics currently issue body-bearing GET requests for configured sources; response payload size and transfer cost should be measured and capped where suitable.
- External-process output is collected using pipes; stress-test large output and termination behavior before changing process handling.
- Fixed HTTPS URL force unwraps are compile-time constants; no `try!` or `fatalError` was found in the source scan.

## Limitations

No hardware device, controlled local HTTP server, representative multi-gigabyte IPSW, or Instruments trace was available. Performance changes must not claim improvement until measured under repeatable conditions.

## Follow-up audit (2026-12-06)

- Reconfirmed the active Xcode build succeeds before edits; the app launches with Xcode Run.
- Reattempted a 5-second Time Profiler capture with `xctrace`; Instruments still terminates before capture because it cannot write its `com.apple.dt.InstrumentsCLI` cache (`NSCocoaErrorDomain Code 513`). No CPU/RAM/GPU or energy claim is made.
- Moved GDMF cache reads, writes, and catalog JSON decoding away from the SwiftUI caller's execution context. Xcode build passed afterward and all 22 tests passed.
- Moved RSS parsing off the UI execution path. Follow-up build passed and all 22 tests passed.
