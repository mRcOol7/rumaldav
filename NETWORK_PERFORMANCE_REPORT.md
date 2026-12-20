# Network Performance Report (Phase 7.1)

Measured using [bench_group_network.gd](file:///c:/Projects/rumaldav/tests/bench_group_network.gd) in **Godot 4.8.stable headless** on Windows.
*(No values are estimated or invented. Physical multi-phone Wi-Fi/hotspot measurements remain pending until tested on 4–10 real Android devices.)*

## 1. Host Simulation & Bandwidth Scaling (Real Measured)
| Mode | Ticks Simulated | Host Sim CPU (µs/tick) | Frame Size (B) | Frame Rate (Hz) | Client Downlink (kbps) | Host Uplink (kbps) | Final Scores |
|---|---:|---:|---:|---:|---:|---:|---|
| 2v2 (4 slots) | 3,117 | 20.06 µs | 164 B | 20.2 Hz | 26.54 kbps | 79.63 kbps | `[2, 4]` |
| 3v3 (6 slots) | 4,639 | 21.21 µs | 164 B | 20.3 Hz | 26.57 kbps | 132.87 kbps | `[3, 6]` |
| 4v4 (8 slots) | 6,443 | 22.12 µs | 164 B | 20.2 Hz | 26.50 kbps | 185.50 kbps | `[3, 9]` |
| 5v5 (10 slots) | 7,827 | 21.68 µs | 164 B | 20.3 Hz | 26.64 kbps | 239.78 kbps | `[5, 10]` |

**Key findings:**
- Snapshot payload stays **constant at 164 bytes** regardless of room size because only the active pair is simulated each turn.
- Host simulation CPU is **~21 µs/tick** (~0.13% of a 16.67 ms 60 Hz frame budget).
- Even a full **5v5 (10-device)** room requires only **~240 kbps** total host uplink — well within typical 2.4 GHz Wi-Fi or phone hotspot capacity.

## 2. Simulated Latency & Packet Loss Matrix (Deterministic Queue)
| Latency | Unreliable Loss | Frames Sent | Dropped | Delivered | Host Final | Guest Final | Score Parity |
|---:|---:|---:|---:|---:|---|---|---|
| 20 ms | 1% | 509 | 1 | 508 | `[2, 1]` | `[2, 1]` | `true` |
| 50 ms | 1% | 528 | 5 | 523 | `[0, 3]` | `[0, 3]` | `true` |
| 100 ms | 5% | 524 | 20 | 504 | `[1, 2]` | `[1, 2]` | `true` |
| 200 ms | 10% | 537 | 49 | 488 | `[1, 2]` | `[1, 2]` | `true` |

Reliable round-result frames guarantee **100% authoritative score parity** even at 200 ms latency and 10% packet loss.

## 3. Memory Footprint (Headless)
- **Benchmark run (no warmup, 8 matches):** `47,535,357 B` → `48,543,869 B` (`+1,008,512 B` / ~0.96 MB).
- **Post-warmup cycle test (2 warmup + 10 lobby/match/leave cycles, [verify_phase7_2.gd](file:///c:/Projects/rumaldav/tests/verify_phase7_2.gd)):** `47,661,857 B` → `47,767,909 B` (**`+106,052 B` / ~0.10 MB**) — no meaningful memory leak.
- **Note on simulated delay:** `bench_group_network.gd` delays **host→guest snapshot frames** one-way through a deterministic FIFO queue; `verify_lan.gd` (`-- host` / `-- guest`) applies symmetric delay + unreliable loss in **both directions** over live ENet sockets.

## 4. Not Yet Measured
- Real Android device count for group LAN testing is currently **1 authorized device (`ZF62273TCG`)**; multi-phone router Wi-Fi and hotspot jitter/CPU/battery tests require 4–10 physical Android phones.
