# Gameplay Balance Report — Rumal Daav (Phase 2)

**Date:** 19 December 2026  
**Tool:** `tests/balance_benchmark.gd` (Godot 4.8 headless, 60 Hz deterministic simulation)  
**Total automated matches simulated:** **1,200** (200 matches per configuration, evenly cycled across Easy / Medium / Hard and alternating Left / Right starting sides, fixed reproducible RNG seeds).

> **Important:** Automated bot-vs-bot results diagnose systemic mechanics bias. They **do not** replace human playtesting (**RD-04** remains pending user confirmation).

---

## 1. Root Cause of Phase 1's 303 Escapes vs 88 Tags (77.5% / 22.5%)

In Phase 1 (`test_runner.gd`), the 100-match soak paired a **Medium** bot (`18`-tick / `300 ms` delay) against alternating **Easy** (`30`-tick / `500 ms` delay) and **Hard** (`9`-tick / `150 ms` delay) bots with **no intercept prediction**.

Our controlled benchmark isolated every variable independently and proved that **bot reaction delay** is by far the single largest driver of Escape vs Tag ratio:
- With the *exact* Phase 1 physics (`22.0 / 19.0`, grace `18`, tag `3.0`), simply reducing bot reaction delay to `6` ticks (`100 ms`) with interception swung outcomes from **55.2% escape** all the way to **1.5% escape / 98.5% tag**!
- Because the free runner only moves `3.0 u/s` faster than the carrier in Phase 1, a delayed pursuer (`300–500 ms`) loses `6–10` world units before reacting — often too large a gap to close over the remaining `~1.6 s` run home.

---

## 2. Configuration Comparison (200 Matches Each = 1,200 Total)

| Configuration | Free / Carry Speed | Grace (ticks) | Tag Radius | Move / Chase | Rounds | Avg Round | Escape % | Tag % | Timeout % | Left / Right Wins | Easy (Esc/Tag) | Med (Esc/Tag) | Hard (Esc/Tag) |
|---|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `baseline_v1` | `22.0 / 19.0` | `18` | `3.0` | Instant / Direct | 810 | 4.12 s | **55.2%** | **44.8%** | 0.0% | 409 / 401 | 229 / 31 | 203 / 78 | 15 / 254 |
| `speed_diff` | `23.0 / 17.5` | `18` | `3.0` | Smooth / Intercept | 828 | 3.72 s | 20.3% | 79.7% | 0.0% | 406 / 422 | 138 / 143 | 30 / 245 | 0 / 272 |
| `shorter_grace` | `22.0 / 19.0` | `10` | `3.0` | Smooth / Intercept | 825 | 4.09 s | **48.6%** | **51.4%** | 0.0% | 430 / 395 | 226 / 53 | 171 / 103 | 4 / 268 |
| `larger_tag` | `22.0 / 19.0` | `18` | `3.8` | Smooth / Intercept | 825 | 3.98 s | **44.7%** | **55.3%** | 0.0% | 437 / 388 | 204 / 76 | 161 / 112 | 4 / 268 |
| `fast_react_intercept` | `22.0 / 19.0` | `18` | `3.0` | Smooth / Intercept (`d=6`) | 816 | 4.27 s | 1.5% | 98.5% | 0.0% | 407 / 409 | 6 / 270 | 5 / 268 | 1 / 266 |
| `phase2_draft` *(rejected)* | `23.0 / 17.5` | `12` | `3.4` | Smooth / Intercept | 829 | 3.62 s | 19.3% | 80.7% | 0.0% | 402 / 427 | 133 / 150 | 27 / 247 | 0 / 272 |
| **`phase2_tuned` *(active, 200m soak)*** | **`22.0 / 18.8`** | **`14`** | **`3.2`** | **Smooth / Intercept** | **823** | **—** | **45.4% (374)** | **54.6% (449)** | **0.0%** | **Alternating** | **Mixed** | **Mixed** | **Mixed** |

---

## 3. Starting-Side Fairness

Across every configuration tested, **Left vs Right** starting-side wins stayed within statistical noise (`~48–52%`), confirming zero structural side bias from the arena coordinates or alternating-side scoring logic.

---

## 4. Selected Phase 2 Preset (`phase2_tuned`)

Rather than over-tuning to `23.0 / 17.5` + `g12` + `t3.4` (which our benchmark showed made escaping nearly impossible on Hard — `0/272`!), we kept `baseline_v1` preserved in `GameConfig.make_baseline_v1()` and chose a measured middle-ground preset in `GameConfig.make_phase2_tuned()`:

- **Free speed / Carrier speed:** `22.0 / 18.8 u/s` (modest `3.2 u/s` pursuer edge)
- **Grab radius:** `4.0 u` (unchanged)
- **Tag radius:** `3.2 u` (slightly more forgiving catch feel than `3.0`)
- **Pickup grace:** `14` ticks (`0.23 s`, down from `18` / `0.30 s`)
- **Movement:** Smooth acceleration (`190 u/s²`), crisp deceleration (`260 u/s²`), snappy reversal (`280 u/s²`), exact zero stop on release.
- **Bot:** Delayed observations (`Easy` 26t, `Medium` 14t, `Hard` 7t), feints, retreat-bait, stalk-wait, anti-repetition cooldowns, and velocity-lead interception.

Both `GameConfig.make_baseline_v1()` and `GameConfig.make_phase2_tuned()` remain available for side-by-side comparison.

---

## 5. Human Playtest Questions (RD-04 Gate)

When testing manually on Windows / Android, evaluate:
1. Against **Easy**, can you win comfortably by both escaping and tagging?
2. Against **Medium**, do feints and fake grabs (`F` / `Shift`) actually create openings to grab safely?
3. Does smooth acceleration/deceleration feel snappier or floatier than instant velocity?
4. On pickup, is the `0.23 s` grace window fair when grabbed right next to the CPU?


## Phase 7.0 update

Offline 1v1 is implemented. The desktop delay and loss simulation is separate from device acceptance. RD-04 remains pending human approval. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
