# Titanium X roadmap

This roadmap is an implementation plan, not a claim that every requested module exists.

## Current priority order

1. **Stabilize current app:** complete the audit inventory, keep the Xcode build green, fix known defects, add focused tests around catalog parsing and analyzer process handling. Status: in progress; HTTP status reporting, bounded manifest reads, validator response policy, risk evidence scoring and GDMF expiration filtering are covered.
2. **Firmware engine:** provenance/freshness records, retained observations, cache validators where supported, duplicate handling, source discrepancy report and complete stable/beta/RC classification. Status: partial; GDMF validators/stale fallback are implemented, historical observations and source comparison remain.
3. **Download engine:** local HTTP integration tests first; then safe retry, queue restoration, Range/ETag validation, parallelism and rate limits only when server semantics are proven.
4. **Device engine:** service abstraction and test fixtures; document exact fields by tool; device health/audit report; add Recovery/DFU only through a supported backend.
5. **Flash and recovery:** explicit state machine around Configurator, preflight report, operation recorder and safe cancellation boundaries; validate only with non-production test devices.
6. **Backup and support:** application settings/history backup, verification and non-destructive restore; support bundle with preview and redaction.
7. **Forensics and diagnostics:** bounded archive reading, manifest/components, local diff, repair knowledge sourced from documentation, exports.
8. **UX and accessibility:** navigation/command palette, Liquid Glass use, keyboard, VoiceOver, Reduce Motion/Transparency and multi-window review.
9. **Automation/API/plugin/cloud:** local opt-in designs only after security boundaries and tests; no fake cloud service or arbitrary plugin loading.
10. **Performance, security and distribution:** Instruments baselines, threat review, migration/crash tests, Developer ID and notarization when signing credentials are available.

## Current checkpoint

See [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md), [KNOWN_ISSUES.md](KNOWN_ISSUES.md), and [TESTING.md](TESTING.md). The latest verified increment adds Device Audit, firmware evidence scoring, conditional GDMF caching, and bounded manifest reading. Hardware-level flash, Recovery/DFU, live source validators and end-to-end downloads remain unvalidated.
