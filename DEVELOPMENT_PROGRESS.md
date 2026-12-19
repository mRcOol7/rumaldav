# Development Progress — Rumal Daav

Tracks every ticket from [Rumal_Daav_SDLC_Roadmap.md](Rumal_Daav_SDLC_Roadmap.md).

Legend:
- `[ ]` Pending
- `[~]` In Progress
- `[x]` Completed

## Roadmap Tickets

| Status | Ticket | Description | Evidence / Notes |
|---|---|---|---|
| `[x]` | RD-01 | Define field and rule constants | `scripts/game/core/game_config.gd` — preserves `baseline_v1` alongside configurable `phase2_tuned` preset. |
| `[x]` | RD-02 | Build a two-circle arena | `arena_renderer.gd`, `runner_view.gd`, `rumal_view.gd`, `scenes/main/main.tscn`. Upgraded bandana rumal, grab-range ring, dust puffs, and mobile-game-style HUD. |
| `[x]` | RD-03 | Add possession and pursuit | `round_simulation.gd`, `match_controller.gd`, `bot_fsm.gd`. Smooth accel/decel, fake-grab visual lunge, and all edge cases verified. |
| `[~]` | RD-04 | Validate the prototype (GATE) | **Kept pending human playtesting until user confirms.** 1,200-match automated benchmark completed in [GAMEPLAY_BALANCE_REPORT.md](GAMEPLAY_BALANCE_REPORT.md); `phase2_tuned` yields **45.4% escape / 54.6% tag** (200-match soak). |
| `[x]` | RD-05 | Implement match state and replay tests | `scripts/game/core/replay_log.gd` records per-tick intents, serializes to JSON, and verifies exact winner, reason & tick (`tests/test_runner.gd`). |
| `[~]` | RD-06 | Add multitouch and lifecycle handling | `ThumbJoystick`, glossy blue `GrabButton`, and pause/resume lifecycle implemented. `export_presets.cfg` and [ANDROID_TEST_CHECKLIST.md](ANDROID_TEST_CHECKLIST.md) prepared; physical Android test pending export templates (`1.29 GB`). |
| `[~]` | RD-07 | Add bot decisions | Upgraded `BotFSM` (feints, retreat-bait, stalk-wait, mistake punish, predictive interception, anti-repetition cooldowns). 200-match soak passed. Human feel validation pending. |
| `[ ]` | RD-08 | Build tutorial, results and saves | `SettingsStore` atomic JSON persistence stub and match result overlay exist; Home menu, Tutorial (`F02`), Stats (`F07`), and Settings UI (`F08`) pending. |
| `[~]` | RD-09 | Polish and localise | **ChatGPT sprites & `rumal_art` integrated:** All **6 arenas** (`school` default, `village`, `society`, `beach`, `monsoon`, `stadium`), all **27 AtlasTexture resources** (props/effects/UI icons), and **16 sliced ChatGPT running frames** verified (`37/37` passing). Added **Arena Selection Screen**, **Sprite Preview Scene** (`scenes/debug/sprite_preview.tscn`), and `SPRITE: ChatGPT / Rig` live toggle. Missing poses documented in [CHATGPT_MISSING_ASSETS.md](CHATGPT_MISSING_ASSETS.md). Runtime EN/GU switching, Gujarati font, and audio/haptics pending. |
| `[ ]` | RD-10 | Test, sign and distribute | Release signing keystore, Play Console submission, and full device regression pending. |

## Environment Status (19 Dec 2026)

- **Godot Engine:** `4.8-stable` installed via `winget`.
- **Java:** Eclipse Adoptium JDK 17 (`JAVA_HOME`).
- **Android SDK:** `C:\Users\viral\AppData\Local\Android\Sdk` (`adb`, `sdkmanager`, `platforms\android-37.0`, `build-tools\36.0.0`, `37.0.0`).
- **Android Export Preset:** `export_presets.cfg` created (debug-only, landscape, offline, gitignored).
- **Godot 4.8 Export Templates:** Not yet installed (`1,288.5 MB` download verified reachable on GitHub Releases).
