# Changelog

## Modifiche successive alla build 7 — 2026-12-08

- La build Release universale per Apple Silicon e Intel è stata generata e firmata ad hoc. L’avvio su Mac Intel e il funzionamento con dispositivi fisici non sono stati verificati.
- Ultima verifica: 34 test superati. I test di connessione hanno usato risposte simulate; non è stata misurata la stabilità su una rete reale.

### Localizzazione — integrazione Google Cloud Translation
- Aggiunto un generatore opzionale per completare i dizionari spagnolo e francese tramite l'API ufficiale Google Cloud Translation Basic, con anteprima dei volumi e chiave fornita tramite ambiente.
- Le traduzioni manuali mantengono la precedenza; i dati personali non vengono inviati e le traduzioni automatiche richiedono revisione prima della distribuzione.

### Localizzazione — dizionari integrati
- Ampliate le traduzioni locali spagnole e francesi senza richiedere servizi esterni o chiavi per l’utilizzo.

### Configurazione iniziale
- Aggiunta configurazione rapida con lingua, tema, Liquid Glass e aggiornamenti.
- Aggiunti controlli locali non distruttivi su firma del pacchetto, cartella dati e presenza degli strumenti opzionali per dispositivi, backup, Recovery e Apple Configurator.

### Stabilità dei download
- Lo spostamento dei firmware non blocca più il thread grafico; i file concorrenti mantengono nomi distinti.
- Le interruzioni con dati di ripresa disponibili passano in pausa, con possibilità di riprendere o annullare.
- Aggiunto un avviso se la coda non può essere salvata e corretti indicatori di trasferimento e valori di intervallo non validi.

### Connessione ai server
- Aggiunti tentativi limitati per errori temporanei nelle richieste di cataloghi e feed, rispettando Retry-After e l’annullamento.
- I download attendono la rete quando la connessione iniziale non è disponibile e mostrano lo stato di attesa.


## 0.3.1 (Build 7) — 2026-12-08

- Added partial Spanish and French localizations, with English or Italian fallback for untranslated strings and an explicit notice in settings.
- Added a Backup and Export sidebar entry using the existing device backup and export actions, with shortcuts to firmware exports.

### App and compatibility

- Package Titanium X as a universal `arm64` and `x86_64` app for macOS 14 or later; Intel execution and graphical launch remain unverified in this environment.
- Check the app bundle's signature asynchronously at startup and verify it after packaging. The ad-hoc signature detects modifications that invalidate it but does not authenticate the publisher or prevent re-signing.
- Refresh the in-app release notes in Italian and English; existing installations are offered the notes once after the build changes.

### Device and Mac tools

- Add a Mac hardware view with processor, nominal clock when available, default GPU, physical memory and user-volume capacity. Live clock measurement and clock adjustment are not available.
- Add Mac battery charge, cycle count and estimated health where exposed by the system; the estimate can differ from macOS Battery Health.
- Add an Advice Center with Apple support links and guidance on security, performance, batteries, scams and hardware; it does not scan or diagnose devices.
- Add an on-demand network speed test in the sidebar and network diagnostics using macOS `networkQuality`; it transfers download and upload data and can consume substantial bandwidth.
- Add Mac storage inspection and user-confirmed moving of selected files to Trash, plus thermal-state guidance.
- Add USB device diagnostics and a Recovery request. Recovery/DFU identification requires external tools; the experimental erase-and-restore path requires explicit confirmation and has not been verified on physical hardware.

### Firmware and research

- Support one to three simultaneous firmware transfers, with persistent queue, cancellation and pause/resume when supported. Validate trusted Apple download URLs and available size and checksum metadata.
- Protect unreadable or inconsistent saved download queues from being overwritten, and fix cancellation and temporary-file handling.
- Load the Apple catalog and device firmware feed concurrently; avoid stale comparisons and false missing-build warnings after feed errors. Reuse a short-lived device catalog cache.
- Support read-only IPSW manifest and Restore.plist inspection, firmware manifest comparison, local JSON/plist comparison and a short hex preview. These results do not establish authenticity, full compatibility or access to protected iOS files.

### Interface and stability

- Apply native Liquid Glass to supported interactive controls, with material fallbacks and Reduce Motion, Reduce Transparency and increased-contrast support. Provide theme, accent, glass style, tint and density settings.
- Make the Matrix background optional and disabled by default; keep the Metal 4 background experimental and compile its pipeline asynchronously.
- Reduce sidebar navigation work and render release rows lazily. No measured performance improvement is claimed.
- Add dashboard security advice, an animated developer signature and the Titanium X app name.

