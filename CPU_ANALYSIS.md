# CPU analysis

Source review found hashing and archive inspection on detached utility tasks, serial download execution, and progress updates throttled to 4 Hz. Release sorting/history merging and catalog summaries run through UI-owned state paths and may warrant profiling. The UI also owns periodic refresh loops with cancellation checks.

Release-feed cache reads and writes previously ran synchronously on the main-actor view model. They now use `AsyncAtomicJSONStore`, which performs atomic JSON file operations in utility-priority detached tasks; refresh loads cache before deciding whether network refresh is needed. This removes that known source of main-thread disk blocking, but no CPU improvement is claimed without a Time Profiler trace. Time Profiler could not start because xctrace's cache write was denied. CPU idle/load percentages and hot call trees remain unknown.
