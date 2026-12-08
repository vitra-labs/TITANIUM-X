# Titanium X

**Advanced iOS Firmware Management, Device Diagnostics & Research Toolkit for macOS**

![Version](https://img.shields.io/badge/version-0.3.1-blue)
![Build](https://img.shields.io/badge/build-7-blue)
![macOS](https://img.shields.io/badge/macOS-14%2B-black)
![Swift](https://img.shields.io/badge/Swift-SwiftUI-orange)
![Status](https://img.shields.io/badge/status-active%20development-yellow)

Titanium X is a native SwiftUI application designed for Apple enthusiasts, technicians, developers and iOS researchers. It brings firmware discovery, downloads, USB diagnostics, recovery tools and local configuration research into a single macOS workspace.

> **Development status:** Version 0.3.1 (Build 7). This project is under active development. Advanced device tweaking is a roadmap goal, not a currently supported capability.

## Contents

- [Features](#features)
- [Installation](#installation)
- [Requirements](#requirements)
- [Building from source](#building-from-source)
- [Technical details](#technical-details)
- [Known limitations](#known-limitations)
- [Roadmap](#roadmap)
- [Feedback](#feedback)
- [References](#references)

## Features

### Apple Release Monitor

- Browse and search Apple software releases.
- Local cache fallback when release feeds are empty or unavailable.
- Apple GDMF catalog integration with conditional HTTP requests using ETag and Last-Modified when supplied.
- Cached results are marked as potentially outdated when network requests fail.

### Firmware Center

- IPSW catalog powered by IPSW.me API v4; OTA catalog powered by IPSW.info.
- Search devices by model name or identifier.
- Firmware records sorted by date and version.
- Direct IPSW downloads from Apple CDN servers.
- Configurable concurrency of one to three downloads.
- Persistent download queue and conditional pause/resume support through URLSession.
- File size and SHA-256 verification when corresponding metadata is available.
- Automatic catalog refresh every hour while Firmware Center is open.
- Third-party firmware signing status information.

### Device Diagnostics

USB diagnostics powered by libimobiledevice, subject to device authorization and data availability:

- ProductType, HardwareModel and Board ID.
- iOS version, build and baseband version.
- Battery charge, cycle count and estimated battery health.
- Used and available storage.
- Read-only One-click Device Audit with JSON export and UDID redaction by default.

Unavailable device values are not fabricated.

### Firmware Research & File Inspector

- Compare firmware builds and component paths declared in IPSW manifests.
- Read top-level Restore.plist metadata on demand without extracting files to disk.
- Heuristic firmware analysis with passed, failed and unknown checks.
- Read-only hexadecimal preview of the first 256 bytes of a file.
- Compare top-level keys in JSON and XML/binary plist files through **System Utilities â†’ Research**.
- Configuration comparison supports files up to 16 MB each; nested values are compared as a single value.

These tools operate on local files and do not modify protected iOS configurations.

### Flash & Recovery Center

- Install compatible IPSW firmware reported as signed using Apple Configurator `cfgutil`.
- Update and Restore operations with double confirmation.
- Recovery Mode entry using `ideviceenterrecovery`.
- Recovery/DFU inspection and recovery tooling using `irecovery`, one device at a time.

**Warning:** Restore erases device data. Update attempts to preserve data but cannot guarantee it in every situation. Back up your device before proceeding and do not disconnect it during installation.

### Native macOS Experience

- SwiftUI interface with System, Light and Dark appearance modes.
- Optional Liquid Glass surfaces on macOS 26 and later.
- Native fallback materials on older supported macOS versions.
- Animations respecting Reduce Motion.
- Application icon included in the bundle.

## Installation

1. Open the **Releases** section of this GitHub repository.
2. Download the latest available `Titanium-X.dmg`.
3. Mount the disk image and copy `Titanium X.app` to Applications.
4. Install the optional dependencies required by the tools you intend to use.

The documented build is ad-hoc signed, not Developer ID signed or notarized. macOS may display a security warning. Only run builds from a trusted source; do not disable system-wide security protections.

## Requirements

| Component | Requirement |
| --- | --- |
| Operating system | macOS 14 or later |
| Liquid Glass | macOS 26 or later |
| Source compilation | Xcode 16 or later; a compatible SDK for enabled features |
| USB diagnostics | libimobiledevice and an authorized device connection |
| Recovery/DFU tooling | libirecovery |
| Firmware installation | Apple Configurator and its Automation Tools |

Install the command-line dependencies with Homebrew:

```bash
brew install libimobiledevice libirecovery
```

For firmware installation, open Apple Configurator and select **Configurator â†’ Install Automation Tools**.

## Building from source

Open `Package.swift` in Xcode and build the `iOSUpdateMonitor` scheme. To run the application directly, use Xcode's Run command.

After building, execute the existing packaging script from the project directory:

```bash
./Tools/build-app.sh
```

Output:

```text
dist/Titanium X.app
```

The documented packaging script uses the Xcode Debug executable rather than the SwiftPM executable, which previously failed at launch in the development environment. Developer ID signing and notarization are recommended for external distribution.

## Technical details

### Firmware data and signing

IPSW.me API v4 supplies IPSW records and Apple CDN URLs. IPSW.info API v1 supplies OTA records. Apple GDMF provides official catalog information but does not independently supply every IPSW URL.

Signing status is reported by a third-party provider and may lag behind Apple. Apple Configurator performs its own checks during installation. Titanium X does not implement a proprietary flashing protocol or promise unsigned firmware downgrades.

### Download behavior

The queue is stored in Application Support. Explicitly paused downloads retain URLSession resume data when available. Interrupted active downloads are requeued from the beginning on the next launch. If resume data is invalid or unsupported by the server, the application reports that the transfer must restart.

Progress updates are limited to four UI updates per second per transfer. Firmware files are downloaded on demand and remain local in the selected destination. Firmware storage requirements can be several gigabytes.

### Privacy

Device audits redact the UDID by default. Local configuration files and diagnostic logs may contain sensitive information; only inspect authorized copies and remove private identifiers before sharing reports.

## Known limitations

- Advanced MobileGestalt and SpringBoard tweaks are not implemented in the documented feature set.
- Protected iOS filesystem access and an up-to-date exploit database are not available.
- No bypasses for sandbox restrictions, Activation Lock, MDM or authentication are provided.
- Recovery/DFU restore has not been validated on physical devices in the documented development environment.
- Firmware manifest comparison does not detect changed file contents when component paths remain identical.
- Firmware metadata and heuristic checks do not establish authenticity or compatibility on their own.
- Download segmentation, bandwidth limits, scheduling, priorities and configurable retries are not supported in the documented feature set.
- Device diagnostics depend on information exposed by iOS.
- Stability and compatibility across all iOS versions, especially beta builds, are not guaranteed.

## Roadmap

The following modules are proposed for future development. They are not claims of currently implemented functionality.

- [ ] Advanced Tweak Engine with compatibility checks and reversible operations.
- [ ] MobileGestalt Studio for authorized configuration analysis.
- [ ] iOS Customization Center.
- [ ] Tweak Package Manager and Tweak Studio.
- [ ] Advanced File Explorer for authorized files and backups.
- [ ] iOS Optimization Lab with verifiable diagnostics.
- [ ] Developer & Modder Toolkit.
- [ ] Experimental Research Lab.
- [ ] Expanded firmware comparison and compatibility database.
- [ ] Backup and Rollback Manager for supported operations.
- [ ] Expanded physical-device testing and distribution signing.

Implementation depends on verified technical feasibility, supported device access and iOS security restrictions.

## Feedback

Report bugs, crashes and feature requests through GitHub Issues. Include the Titanium X version and build, macOS version, iOS version, device model, steps to reproduce and relevant sanitized logs. Never publish pairing records, credentials or private device identifiers.

## References

- [Apple Developer Releases RSS](https://developer.apple.com/news/releases/rss/)
- [Apple GDMF](https://gdmf.apple.com/v2/pmv)
- [IPSW.me API v4](https://api.ipsw.me/v4/devices)
- [IPSW.info OTA API documentation](https://ipsw.info/api/docs)
- [Apple Configurator documentation](https://support.apple.com/guide/apple-configurator-mac/cad789a3f0bd/mac)
- [libimobiledevice](https://libimobiledevice.org/)
- [libirecovery](https://github.com/libimobiledevice/libirecovery)

---

**Titanium X â€” Beyond Firmware Management.**

Designed for macOS. Built for the Apple enthusiast and research community.

Titanium X is an independent project and is not affiliated with, endorsed by or sponsored by Apple Inc.
