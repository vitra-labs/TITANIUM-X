# Bug and stability review

## Confirmed fixed in current source

- GDMF assets with an expired, parseable `ExpirationDate` are excluded from current-release summaries and audits. Missing or malformed expiry remains unknown. Covered by unit tests.
- Catalog HTTP status interpolation, bounded BuildManifest extraction, conditional GDMF caching, and version/channel ordering have regression coverage.

## Risks to investigate (not confirmed runtime failures)

- RSS cache decoding and encoding happen synchronously in a `@MainActor` view model.
- Network diagnostics fetches response bodies for GET probes; payload size is not currently bounded at this layer.
- External process output is drained to completion without an explicit output-size limit; large or hung tool output needs stress tests and timeout/cancellation handling.
- Resume behavior relies on URLSession resume data; there are no controlled-server tests for interruption, changed ETag, ignored Range, or invalid resume data.
- Refresh tasks and periodic view tasks need lifecycle tests to confirm no duplicate work during navigation or multiple windows.

No newly confirmed crash, race, leak, deadlock, or rendering regression was observed in the source scan or baseline test run. Hardware and stress behavior remain unverified.

## Fixed in follow-up

- GDMF catalog cache access and JSON parsing could run synchronously in a SwiftUI-owned refresh call. Moved cache load/save and catalog decoding to utility-priority detached tasks. Validation: Xcode build passed; 22 tests passed. Instruments profiling remains unavailable, so responsiveness improvement is not numerically measured.
- Apple RSS XML parsing and per-entry `DateFormatter` construction could also run on the UI execution context. Parsing now runs on a utility task with one formatter per feed.
