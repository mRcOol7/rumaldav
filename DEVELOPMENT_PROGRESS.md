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
| `[~]` | RD-04 | Validate the prototype (GATE) | **Kept pending human playtesting until user confirms.** Phase 3.3 human playtest refinement added: green pickup eligibility outline, `"NICE GRAB!"` / `"MISS!"` feedback, snappy round transitions (`3.0 s` / `1.5 s` / `1.0 s`), royal-purple `FAKE` button, fair bot grab hesitation & fake-grab reactions, optional Practice-only auto-pickup (`default OFF`), and local-only `PlaytestStats` (`user://playtest_report.json`). |
| `[x]` | RD-05 | Implement match state and replay tests | `scripts/game/core/replay_log.gd` records per-tick intents, serializes to JSON, and verifies exact winner, reason & tick (`tests/test_runner.gd`). |
| `[~]` | RD-06 | Add multitouch and lifecycle handling | `ThumbJoystick`, glossy blue `GrabButton`, and pause/resume lifecycle implemented. `export_presets.cfg` and [ANDROID_TEST_CHECKLIST.md](ANDROID_TEST_CHECKLIST.md) prepared; physical Android test pending export templates (`1.29 GB`). |
| `[~]` | RD-07 | Add bot decisions | **Phase 3.2 adaptive `BotFSM`:** Added varied openings (`APPROACH`, `DEFENSIVE_WAIT`, `CIRCLE_RUMAL`, `RETREAT_BAIT`, `FEINT`), cross-round observable adaptation, passive-wait caps, and delayed-opponent-only fairness. 720-match strategy benchmark in [STRATEGY_BENCHMARK_REPORT.md](STRATEGY_BENCHMARK_REPORT.md); 200-match bot soak is **48.6% escape / 51.4% tag (0 timeouts)**. |
| `[x]` | RD-08 | Build tutorial, results and saves | **Phase 4 complete:** Full navigation shell (`MenuShell`), Splash → Home → Mode → Character (`aarav`/`kavya` with CPU swap) → Arena (6 cached thumbnails) → Difficulty → Profile → Stats (last 50 matches) → Settings (EN/GU, SFX, Music, Vibration, Reduced Motion, Left-Handed Controls, Joystick Sensitivity, Reset w/ confirm, About, How to Play) → Result (confetti & outcome anim). Versioned atomic JSON persistence (`profile.json`, `settings.json`, `statistics.json`, `match_history.json`) with `.bak` recovery & practice exclusion. |
| `[~]` | RD-09 | Polish and localise | **Unified ChatGPT v2 animation system:** Removed `SPRITE` toggle, hybrid mode, and unused `CharacterRig2D` (preserved in Git tag `pre-unified-chatgpt-v2-checkpoint`). Single permanent ChatGPT v2 `AnimatedSprite2D` style across all 10 clips (96 frames), smooth directional hysteresis, dynamic airborne shadow sync, per-frame carry hand anchors, overlap rings, tag starburst, mobile `FAKE` button, 6 arenas, `app_icon.png`, and `splash_bg.png`. Runtime EN/GU switching, Gujarati font, and audio/haptics pending. |
| `[ ]` | RD-10 | Test, sign and distribute | Release signing keystore, Play Console submission, and full device regression pending. |

## Environment Status (19 Dec 2026)

- **Godot Engine:** `4.8-stable` installed via `winget`.
- **Java:** Eclipse Adoptium JDK 17 (`JAVA_HOME`).
- **Android SDK:** `C:\Users\viral\AppData\Local\Android\Sdk` (`adb`, `sdkmanager`, `platforms\android-37.0`, `build-tools\36.0.0`, `37.0.0`).
- **Android Export Preset:** `export_presets.cfg` created (debug-only, landscape, offline, gitignored).
- **Godot 4.8 Export Templates:** Not yet installed (`1,288.5 MB` download verified reachable on GitHub Releases).
