# Titanium X — Firmware & Research Update

This release introduces major improvements to Apple firmware management, iOS device diagnostics, and advanced research tools, laying the foundation for future iOS modding, tweaking, and customization capabilities.

## What's New

### Firmware Center
- Comprehensive IPSW and OTA firmware catalog.
- Apple GDMF and IPSW.me API v4 integration.
- Direct firmware downloads from Apple CDN servers.
- Concurrent downloads with persistent download queue.
- Download pause and resume support.
- SHA-256 integrity verification when available.
- Automatic firmware catalog refresh.
- Firmware manifest analysis and comparison across different builds.

### Research & Modding Tools
- BuildManifest.plist and Restore.plist analysis.
- File Inspector with hexadecimal preview.
- JSON and Plist configuration comparison.
- Local configuration research tools.
- Firmware compatibility analysis.
- Foundation for future iOS tweaking and customization capabilities.

### Advanced Device Diagnostics
- USB diagnostics powered by libimobiledevice.
- Detailed hardware and software information.
- Battery health and charging cycle analysis.
- Device storage information.
- Baseband and hardware identification.
- One-click Device Audit.
- Diagnostic report export in JSON format.

### Flash & Recovery Center
- Firmware installation through Apple Configurator.
- Update and Restore operations.
- Recovery Mode and DFU Mode tools.
- Device compatibility checks.
- Firmware signing status checks through third-party providers.
- Additional safety confirmations for destructive operations.

### User Interface
- Modern SwiftUI interface.
- Native Liquid Glass support on macOS 26 and later.
- Light, Dark, and System appearance modes.
- Adaptive animations.
- Native fallback materials for older macOS versions.
- Redesigned application icon.

### Performance & Reliability
- Persistent firmware download queue.
- Improved firmware catalog caching.
- Reduced unnecessary download progress updates.
- Improved handling of unavailable network services.
- Conditional Apple GDMF catalog requests.
- Local cache fallback when remote services are unavailable.

## System Requirements

- macOS 14 or later.
- libimobiledevice for USB diagnostics.
- libirecovery for Recovery and DFU operations.
- Apple Configurator and Automation Tools for firmware installation.
- Xcode 16 or later when building from source.

## Known Issues & Limitations

Titanium X is currently under active development. This release may contain bugs, stability issues, and compatibility limitations, particularly when used with iOS beta firmware.

Advanced tweaking, MobileGestalt modification, SpringBoard customization, and protected iOS filesystem access are not currently implemented.

Recovery and DFU restore operations have not been fully validated on physical devices.

Firmware signing information is provided by third-party services and may not immediately reflect Apple's current signing status.

The application is currently ad-hoc signed and has not been notarized by Apple.

Always create a complete backup before performing firmware updates or restore operations.

## Upcoming Features

The following modules are planned for future releases:

- Advanced Tweak Engine.
- MobileGestalt Studio.
- iOS Customization Center.
- Tweak Package Manager.
- Advanced iOS File Explorer.
- iOS Optimization Lab.
- Developer & Modder Toolkit.
- Experimental Research Lab.
- Advanced Firmware Comparison.
- Tweak Compatibility Database.
- Backup and Rollback Manager.

Availability will depend on iOS security restrictions and verified technical compatibility.

## Feedback & Bug Reports

If you encounter bugs, crashes, unexpected behavior, or compatibility issues, please open an issue on GitHub.

Include your macOS version, iOS version, device model, and relevant diagnostic logs whenever possible.

Community feedback is essential to improving Titanium X.

---

**Titanium X — Beyond Firmware Management.**

Built for enthusiasts, developers, technicians, modders, and iOS researchers.

Designed for macOS. Engineered for the Apple ecosystem.

*Titanium X is an independent project and is not affiliated with, endorsed by, or sponsored by Apple Inc.*
