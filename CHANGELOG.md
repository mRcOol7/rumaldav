# Changelog

All notable changes to the Rumal Daav project are documented here.

## [0.3.0-phase3-visuals] - 2026-12-19

### Added
- Git checkpoint tagged `phase-2-checkpoint` (`3e6e194`) before starting Phase 3.
- Original modular 2.5D cartoon art assets generated via Nano Banana (`image-generator`) and processed via pure-Godot [tools/process_assets.gd](tools/process_assets.gd):
  - `assets/art/environment/ground_sand.jpg` — sunlit packed sandy court texture (no lines/characters).
  - `assets/art/environment/school_facade.jpg` — traditional Indian school building & veranda backdrop strip.
  - `assets/art/environment/neem_tree.png` — transparent neem tree & red-white stone planter (`492×512`).
  - `assets/art/environment/school_bench.png` — transparent concrete bench with backpacks & water bottles (`512×357`).
  - `assets/art/ui/rumal.png` — transparent scarlet red cotton handkerchief with white paisley border (`256×192`).
  - `assets/art/characters/aarav/*.png` & `assets/art/characters/kavya/*.png` — 9 transparent `256×256` frames each anchored to a common bottom-center ground pivot between the feet (`idle`, `run_1`, `run_2`, `grab`, `fake_grab`, `carry`, `tag`, `victory`, `defeat`).
- `CharacterAnimator` (`scripts/game/render/character_animator.gd`) assembling `SpriteFrames` for all 8 required states (`idle`, `run`, `grab`, `fake_grab`, `carry`, `tag`, `victory`, `defeat`).
- `AnimatedSprite2D` integrated into `RunnerView` (`scenes/match/runner.tscn`) with `flip_h` directional mirroring, subtle run lean/squash/stretch, dynamic `HandAnchor` rumal attachment, Y-sorted `ArenaRoot`, and round/match outcome animation triggers.
- `ASSET_GENERATION_PROMPTS.md` documenting prompts, dimensions, background keys, and future multi-frame expansion targets.
- `tests/verify_assets.gd` verifying **23/23** textures & `SpriteFrames` animations.

### Known Art Gaps (Honest Reporting)
- Due to image-generation quota limit (`HTTP 429 RESOURCE_EXHAUSTED`, resets in ~5h), the secondary `run_2` frame for both Aarav and Kavya currently mirrors a similar stride to `run_1` instead of a full opposite-leg stride. Replacement prompts are documented in `ASSET_GENERATION_PROMPTS.md`.
- Multi-frame authored animation loops (4–8 frames per clip) are documented as future polish; Phase 3 uses crisp key poses enhanced with squash/stretch, lean, and bob.

## [0.2.0-phase2-refinement] - 2026-12-19

### Added
- Configurable `GameConfig.TuningConfig` presets preserving `baseline_v1` alongside `phase2_tuned` (`22.0 / 18.8`, `14`-tick grace, `3.2` tag radius, smooth accel/decel).
- Smooth movement physics (`accel=190`, `decel=260`, `turn_accel=280`, exact zero stop epsilon) kept physically equal for both runners.
- `ReplayLog` (`scripts/game/core/replay_log.gd`) for **RD-05** JSON round-trip replay recording and deterministic verification.
- Reproducible 1,200-match balance benchmark (`tests/balance_benchmark.gd`) and empirical [GAMEPLAY_BALANCE_REPORT.md](GAMEPLAY_BALANCE_REPORT.md).
- Visual-only `fake_grab_pressed` lunge/reach animation (`F` / `Shift` on desktop) that never alters possession or miss cooldown.
- Enhanced reference-inspired UI & visual polish (without final character art):
  - Pill-shaped top scoreboard (`YOU score | 0:15 | score CPU`) and circular `II` pause button.
  - Translucent white `ThumbJoystick` with directional triangles and glossy blue `GRAB` button.
  - Larger scarlet bandana-style `RumalView` with paisley-style border, fold depth, and gold sparkle rays (while keeping physics grab radius strictly `4.0 u`).
  - Running dust puffs, carrier home-direction arrow bob, pickup/tag/escape burst rings, and brief court flashes.
  - Development hints & debug stats hidden during normal play (toggle with **`F3`** or from Pause menu).
- Upgraded `BotFSM` with `RETREAT_BAIT`, `STALK_WAIT`, mistake punishing (on opponent miss cooldown), velocity-lead interception, and anti-repetition cooldowns.
- Android debug export preset (`export_presets.cfg`, gitignored, offline, landscape) and [ANDROID_TEST_CHECKLIST.md](ANDROID_TEST_CHECKLIST.md).
- Expanded headless test suite (`tests/test_runner.gd`): **16 passed, 0 failed**.

## [0.1.0-rd04-prototype] - 2026-12-19

### Added
- Godot 4.8 project configuration (`project.godot`, landscape 1280×720, 60 Hz physics tick, mobile renderer, keyboard input actions).
- Scalable project directory layout separating `app`, `game/core`, `game/input`, `game/bot`, `game/render`, `data`, `localization`, and `tests`.
- `GameConfig` (`scripts/game/core/game_config.gd`) centralising all roadmap Section 4 & 6 constants.
- `MatchTypes` (`scripts/game/core/match_types.gd`) defining `PlayerIntent`, `RoundResult`, `MatchSummary`, `RunnerSnapshot`, `SimulationSnapshot` contracts (multiplayer-ready).
- `RoundSimulation` (`scripts/game/core/round_simulation.gd`) pure deterministic 60 Hz simulation with zero Node dependencies.
- `MatchController` (`scripts/game/core/match_controller.gd`) managing countdowns, alternating starting sides, stable participant scoring, duplicate-result rejection, pause/resume countdown, restart round and rematch.
- `BotFSM` (`scripts/game/bot/bot_fsm.gd`) finite state machine (`IDLE`, `APPROACH`, `FEINT`, `GRAB_ATTEMPT`, `ESCAPE_HOME`, `CHASE_CARRIER`) with delayed observations for Easy / Medium / Hard.
- `LocalPlayerInput`, `ThumbJoystick`, and `GrabButton` supporting simultaneous keyboard (WASD/Arrows + Space/E/Enter) and multitouch mobile controls, with held-grab lock through countdown.
- Grey-box views: `ArenaRenderer` (court, chalk lines, home lines, centre circle, F3 debug overlay), `RunnerView` (Aarav blue/headband, Kavya gold/ponytail, `HandAnchor` Marker2D, home arrow, cooldown arc), `RumalView` (scarlet cloth, border, flutter, grab-radius pulse), and `HudController`.
- `SettingsStore` atomic local JSON persistence stub (`user://settings.json`, `user://progress.json`, backup rotation).
- Starter English & Gujarati strings in `localization/translations.json`.
- Headless test suite (`tests/test_runner.gd`) verifying 12 automated checks including a 100-match bot soak test.

### Fixed
- Renamed custom `VirtualJoystick` class to `ThumbJoystick` after Godot 4.8 reported a conflict with its built-in `VirtualJoystick` class.