### Verification and limitations

- Xcode build and 28 existing tests passed during the update. The tests do not cover every screen or hardware operation.
- App launch and appearance have not been comprehensively verified in a graphical session. Instruments profiling was blocked by environment permissions.
- iOS protected-file editing, a complete tweak engine, exploit discovery and bypass of device authentication are not implemented.

## Research tools — work in progress (2026-12-08)

The following entries preserve the development history. Later entries above describe the current behavior when individual notes below have been superseded.

- Added universal arm64 and x86_64 packaging for macOS 14 and later; Intel execution remains unverified on physical hardware.

- Added asynchronous startup signature integrity verification and a post-build signature check; ad-hoc signing does not authenticate the publisher.

- Avoid creating Liquid Glass containers and sidebar glass transitions when the effect is disabled or Reduce Transparency is active.

- Render release lists lazily and avoid repeatedly filtering the entire list for each row.

- Reduced work during sidebar navigation by removing forced destination identity changes and avoiding glass effects on every default button and static themed panel.

- Fixed overlapping firmware/catalog refreshes and avoid reporting a build as missing when its firmware feed failed to load.

- Extended native glass button styling across application sections while keeping standard styles for reduced transparency and older macOS versions.

- Use native Apple Liquid Glass button styling for selected primary actions, with accessible and older-macOS fallbacks.

- Compile the optional Metal background shader and pipeline asynchronously using Apple Metal APIs.

- Refined shared panel materials and page-header icon styling while preserving increased-contrast and reduced-transparency support.

- Added an on-demand macOS networkQuality speed test and renamed the packaged app Titanium X.

- Expanded Mac hardware information with the default GPU, physical RAM, and user volume capacity and available space.

- Added Mac battery charge, cycle count and estimated health where the system exposes the required values.

- Added CPU information and nominal clock when exposed by macOS, with unavailable states for live clock and clock adjustment.

- Added an Italian and English Advice Center with Apple support links for security, performance, battery, malware and hardware.

- Share a short-lived device catalog cache between search and browsing and avoid repeated firmware list filtering within the content view.

- Fetch the Apple catalog and device firmware metadata concurrently while preserving their comparison.

- Disabled the Matrix background by default after reports of lag; its optional animation and the developer signature update less frequently.

- Added an optional animated Matrix-style background with an Apple glyph and motion accessibility support.

- Added startup validation for saved download queues, with a warning and protection against overwriting unreadable or inconsistent data.

- Fixed download cancellation persistence, cancellation during checksum failure, restored URL validation and reporting after cross-volume staging cleanup; hash reads now propagate I/O errors.
- Serialized initial release-cache loading and kept refresh loading state consistent during notification delivery.

- Updated the in-app release notes and build number so existing installations see the changelog once after updating.
- Added dashboard security advice in Italian and English.

- Increased the default backing density of interactive glass and added a separate density control in Appearance settings.
- Reduced unnecessary Metal background redraws on unrelated SwiftUI updates and coalesced download progress callbacks before dispatching to the main actor.

- Added persistent firmware download profiles for one, two or three concurrent transfers; changing the limit does not interrupt active transfers.

- Added a Mac care view with estimated available storage, thermal advice and user-confirmed moving of selected regular files to Trash.

- Added experimental ECID-targeted Recovery/DFU restore through cfgutil, limited to erase-and-restore with explicit confirmation and a fresh identity and firmware preflight. Not verified on physical hardware.

- Enabled up to two concurrent firmware downloads with per-task progress, pause, cancellation, verification and queue persistence.

- Added a manual, read-only Recovery/DFU mode query via irecovery, omitting unique identifiers.
- Fixed duplicate acquisition of security-scoped access when starting queued downloads.

- Added a confirmed, device-targeted Recovery request using libimobiledevice; detection and flashing in Recovery/DFU remain unavailable.
- Bounded external process output while continuing to drain its pipe, and removed the automatic timeout that could interrupt a slow firmware restore.

- Added advanced battery diagnostics with raw capacity values when available and explicit unavailable states for battery temperature and USB speed.
- Avoid using an ambiguous MaximumCapacity value as a raw capacity in battery-health estimation.

- Removed the duplicate System Utilities heading and the per-control Metal overlay; the experimental Metal background is now off by default and can be enabled in settings.

- Added on-demand Metal 4 highlights to the window background and hovered interactive glass controls on supported macOS 26 GPUs; shared shader pipeline caching, native fallbacks and accessibility settings are preserved.

