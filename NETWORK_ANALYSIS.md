# Network analysis

Providers use URLSession with platform TLS validation and connection reuse. GDMF has ETag/Last-Modified conditional requests and stale-cache fallback. Firmware downloads validate initial and redirected URLs against an HTTPS Apple CDN policy, then check advertised size/hash when available.

Risks/unknowns: no local-server integration tests; no throughput benchmark; download queue is serial; resume validation is delegated to URLSession and not tested against changed resource validators; diagnostic GET probes may receive full bodies; DNS, IPv6, proxy, packet loss and TLS failure paths have not been benchmarked.

No TLS bypass or global network setting change was found in the reviewed service paths.
