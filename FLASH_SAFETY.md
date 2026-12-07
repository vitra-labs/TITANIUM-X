# Flash safety

- Current operations are delegated to Apple Configurator `cfgutil`; the app does not implement a restore protocol.
- The user selects a connected device and downloaded IPSW. The app checks available metadata and requires confirmation; the tool performs its own checks.
- Restore erases device data. A backup action may be offered through `idevicebackup2`; successful backup completion must be verified by the tool output and destination contents.
- No downgrade, Activation Lock bypass, Secure Boot bypass, signature bypass, or automatic destructive operation is supported.
- Real-device and Recovery/DFU validation is not part of automated tests.
- A future flash state machine must prohibit concurrent operations for one device and must not auto-resume a destructive operation after app crash.
