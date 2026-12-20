# Phase 6.1 - Physical Android measurements

19 December 2026 - Motorola One Fusion+, Android 11 API 30, Adreno 618, GLES 3.2, landscape 2340x1080. All measurements below are physical ADB results. Godot desktop layout checks and headless simulations are excluded.

## Rendering and six-arena memory

**WARNING** - The six short practice samples averaged 59.84 presented FPS across 751 intervals. School had one 50.01 ms gap. These captures do not establish sustained 60 FPS.

| Arena | Intervals | Average FPS | Lowest interval equivalent FPS | Worst ms | P95 ms | PSS KiB | RSS KiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| School | 125 | 59.06 | 20.00 | 50.01 | 16.76 | 329569 | 416080 |
| Village | 125 | 60.00 | 59.06 | 16.93 | 16.77 | 331906 | 419556 |
| Society | 126 | 60.00 | 59.28 | 16.87 | 16.77 | 332007 | 419592 |
| Beach | 125 | 60.00 | 59.35 | 16.85 | 16.75 | 332292 | 419888 |
| Stadium | 125 | 60.00 | 57.31 | 17.45 | 16.73 | 332097 | 419696 |
| Monsoon | 125 | 60.00 | 59.51 | 16.80 | 16.75 | 332309 | 419908 |

**PASS** for measurement coverage of all six arenas in the first Phase 6.1 debug build, before the larger controls. Selected each through the UI, started Practice, waited two seconds, captured memory and SurfaceFlinger then took a screenshot. Restored Monsoon. Raw files are in builds/audit/phone and builds/audit/arenas.txt. PSS includes the process and proportional shared memory. These are process snapshots, not isolated texture sizes.

```sh
adb shell dumpsys meminfo com.rumaldav.game
adb shell dumpsys SurfaceFlinger --list
adb shell "dumpsys SurfaceFlinger --latency 'SurfaceView - com.rumaldav.game/com.godot.game.GodotAppLauncher#0'"
adb shell top -b -n 4 -d 1 -p 14289
adb shell dumpsys battery
```

The display period was 16666666 ns. The calculation uses successive valid increasing second-column presentation timestamps, excluding zero and pending sentinel values. Mean FPS equals interval count divided by elapsed presentation time. Lowest interval equivalent is 1000 divided by the worst gap in milliseconds. It is not a one-second rolling minimum. The rolling minimum is **UNVERIFIED**. The six captures each span about two seconds. The 64 additional normal-speed samples across matches, menus and interruptions yielded 8,015 intervals, 59.65 FPS, 20 gaps above 25 ms and a worst gap of 116.73 ms. No attribution to GPU or gameplay alone is possible.

## Device results

| Check | Status | Result |
|---|---|---|
| CPU | PASS | Four top samples in left-handed practice were 55.5%, 51.0%, 55.0%, 56.0%. Mean 54.4% on top's process scale, not whole-device utilization. |
| RAM | PASS | Left-handed practice PSS 333833 KiB, RSS 420296 KiB. See arena table above. |
| GPU | UNVERIFIED | Renderer and frame presentation observed. GPU hardware timing, saturation and counters were not collected. |
| Cold startup | PASS | Final adb shell am start -W -S reported COLD, TotalTime 1262 ms, WaitTime 1268 ms. Earlier samples 1287 and 1402 ms. These are activity launch timings, not time to interactive Home. |
| Hot foreground | PASS | Android reported HOT, 198 and 171 ms after Home. |
| Warm startup | UNVERIFIED | No confirmed WARM sample. Do not relabel hot resume or cold relaunch. |
| Repeated rematches | PASS | An isolated normal-speed test process reached 11 completed matches with intervening returns to menus. A separate accelerated run logged exactly 20 completions using the normal rematch signal. |
| Memory after 20 | PASS | In the accelerated device run the first sample was 327264 KiB PSS during startup, 351508 after match 1, and 353214 KiB PSS / 441580 KiB RSS after match 20. Net +1706 KiB PSS from match 1. Peak sampled PSS 353524 KiB. |
| Sustained 20-match session at normal speed | UNVERIFIED | The normal run was interrupted. The accelerated result cannot establish long-term thermal stability or exclude leaks. |
| Battery and temperature | WARNING | USB powered throughout. Arena run 90% to 91%, battery 32.0 to 32.3 degrees C. Normal-speed run 94% to 97%, sampled up to 34.6 degrees C. Accelerated run 97%, 34.5 to 34.4 degrees C. Temperature is the battery sensor. Unplugged drain and CPU/GPU temperature UNVERIFIED. |

The test-only package com.rumaldav.phase61test used its own data. Its accelerated driver advanced 30 ordinary fixed simulation ticks per rendered frame, synchronized views each tick, waited 0.2 seconds at each result and emitted the existing rematch signal. It logged match 20 at 26553 ms. Frame rates from that run are excluded. No acceleration or harness is part of the player's APK. Local evidence includes builds/audit/stress2.txt, stress-log2.txt, monitor2.txt, monitor3.txt and lifecycle.txt.


## Phase 7.0 update

Offline 1v1 is implemented. Version 1.1.0 (2) uses Gradle, target/compile 36, min 24, ARM64, INTERNET and optional camera hardware. Prior device and alignment findings cover their original builds only. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
