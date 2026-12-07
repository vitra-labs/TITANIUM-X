# Memory analysis

## Observed

- IPSW hashing streams 1 MiB chunks; BuildManifest reading streams 64 KiB chunks and stops at 16 MiB.
- URLSession download tasks write to temporary files rather than loading the full firmware into a `Data` value.
- Release and GDMF catalog requests use `data(for:)`, so their response bodies are held in memory. Payload sizes have not been benchmarked or capped.
- Release cache file I/O and JSON encoding/decoding now run in utility-priority detached tasks through `AsyncAtomicJSONStore`; decoded release/history arrays are still retained by the main-actor view model. History is capped at 2,000 records, but transient encoded/decoded copies can coexist.

## Measurement status

Allocations/Leaks traces and process RSS sampling could not run in this sandbox. No memory leak or peak usage claim is made. Profile representative catalog and IPSW workloads in Instruments before changing ownership or caching.
