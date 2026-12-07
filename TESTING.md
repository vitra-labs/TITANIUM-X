# Testing

## Current baseline (2026-12-06)

- Xcode `BuildProject`: passed.
- Xcode `RunAllTests`: 21 passed, 0 failed.
- Tests cover Apple CDN URL validation, artifact size/hash and manifest parsing, standard file hashes, risk evidence scoring at its boundaries, conditional catalog response handling, expiration filtering for catalog assets, JSON persistence, queue metadata, USB event history, and version ordering.

## Not covered yet

No live GDMF validator behavior, firmware download/resume, HTTP Range, external process integration, device USB hardware, Configurator restore, UI automation, database migration, or performance tests. Do not run destructive restore operations in automated tests.

## Required next fixtures

Use a local controllable HTTP server for download success, redirect rejection, HTTP errors, interrupted transfer, and resume behavior. Use small local ZIP/plist fixtures for IPSW tests. Hardware validation must be explicitly recorded separately from unit-test results.
