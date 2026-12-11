# Titanium X

### Advanced iOS Management, Firmware Research & Customization Toolkit for macOS

![Platform](https://img.shields.io/badge/Platform-macOS-black)
![Language](https://img.shields.io/badge/Language-Swift-orange)
![UI](https://img.shields.io/badge/UI-SwiftUI-blue)
![Architecture](https://img.shields.io/badge/Architecture-Universal-green)
![Status](https://img.shields.io/badge/Status-Active_Development-yellow)

## Overview

**Titanium X** is an advanced macOS toolkit designed for iOS enthusiasts, developers, technicians, firmware researchers and device customization.

Originally developed as iOS Update Monitor, Titanium X aims to provide a unified environment for Apple firmware management, device diagnostics, system customization, backup management and experimental iOS research.

Built with Swift and SwiftUI, Titanium X combines native macOS technologies with a modern Liquid Glass design system.

## Key Features

### Firmware Center

- Apple software release monitoring.
- Stable, beta and Release Candidate tracking.
- IPSW and OTA firmware catalog.
- Firmware signing status monitoring.
- Direct downloads from Apple servers.
- Download queue management.
- Pause and resume support.
- Firmware integrity verification.
- Firmware archive analysis.

### Device Manager

- USB device detection.
- Device information and diagnostics.
- iOS version and build identification.
- UDID and hardware information.
- Battery diagnostics.
- Device connection history.
- Pairing verification.
- Recovery mode utilities.
- Diagnostic report export.

### MobileGestalt Studio

- MobileGestalt configuration analysis.
- Hardware capability inspection.
- Feature flag exploration.
- MobileGestalt key database.
- Local configuration editing.
- Compatibility research.

### Tweak Studio

- Integrated Swift source editor.
- Local tweak development.
- Swift compiler verification.
- Property list editing.
- Configuration validation.
- Experimental tweak research.

### Advanced Tweak Engine

Development features include:

- Local tweak simulation.
- Configuration previews.
- Property list modification.
- Backup and rollback.
- Compatibility validation.
- Tweak package management.

### GoldenNugget Integration

Titanium X is being extended with an experimental GoldenNugget integration, combining a native SwiftUI interface with a Python-based backend.

Development modules include:

- Tweak Library.
- SpringBoard customization.
- MobileGestalt customization.
- Status Bar Studio.
- PosterBoard Studio.
- Icon Themes Studio.
- Passcode Theme Studio.
- Daemon Manager.
- Preset Manager.
- Engine configuration and diagnostics.

These features are under active development and may not be available in every distributed build.

### Backup & Modding Center

- Local backup management.
- Backup workspace creation.
- Original backup protection.
- Configuration export.
- Experimental modified restore integration.
- Safety validation.

Automatic preset modification and modified restore remain disabled until the engine and backup management procedures have been properly verified.

### Research Center

- SHA-256 file hashing.
- File comparison.
- Firmware integrity analysis.
- Diagnostic report generation.
- JSON export.
- Asynchronous file processing.

### Advanced File Explorer

- AFC file browsing.
- Authorized device filesystem inspection.
- Local file analysis.
- Property list inspection.
- File export.

### Developer Console

- Device communication diagnostics.
- Pairing inspection.
- Application package analysis.
- Mach-O inspection.
- Entitlement inspection.
- Diagnostic logging.

### Experimental Lab

- iOS beta research.
- Compatibility investigation.
- CVE research.
- Experimental feature exploration.
- Firmware and system behavior analysis.

### Additional Utilities

- Network Speed Test.
- Mac Battery Diagnostics.
- Storage Manager.
- Backup & Export.
- Command Palette.
- Device Fleet Management.

## Native Liquid Glass Interface

Titanium X is designed around Apple's native macOS interface technologies.

- Interactive Liquid Glass surfaces on supported macOS versions.
- Native SwiftUI components.
- Adaptive navigation sidebar.
- Light and Dark Mode.
- Responsive window layouts.
- Keyboard shortcuts.
- Accessibility support.
- Reduced transparency support.
- Apple Silicon-oriented performance.

Older macOS versions use compatible material-based interface components.

## Multilingual Support

Titanium X is transitioning toward a unified multilingual localization system.

Target languages:

- Italian
- English
- Spanish
- French
- German
- Portuguese
- Russian
- Simplified Chinese
- Japanese
- Korean

Localization coverage varies between modules. Additional languages are currently experimental.

## System Requirements

| Component | Requirement |
|---|---|
| Operating System | macOS 14 or later |
| Native Liquid Glass | macOS 26 or later |
| Processor | Apple Silicon or Intel |
| Device connection | USB |
| Internet connection | Required for online services |
| Development environment | Xcode |
| Experimental modding backend | Python |

Additional dependencies may be required for device communication, diagnostics and experimental modding.

## Installation

1. Download Titanium X from the GitHub Releases section.
2. Open the downloaded disk image.
3. Drag Titanium X into the Applications folder.
4. Launch the application.
5. Connect your iPhone or iPad when required.

Experimental GoldenNugget modules may require separate engine configuration and Python dependency installation.

## Building from Source

Clone the project repository and open the Swift package using Xcode.

```bash
swift build -c release
```

For native Liquid Glass development, use an Xcode version containing the macOS 26 SDK or later.

Experimental Python modules require additional dependencies and engine configuration.

## Architecture

Titanium X is designed around a modular architecture.

```text
Titanium X
├── SwiftUI Interface
├── Liquid Glass Design System
├── Firmware Catalog Core
├── Download Manager
├── Device Diagnostics
├── MobileGestalt Studio
├── Tweak Engine
├── Research Center
├── Backup Management
├── Localization Engine
├── SafetyGate
└── Experimental Python Backend
```

## Security & Safety

Titanium X prioritizes device integrity and transparent operation.

The experimental SafetyGate architecture is designed to prevent unverified device modifications and restore operations.

- Original backup protection.
- Explicit user authorization.
- Configuration validation.
- Compatibility checks.
- Fail-closed command handling.
- Local configuration previews.
- Restricted device filesystem access.

Titanium X does not guarantee that experimental modifications are compatible with every iOS version or device.

Always create a complete backup before performing device modifications.

## Project Status

**Active development — Experimental**

Titanium X continues to evolve toward a comprehensive native macOS platform for Apple device management and iOS research.

Some modules described in this README represent development features rather than functionality included in the current binary release.

### Roadmap

- Complete native SwiftUI modding editors.
- Verified modified backup and restore engine.
- Full multilingual localization.
- Automated dependency management.
- Expanded firmware research tools.
- Advanced compatibility database.
- Improved device diagnostics.
- Performance and stability improvements.
- Standalone distribution.
- Production-ready release.

## Third-Party Technologies

Titanium X uses or integrates technologies including:

- Swift
- SwiftUI
- AppKit
- CryptoKit
- ZIPFoundation
- libimobiledevice
- IPSW.me
- IPSW.info
- Apple GDMF
- GoldenNugget
- pymobiledevice3

Third-party components remain subject to their respective licenses. GoldenNugget integration must comply with its original licensing requirements.

## Disclaimer

Titanium X is an independent research and device management project.

It is not affiliated with, endorsed by or sponsored by Apple Inc.

Experimental iOS modifications may cause instability, data loss or unexpected device behavior. Users are responsible for understanding the risks associated with device customization.

## Developer

**R00tByT3**

Creator and developer of Titanium X.

---

**Titanium X — Explore. Customize. Research.**

*Built for macOS. Designed for iOS enthusiasts.*
