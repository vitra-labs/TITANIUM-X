# Feature inventory

| Area | Status | Current implementation / limit |
|---|---|---|
| Apple release feed | PARTIAL | RSS parsing, cache, history and notifications; title-based platform/channel classification. |
| Firmware catalog | PARTIAL | IPSW.me API v4 device/firmware records and Apple GDMF availability; OTA records remain on IPSW.info API v1 because v4 does not return OTA. Third-party signing data is observational. GDMF uses ETag/Last-Modified, stale-cache reporting and excludes assets whose expiration is known to have passed. |
| Version ordering | COMPLETED | Numeric marketing-version ordering; build IDs remain opaque. |
| Downloads | PARTIAL | Persistent serial queue, actual URLSession progress, pause/resume when supported, size/hash checks when references exist. No concurrency, configurable retry, rate limit or robust crash resume. |
| Device fleet | PARTIAL | Multi-device scan via optional libimobiledevice, compare two devices, USB history and JSON export. No Recovery/DFU detection. |
| One-click device audit | PARTIAL | USB scan + Apple GDMF comparison and privacy-redacted JSON export. Not tested with physical hardware. |
| Flash / restore | PARTIAL | Update/Restore delegated to Apple Configurator `cfgutil`, with confirmation and optional device backup. Depends on installed tools. |
| Device backup | PARTIAL | Optional `idevicebackup2` full backup. No app-level backup/restore center, schedule or backup verification. |
| IPSW analyzer | PARTIAL | BuildManifest metadata, SHA-256, ZIP test; no full component explorer or binary diff. |
| Firmware risk assessment | PARTIAL | Analyzer displays/export a transparent normalized heuristic with passed/failed/unknown evidence; its zero and 100 boundaries are tested. It cannot supply source, signing, reference hash or expected-size evidence for arbitrary local IPSWs. |
| System utilities | PARTIAL | System info, file inspector, hashes, network probes, storage scan and recent unified logs. |
| Automation, API, plugins, cloud sync | MISSING | No scheduler, local API, plugin execution model, or cloud backend. |
| Battery history / repair shop | MISSING | Current device battery fields are opportunistic live values only. |
| Offline mode | PARTIAL | Cached releases, persisted queue/history and local IPSW analysis are available; freshness is not unified across records. |
