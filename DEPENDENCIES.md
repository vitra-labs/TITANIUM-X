# Dependencies

## Swift package dependencies

None declared in `Package.swift`.

## Optional host tools

- `libimobiledevice` (`idevice_id`, `ideviceinfo`, optional `idevicediagnostics`, `idevicebackup2`) for read-only USB information and device backup.
- Apple Configurator Automation Tools (`cfgutil`) for delegated Update/Restore operations.
- `/usr/bin/unzip` for IPSW manifest extraction and archive integrity checks.
- `/usr/bin/log` for recent unified application logs.

These are runtime integrations, not Swift package dependencies. Availability is checked at runtime. Verify licenses, platform compatibility and distribution terms before bundling any tool.
