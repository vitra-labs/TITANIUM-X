# Performance

Current practices include URLSession download delegate progress, sequential downloads, chunked hashing, detached utility work for large-file analysis, and capped device history. No Instruments baseline or memory/CPU benchmark has been recorded.

Next measurements: startup and idle memory on an 8 GB Apple Silicon Mac; hashing a multi-gigabyte file; IPSW manifest inspection; repeated USB scans; active download UI update rate. Use Instruments/xctrace before claiming an optimization.
