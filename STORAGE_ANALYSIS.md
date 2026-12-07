# Storage analysis

Persistence consists of small atomic JSON files for release cache, GDMF cache, download queue, and device history; firmware payloads are staged to temporary files and then moved/copied into the chosen destination. No database engine or schema migration layer is present.

Hashing and storage scans use chunked reads. Disk write amplification, temporary-file cleanup after process termination, low-disk behavior, and SSD throughput have not been measured. Do not automatically delete user firmware; any future cleanup should be restricted to app-owned abandoned temporary files with validation and clear ownership.
