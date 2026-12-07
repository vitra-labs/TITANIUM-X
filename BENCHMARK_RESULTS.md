# Benchmark results

Date: 2026-12-06. Baseline collected before the next code change.

Host toolchain: Apple Swift 6.4.2, macOS SDK 27.2, arm64 host targeting macOS 27.3; package deployment target is macOS 14.

| Measurement | Baseline | Method / status |
|---|---:|---|
| Debug build | Passed | Xcode BuildProject; no warnings reported |
| Unit tests | 21 / 21 passed | Xcode RunAllTests |
| Xcode build-and-launch | 0.42 s | Xcode RunProject; includes build/cache effects, not a cold-start timing |
| Launch Services `.app` launch | Failed | `open -n` reports `kLSNoExecutableErr`; plist, executable presence/bit and ad-hoc signature were checked. Xcode RunProject still launches the Swift Package product. |
| CPU idle / under load | Not measured | xctrace blocked by environment cache write denial |
| RAM idle / peak | Not measured | process sampling denied; no Instruments Allocations trace |
| GPU / frame pacing | Not measured | no SwiftUI/Metal trace available |
| Disk / network throughput | Not measured | no representative workload or Instruments trace |
| Energy / thermal | Not measured | no Energy Log or thermal workload capture |

## Post-patch validation (2026-12-06)

| Check | Result | Method |
|---|---:|---|
| Build after async cache change | Passed, 3.92 s | Xcode BuildProject; no warnings reported |
| Unit tests after async cache change | 22 / 22 passed | Xcode RunAllTests, including async atomic-store compatibility |
| Xcode RunProject after patch | Launched, 0.21 s | Package product ran; startup emitted AppIntents/Linkd and missing-bundle-ID errors described in `KNOWN_ISSUES.md` |
| CPU/RAM/GPU/network/disk/energy | Not measured | Same environment restrictions as baseline; no quantified optimization claim |

Do not compare future metrics against unavailable values. Use the same host, build configuration, workload, cache state, and observation duration for before/after measurements.

## Follow-up source optimization (2026-12-06)

| Check | Result | Method |
|---|---:|---|
| Pre-change Xcode build | Passed | Xcode BuildProject |
| Post-change Xcode build | Passed | Xcode BuildProject |
| Regression tests | 22 / 22 passed | Xcode RunAllTests |
| Instruments Time Profiler | Unavailable | `xctrace record` aborted before capture: Instruments Analysis Core could not write its cache (permission error, code 513) |

GDMF cache work and RSS parsing were moved off the UI execution path. CPU/UI impact has not been numerically benchmarked; no percentage improvement is claimed.
