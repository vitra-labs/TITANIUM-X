# Security

- Remote firmware downloads require HTTPS and a configured Apple CDN host policy; redirects are checked too.
- TLS verification is not disabled. No certificate bypass is configured.
- Hashes establish local identity/integrity or comparison to a supplied reference; they do not prove Apple authenticity by themselves.
- GDMF is Apple-owned availability/applicability data. IPSW.me v4 supplies third-party IPSW metadata and IPSW.info v1 supplies OTA metadata; their signing fields are observations, not Apple attestations.
- Device scan is read-only. Update/Restore is delegated to Apple Configurator tools, with explicit user confirmation; Restore can erase data.
- Device audit exports redact UDID by default. Users may opt in to include it.
- No cloud service, local REST server, arbitrary plugin execution, or privileged command execution is implemented.

Report security issues privately to the project maintainer; do not include device identifiers unless needed and authorized.