- Added IPSW manifest path comparison, a read-only 256-byte hex preview and key search in the local configuration comparison.

- Added a non-destructive recovery guidance section linking to Apple's instructions; Recovery and DFU detection are not implemented.
- Expanded USB device diagnostics and comparisons with HardwareModel, Board ID and baseband version when provided by the device; missing storage is explicitly reported.

- Added optional read-only Restore.plist inspection to the IPSW analyzer, with bounded extraction and explicit handling for missing or invalid metadata.

- Added a read-only comparison of top-level keys in local JSON and XML/binary property lists, with a 16 MB input limit and changed-only filtering.
- Added a test covering added, removed, changed and unchanged keys, and invalid input.
- This is not an iOS tweak engine or device compatibility check; protected device configurations remain inaccessible.

## Titanium interface — work in progress (2026-12-07)

- Tuned sidebar selection with native matched-geometry Liquid Glass transitions and motion-aware spring animation.

- Added a clear native Liquid Glass style and a persisted control for glass tint intensity, with a regular-style option.
- Retained solid surfaces for Reduce Transparency and regular glass for increased contrast.

- Apply the selected appearance and accent at the window root so navigation, controls and presented sheets share the same theme.

- Apply the selected light or dark color scheme to the view hierarchy so semantic text matches themed surfaces.
- Use appearance-adaptive accent colors with higher contrast and primary text for selected navigation and status badges.
- Apply interactive Liquid Glass directly to the selected sidebar control and add motion-aware hover feedback.

- Restructured the local firmware library and IPSW analyzer headers and grouped their actions.
- Refined the utilities tab bar and added an appearance summary to settings.

- Grouped firmware search and network diagnostic controls into consistent work areas.
- Redesigned device catalog selection as a unified list and clarified download queue rows.
- Restyled release notes as a structured list with separators.

- Reordered the dashboard around operational metrics and introduced a more compact detail header.
- Refined shared system materials and simplified device and firmware visual hierarchy.
- Improved wrapping for dashboard action and metric labels.

- Unified tracker, storage, downloads and utilities summaries with the shared TitaniumMetric component and adaptive grids.
- Added empty search states for devices and the firmware library, and explicit feed error status.
- Guarded device storage display against negative availability and integer overflow.
- Displayed the refresh shortcut in the command palette.

- Simplified the sidebar brand and detail header to give the working area more space.
- Revised shared screen headings and the dashboard feed summary around operational information.

- Added a confirmation before deleting downloaded firmware in either queue view.
- Made device and network diagnostic controls adapt to narrow windows.
- Replaced interactive glass on decorative header icons with static surfaces.

- Extracted shared Titanium appearance and motion tokens into the executable target's DesignSystem directory.
- Added recent download activity from the actual queue to the dashboard.
- Clear previous firmware results when the selected device changes, preventing stale results from being presented under the new model.

- Added cancellable, debounced IPSW.me model search to the command palette; choosing a model opens its firmware catalog.
- Added a compact status bar and keyboard-selection scrolling to the command palette.
- Clamped invalid firmware refresh intervals consistently with the release tracker.
- Build and 25 existing tests pass. A second Time Profiler attempt remained blocked by Instruments cache permissions.

- Added the existing refresh-all action to the command palette and kept firmware refresh behavior shared with the toolbar.
- Fixed the packaging script to locate the current Xcode DerivedData product; generated and verified an ad-hoc signed debug app.
- A Time Profiler capture was attempted but Instruments could not write its cache directory in this environment; no performance comparison is claimed.

- Created the geometric Titanium X app icon with AppKit and regenerated the iconset and ICNS.
- Added dashboard retry and initial loading states.
- Made download actions accessible, respected Reduce Motion, and guarded progress, speed, and ETA formatting against invalid values.
- Xcode's device-interaction service does not support macOS; interactive visual and hardware validation remains outstanding.

- Added persisted Titanium Black, Silver, Midnight and Light themes, plus a system-adaptive mode and accent choices.
- Applied shared theme surfaces across existing screens, while retaining native Liquid Glass for interactive controls and accessibility fallbacks.
- Restored the last selected section and added a contextual native inspector with real feed and download counts.
- Added ranked fuzzy section search and arrow-key selection to the command palette.
- Preserved the previous dark appearance preference and added sidebar tooltips.
- Xcode build and the 25 existing tests pass. Visual, hardware and performance validation remain outstanding; the complete interface redesign is not finished.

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
