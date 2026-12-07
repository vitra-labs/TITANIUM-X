# Security audit checkpoint

- Firmware downloads require HTTPS and approved Apple CDN hosts; redirects are checked before following.
- Standard URLSession TLS validation remains enabled.
- Device audit JSON redacts UDID by default; inclusion is opt-in.
- IPSW manifest extraction reads a named archive member without extracting the archive and has a size ceiling.
- Firmware risk is labeled as a heuristic, not Apple authenticity certification.
- Flash/restore delegates to installed Apple Configurator tooling and uses explicit confirmation in the UI.

Not fully audited: dependency/software supply chain, external process argument/output hardening under adversarial input, archive bomb behavior, sandbox entitlements, Keychain usage (not currently needed for the observed flows), and hardware restore paths. This document is a checkpoint, not a security certification.
