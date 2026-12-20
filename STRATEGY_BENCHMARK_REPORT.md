# Strategy Benchmark Report — Phase 3.2 Bot Refinement

**Date:** 19 December 2026  
**Tool:** `tests/strategy_benchmark.gd` (`6 strategies × 3 difficulties × 40 matches = 720 reproducible matches`)  
**Physics:** Unchanged `phase2_tuned` (`22.0 / 18.8`, `14`-tick grace, `3.2` tag radius, smooth accel/decel).

---

## 1. Before-and-After Improvement Summary

**Issue caught in Run 1:**
- `Easy` bot stalled too passively (`54.1%` timeouts vs `Always chase`, `34.4%` timeouts vs `Stand still`).
- `BotFSM` checked its **delayed** self-position when deciding to tap Grab, causing it to hesitate `~267 ms` right on top of the cloth.

**Fix applied in `scripts/game/bot/bot_fsm.gd`:**
- Kept **opponent** observations strictly delayed (no hidden input reading!), while letting the bot know its own live distance to the cloth.
- Tightened passive-wait caps (`140 / 180 / 210` ticks) so matches stay brisk across all difficulties.

| Metric | Before Fix (Run 1) | After Fix (Run 2) |
|---|---:|---:|
| `Easy` vs `Always chase` timeouts | **54.1%** (`AvgPick: 6.92 s`) | **0.0%** (`AvgPick: 2.42 s`) |
| `Easy` vs `Stand completely still` timeouts | **34.4%** (`AvgPick: 6.91 s`) | **0.8%** (`AvgPick: 2.29 s`) |
| `200`-match Bot-vs-Bot soak (`test_runner.gd`) | `374` esc / `449` tag (`45.4% / 54.6%`) | **`399` esc / `422` tag (`48.6% / 51.4%`, `0` TO)** |

---

## 2. Full After-Fix Results (720 Matches)

| Strategy | Diff | Human Win % | CPU Win % | Draw % | 1st Pick H/C | Avg Pickup | Escapes | Tags | Timeout % |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Always wait | Easy | 0.0% | 100.0% | 0.0% | 0.0% / 100.0% | 2.33 s | 120 | 0 | 0.0% |
| Always wait | Medium | 0.0% | 100.0% | 0.0% | 0.0% / 100.0% | 2.33 s | 120 | 0 | 0.0% |
| Always wait | Hard | 0.0% | 100.0% | 0.0% | 0.0% / 100.0% | 2.22 s | 120 | 0 | 0.0% |
| Always grab immediately | Easy | 97.5% | 2.5% | 0.0% | 96.0% / 4.0% | 1.72 s | 113 | 38 | 0.0% |
| Always grab immediately | Medium | 100.0% | 0.0% | 0.0% | 98.5% / 1.5% | 1.72 s | 118 | 19 | 0.0% |
| Always grab immediately | Hard | 100.0% | 0.0% | 0.0% | 98.4% / 1.6% | 1.72 s | 118 | 6 | 0.0% |
| Always chase | Easy | 100.0% | 0.0% | 0.0% | 0.0% / 100.0% | 2.42 s | 7 | 120 | 0.0% |
| Always chase | Medium | 100.0% | 0.0% | 0.0% | 0.0% / 100.0% | 2.51 s | 8 | 120 | 0.0% |
| Always chase | Hard | 100.0% | 0.0% | 0.0% | 0.0% / 100.0% | 2.49 s | 0 | 120 | 0.0% |
| Frequently fake grab | Easy | 100.0% | 0.0% | 0.0% | 26.6% / 73.4% | 2.29 s | 18 | 121 | 0.0% |
| Frequently fake grab | Medium | 97.5% | 2.5% | 0.0% | 24.6% / 75.4% | 2.41 s | 11 | 131 | 0.0% |
| Frequently fake grab | Hard | 100.0% | 0.0% | 0.0% | 14.6% / 85.4% | 2.39 s | 9 | 121 | 0.0% |
| Approach and retreat | Easy | 0.0% | 100.0% | 0.0% | 0.0% / 100.0% | 2.25 s | 120 | 0 | 0.0% |
| Approach and retreat | Medium | 0.0% | 100.0% | 0.0% | 0.0% / 100.0% | 2.33 s | 120 | 0 | 0.0% |
| Approach and retreat | Hard | 0.0% | 100.0% | 0.0% | 0.0% / 100.0% | 2.27 s | 120 | 0 | 0.0% |
| Stand completely still | Easy | 0.0% | 100.0% | 0.0% | 0.0% / 100.0% | 2.29 s | 120 | 0 | 0.8% |
| Stand completely still | Medium | 0.0% | 100.0% | 0.0% | 0.0% / 100.0% | 2.32 s | 120 | 0 | 0.0% |
| Stand completely still | Hard | 0.0% | 100.0% | 0.0% | 0.0% / 100.0% | 2.34 s | 120 | 0 | 0.0% |

---

## 3. Honest Observations for Human Playtesting (RD-04)

- Scripted `Always grab immediately` and `Always chase` have **0 ms human reaction latency** in the benchmark, so they easily punish varied opening pauses or immediate pickups.
- Against a real human (with natural ~200–350 ms reaction delay), the varied openings (`AGGRESSIVE`, `DEFENSIVE_WAIT`, `CIRCLE_RUMAL`, `RETREAT_BAIT`, `FEINT`) prevent the CPU from snatching the cloth robotically every single round.
- **Physics kept unchanged** (`phase2_tuned`), as bot-vs-bot balance is now **`48.6% escape / 51.4% tag`** with `0` timeouts.


## Phase 7.0 update

Offline 1v1 is implemented. The desktop delay and loss simulation is separate from device acceptance. RD-04 remains pending human approval. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
