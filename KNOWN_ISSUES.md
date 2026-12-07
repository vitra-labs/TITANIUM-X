# Known issues and limits

- The SwiftPM `.app` packaging script cannot compile the package manifest in this restricted environment (`sandbox-exec: Operation not permitted`). The current local `.app` was assembled from Xcode's successful build product.
- Launch Services currently rejects the hand-assembled bundle with `kLSNoExecutableErr` despite an executable ARM64 binary and valid plist/signature; direct binary launch exits 134. Xcode's RunProject successfully launches the package product, but logs AppIntents/Linkd connection errors and a missing main bundle identifier in the Swift Package run context. Bundle launch packaging remains unresolved and should not be described as verified working.
- IPSW.me and IPSW.info are external catalogs. Their data and signing observations may lag Apple; OTA remains on IPSW.info because the verified IPSW.me v4 endpoint does not include OTA records.
- GDMF cache validators are used when returned by the server; no live Apple network behavior has been integration-tested in this session.
- Instruments profiling cannot currently run in this host environment because the Instruments Analysis Core cannot write its cache (permission error 513); performance numbers remain unavailable.
- Apple RSS is a release announcement feed, not a complete firmware inventory.
- GDMF does not provide every IPSW URL and a match does not prove a specific local IPSW is installable.
- USB inspection requires optional libimobiledevice tools and a paired/unlocked device. Recovery and DFU are not implemented.
- Flash requires Apple Configurator Automation Tools (`cfgutil`); backend availability and supported operation depend on the installed tool and device.
- Download queue is sequential. A download active at app termination may restart from the beginning.
- The risk index is a heuristic, not a certification; unknown source/hash/size/signature evidence increases its caution score. These inputs remain unknown for a local file unless a trusted reference is explicitly attached.
- No complete persistent firmware database, API, plugin system, cloud sync, workflow scheduler, battery trend history, or repair-shop case archive exists yet.
