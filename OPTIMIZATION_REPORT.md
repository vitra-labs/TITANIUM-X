# Optimization report

The baseline build and tests pass, while Instruments and process metrics are blocked by environment permissions. No quantified performance improvement is claimed.

This checkpoint moves release-cache file I/O and JSON serialization off the main-actor view model using utility-priority detached tasks, preserving atomic writes and legacy cache decoding. Existing efficiencies observed: streaming 1 MiB hash reads, bounded 64 KiB BuildManifest reads, serial download execution, and 250 ms progress publication throttling.

Next work should be measurement-led: bound diagnostic response bodies, validate task cancellation, and test download resume semantics using a local controllable HTTP server. Preserve the existing one-download safety limit until server behavior is verified.
