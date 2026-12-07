# Device capabilities

| Capability | Current support | Source / limit |
|---|---|---|
| USB device list and UDID | Partial | Optional `idevice_id`; requires host tools and authorization. |
| ProductType, OS version, build, ECID | Partial | `ideviceinfo`, when returned by the connected device. |
| Battery and disk fields | Best effort | Device properties may be absent or differ by OS. Battery health is an estimate derived from reported capacities. |
| iPhone/iPad | Partial | The present scanner is based on libimobiledevice and is primarily tested for iPhone. |
| Apple Watch, Apple TV, Mac, Vision Pro | Not supported by current USB scanner | Firmware catalog families do not imply device-management support. |
| Recovery / DFU detection | Missing | No implemented backend. Do not infer this state from an absent device. |
| Wireless pairing | Missing | No implementation. |

Reports must distinguish directly read values from third-party model-database enrichment; no enrichment is currently claimed by the scanner.
