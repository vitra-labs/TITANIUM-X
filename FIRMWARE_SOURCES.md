# Firmware sources

| Source | Ownership | Used for | Important limit |
|---|---|---|---|
| `https://developer.apple.com/news/releases/rss/` | Apple | Release announcements | Not a complete firmware catalog. |
| `https://gdmf.apple.com/v2/pmv` | Apple | Software availability/applicability metadata | Does not provide all IPSW links or signing attestations. |
| `https://api.ipsw.me/v4/devices` and `/v4/device/{identifier}?type=ipsw` | Third party (IPSW.me) | Device inventory and IPSW records, including build, date, reported signing state, size, hash, and Apple CDN URL | Current primary source for IPSW records. Independently maintained and not an Apple signing attestation. The catalog order is normalized locally. |
| `https://ipsw.info/api/v1/ota/{identifier}` | Third party (IPSW.info) | OTA records only | IPSW.me v4 does not return OTA records in the verified response; OTA remains separately attributed and may lag. |
| Apple CDN hosts | Apple | Firmware payload delivery | URL policy and final redirect validation are required. |

Record source and check time in new reports. Never silently merge contradictory source values.

## Endpoint check

On 2026-12-06, `GET https://api.ipsw.me/v4/device/iPhone17,2?type=ipsw` returned an `identifier`, device metadata, and a `firmwares` array with `version`, `buildid`, `releasedate`, `signed`, `filesize`, `sha256sum`, and Apple CDN `url`. The first live record at check time was iOS 27.2.1 (24B156). `GET https://api.ipsw.me/v4/devices` returned a JSON device array. The app does not cache these IPSW responses, so a failed refresh reports an error instead of presenting an old cache as current.
