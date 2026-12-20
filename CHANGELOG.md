# Changelog

## [1.2.1-phase7.2-reliability-polish] - 2026-12-20

### Added & Changed
- Installed supplied Phase 7.1 assets (`assets/ui/team_badge_blue.png`, `assets/ui/team_badge_gold.png`, `assets/ui/award_trophy_mvp.png`, `assets/audio/sfx_number_call.ogg`).
- Integrated dynamic Blue/Gold jersey badges (white-on-blue, dark-navy-on-gold, bound to `participant_id`) into lobby roster, announcement banner, and spectator strip; added MVP trophy (handles ties & zero eligible human scorers); registered `"number_call"` SFX deduplicated per `match_id|phase|round_id`.
- Hardened `GroupSession._substitute_bot()` to expire old reconnect tickets and erase queued peer inputs on seat reassignment.
- Resolved `verify_lan.gd` via two-process execution (`-- host quick` / `-- guest quick` → **PASS**); added [verify_phase7_2.gd](tests/verify_phase7_2.gd) (**25/25 passed**, real 4/6/8/10 ENet loopback peers, post-warmup memory `+106,052 B`); updated `verify_phase5.gd` to expect 8 SFX cues (**9/9 passed**).
- Documented exact APK size attribution (`56.17 MB` → `100.60 MB`: `+44.06 MB` uncompressed 16 KB-aligned `libgodot_android.so` via Gradle build for ZXing + SDK 36) in [ANDROID_BUILD_REPORT.md](ANDROID_BUILD_REPORT.md).
- Built, 16 KB-verified, and installed **`builds/android/RumalDaav-v1.2.1-debug.apk`** (`105,489,398 B`, `versionCode=4`, `versionName="1.2.1"`) in-place on `ZF62273TCG`.

## [1.2.0-phase7.1-group-multiplayer] - 2026-12-20

### Added
- Full offline **Group Multiplayer (2v2, 3v3 default, 4v4, 5v5)** over local Wi-Fi/hotspot (`scripts/lan/group_session.gd`, `scripts/lan/group_screen.gd`, ports `37673`/`37674`, protocol `RD7G/1.0/1`).
- Configurable round duration (`10/15/20/30 s`), auto-balancing, bot filling/clearing, spectator emoji reactions (`1500 ms` rate limit), unique `participant_id`, manual team switching, ready reset on rule change, team lock at start, QR display & Android `RoomScanner` (`RD7G:`), shuffled no-repeat number calling, upcoming turn & ping HUD, active-vs-waiting disconnect handling (15s active grace + bot substitution), sudden death (max 3 attempts), full individual stats, tied-aware human-only awards, and atomic `user://group_matches/` JSON persistence with `.bak` backup & duplicate prevention.
- Automated verification suite [verify_group_multiplayer.gd](tests/verify_group_multiplayer.gd) (**58 passed, 0 failed**) and real network/simulation benchmark [bench_group_network.gd](tests/bench_group_network.gd) (**164 B frame, ~20.3 Hz, ~21 µs/tick, 100% score parity under 20–200 ms / 1–10% loss**).
- Built and installed **`builds/android/RumalDaav-v1.2.0-debug.apk`** (`100.52 MB`, `versionCode=3`, `versionName="1.2.0"`) in-place on `motorola one fusion+` (`ZF62273TCG`).
- Added `GROUP_MULTIPLAYER_ARCHITECTURE.md`, `GROUP_MULTIPLAYER_PROTOCOL.md`, `GROUP_MULTIPLAYER_TEST_REPORT.md`, `GROUP_MULTIPLAYER_USER_GUIDE.md`, `NETWORK_PERFORMANCE_REPORT.md`, and `PHASE7_1_MISSING_ASSETS.md`.

## Phase 6.1 - 19 December 2026

- Replaced the blank blue startup field with the game logo on gold. Kept the full-width illustrated splash.
- Enlarged profile, navigation, settings, modal dialogs, joystick, Grab and Fake. Added visible switch states, independent audio channels and master mute. Settings now reflect saved values. Back closes dialogs and exits practice.
- A held touch requests one Grab at pickup range. Quick taps and countdown locking remain supported. Added practice feedback without changing physics, bot or animation assets.
- Excluded build captures, debug previews and unused environment sources from Android exports. Restricted debug controls and playtest logging to debug builds. Added unsigned bundle preset and verification reports.
- **PASS** for local tests. **WARNING** for release readiness. RD-04 pending human approval.

All notable changes to the Rumal Daav project are documented here.

## [1.0.0-phase6-android-debug] - 2026-12-19

### Added
- Git checkpoint tagged `phase-6-start-checkpoint` (`4d4c62f`).
- Installed official **Godot `4.8.stable` Android export templates**, **`build-tools;36.1.0`**, and **`platforms;android-36`**.
- Built, aligned, signed, and verified **`builds/android/RumalDaav-v1.0.0-debug.apk`** (`60.22 MB`, `com.rumaldav.game`, Min SDK `24`, Target SDK `36`, `arm64-v8a`, `android.permission.VIBRATE` only, zero Internet permission).
- Installed and launched cleanly on physical **`motorola one fusion+`** (`ZF62273TCG`, Android 11, `1080×2340`) with **0 `godot:E` errors**.
- Added [ANDROID_BUILD_REPORT.md](ANDROID_BUILD_REPORT.md), [DEVICE_TEST_REPORT.md](DEVICE_TEST_REPORT.md), and [PERFORMANCE_REPORT.md](PERFORMANCE_REPORT.md).

### Fixed
- Resolved duplicate `playground_bgm.ogg` UID warning by adding `references/.gdignore` (also excluded `20.10 MB` of reference files from APK).
- Fixed real-device Android `.pck` bug in `MenuShell._get_cached_thumb()` (switched from `Image.load_from_file()` to `load(path)`).
- Switched renderer to `gl_compatibility` with `import_etc2_astc=true` for broad Android GPU support.

## [0.6.0-phase5-audio-fonts-ui-art] - 2026-12-19

### Added
- Git checkpoint tagged `phase-5-start-checkpoint` (`248e4b6`).
- Merged all **14 Phase 4/5 assets** from `references/phase4_assets/` (preserving `playground_bgm.ogg.import` loop sidecar and `NOTO_LICENSE.txt`).
- **Audio buses** (`default_bus_layout.tres`): `Master` (`0 dB`), `Music` (`-16 dB`), `SFX` (`-7 dB`).
- **Reusable `AudioManager`** (`scripts/app/audio_manager.gd`):
  - Single persistent `Music` player for seamless `playground_bgm.ogg` looping (never restarts across menu navigation).
  - Smooth fade ducking (`-9 dB`) when paused.
  - Pooled `SFX` players for all 7 cues (`ui_click`, `whistle_go`, `rumal_grab`, `grab_miss`, `tag_pop`, `escape_cheer`, `match_win` once per player win) with duplicate suppression.
  - Haptic feedback (`Input.vibrate_handheld`) on grab (`35 ms`), tag (`55 ms`), escape (`55 ms`), and match win (`120 ms`), respecting `vibrationEnabled`.
  - Persists `masterMuted`, `musicVolumeDb`, and `sfxVolumeDb` in `GameDataStore`.
- **Graphics & Gujarati Fonts:**
  - `rumal_daav_logo.png` integrated on **Splash** and **Home**.
  - `avatar_aarav.png` & `avatar_kavya.png` integrated on **Home** & **Profile**.
  - `btn_frame_gold.png` rendered via **`NinePatchRect`** (`48 / 44` margins) with dark navy localized `PLAY` caption.
  - `NotoSansGujarati-Bold.ttf` (headings/buttons) and `NotoSansGujarati-Regular.ttf` (descriptions) wired in `UIThemeHelper`, displaying native **રૂમાલ દાવ** in Gujarati mode.
- Copied and ran supplied `verify_pack.gd` (`14/14 loaded`) + added `tests/verify_phase5.gd`.

## [0.5.0-phase4-ui-and-persistence] - 2026-12-19

### Added
- Git checkpoint tagged `phase-4-start-checkpoint` (`2a1fa2f`).
- **Complete Phase 4 Navigation & UI Shell** (`scripts/ui/menu_shell.gd`, `scripts/ui/ui_theme_helper.gd`):
  - **Splash** (`splash_bg.png` + `app_icon.png`, smooth fade to Home).
  - **Home** (player avatar/name/profile, Settings/Sound/EN-GU, animated Aarav & Kavya, golden `PLAY`, `Practice`, `Characters`, `Arenas`, `Stats`).
  - **Mode Select** (`VS Computer`, `Practice`, `Local Multiplayer` Coming Soon, `Online Multiplayer` Coming Soon, `Quick Play`).
  - **Character Select** (`Aarav` / `Kavya` animated previews; selecting Kavya assigns Aarav to CPU and swaps home-line colours cleanly with identical physics).
  - **Arena Select** (responsive 3×2 grid with cached downscaled thumbnails for all 6 arenas).
  - **Difficulty Select** (`Easy`, `Medium`, `Hard` with concise behaviour descriptions).
  - **Profile** (editable local name, avatar, win %, current & best streak).
  - **Statistics & History** (lifetime counters, fastest escape, total playtime, scrollable last 50 matches).
  - **Settings** (EN/GU, SFX, Music, Vibration, Reduced Motion, **Left-Handed Controls**, **Joystick Sensitivity**, Reset Stats with confirmation, How to Play, About).
  - **Match Result Screen** (victory/defeat/draw, outcome animation, confetti particles, grabs/escapes/catches/duration, `Rematch`, `Arena`, `Home`).
- **Versioned local JSON persistence** (`scripts/data/game_data_store.gd`): `profile.json`, `settings.json`, `statistics.json`, `match_history.json` with atomic temp writes, `.bak` backup recovery, migration hooks, duplicate match prevention, and Practice exclusion.
- Offline **English / Gujarati** helper (`scripts/app/loc.gd`) + expanded `localization/translations.json`.
- Android back-button handling (`NOTIFICATION_WM_GO_BACK_REQUEST`) and smooth fade transition input-locking.
- `tests/verify_phase4.gd` verifying all Phase 4 persistence, navigation, localization, and recovery flows.
- [PHASE4_MISSING_ASSETS.md](PHASE4_MISSING_ASSETS.md) documenting Gujarati font & future audio/UI assets.

## [0.4.3-phase3.3-human-playtest-polish] - 2026-12-19

### Added
- Git checkpoint tagged `phase-3.3-start-checkpoint` (`e492317`).
- Local development-only **`PlaytestStats`** recorder (`scripts/data/playtest_stats.gd`) saving all 13 metrics to `user://playtest_report.json` at match end (no internet or external APIs).
- Optional **Practice-only `AUTO: OFF/ON` pickup toggle** on the Practice Mode bar (default **OFF**; manual grabbing remains default everywhere).
- Instant **`"NICE GRAB! RUN HOME!"`** and **`"MISS!"`** feedback toasts.

### Changed
- **Snappy configurable round transitions** (`game_config.gd`, `match_controller.gd`): Round 1 countdown **`3.0 s`**, subsequent rounds **`1.5 s`**, round result freeze **`1.0 s`**, resume countdown **`1.5 s`**. Final match result remains until player clicks `REMATCH`.
- **Bright green pickup eligibility outline** (`COLOR_GRAB_READY = Color(0.18, 0.96, 0.42, 0.95)`) matching the exact `4.0 u` physics grab radius.
- **Bot fairness (`bot_fsm.gd`):** Higher defensive-wait / circle / bait opening mix, realistic grab-range reaction hesitation (`Easy: 10t`, `Medium: 5t`, `Hard: 2t`), and observable fake-grab flinch/retreat reactions.
- **Premium royal-purple `FAKE` button** (`fake_button.gd`) for crisp contrast against golden/sand arenas.

## [0.4.2-unified-chatgpt-v2] - 2026-12-19

### Changed
- Created recovery Git checkpoint `pre-unified-chatgpt-v2-checkpoint` (`9c1c0cb`).
- **Single unified character animation system:** Removed the `SPRITE: ChatGPT / Rig / Hybrid` toggle and all user-facing animation selectors from Pause menu, `HudController`, `AppController`, and `RunnerView`.
- Removed unused `CharacterRig2D` script (`scripts/game/render/character_rig_2d.gd`) and node from `scenes/match/runner.tscn`.
- Streamlined `CharacterAnimator` to load the **ChatGPT v2 10-clip / 96-frame pack** directly across every action.
- Added smooth **directional hysteresis** in `RunnerView` (`enter_vert = 1.55x`, `stay_vert = 1.20x`) so diagonal running never flickers between `run` and `run_up`/`run_down`.
- Replaced rig unit test with [tests/verify_practice.gd](tests/verify_practice.gd) verifying all 5 Practice Mode exercises.

## [0.4.1-phase3.2-interaction-and-bot] - 2026-12-19

### Added
- Git checkpoint tagged `phase-3.2-start-checkpoint`.
- Dedicated multitouch mobile **`FAKE`** button (`scripts/game/input/fake_button.gd`) placed above-left of `GRAB` in `scenes/match/touch_controls.tscn` with `0.50 s` anti-spam cooldown (visual-only, simultaneous with joystick, never grants possession).
- Optional **`Hybrid`** visual mode (`SPRITE: ChatGPT` → `SPRITE: Rig` → `SPRITE: Hybrid` in Pause menu) keeping both existing modes untouched.
- Character interaction polish (`runner_view.gd`, `app_controller.gd`):
  - Dynamic ground contact shadow scaled & faded on airborne flight frames (`frame == 3` or `7`).
  - Subtle team-coloured overlap base rings so crossing runners stay clearly readable without physical blocking.
  - Radiating starburst **tag impact** effect paired with `tag` reach animation override.
- Adaptive `BotFSM` (`scripts/game/bot/bot_fsm.gd`): added `CIRCLE_RUMAL`, `DEFENSIVE_WAIT`, varied openings, cross-round observable adaptation (`notify_round_outcome`), passive-wait caps (`0.0%` timeouts vs `Always chase`), and crisp self-distance grab handling while keeping opponent observations strictly delayed.
- 720-match scripted strategy benchmark (`tests/strategy_benchmark.gd`) and [STRATEGY_BENCHMARK_REPORT.md](STRATEGY_BENCHMARK_REPORT.md).

## [0.4.0-chatgpt-v2-pack] - 2026-12-19

### Added
- Git checkpoint tagged `pre-chatgpt-v2-checkpoint` before integrating `references/chatgpt_v2/`.
- Sliced all **20 ChatGPT v2 sprite sheets (96 total frames)** on the exact `444 × 444` grid via [tools/slice_chatgpt_v2.gd](tools/slice_chatgpt_v2.gd) into `assets/art/characters/{aarav,kavya}/chatgpt_v2/<clip>/frame_<i>.png` (without overwriting v1 sprites or `CharacterRig2D`).
- Upgraded `CharacterAnimator` to load all **10 multi-frame clips per character** (`idle`, `run`, `run_up`, `run_down`, `grab`, `fake_grab`, `carry`, `tag`, `victory`, `defeat`) with proper loop rules (hold final pose on `defeat`, play once on `grab`/`fake_grab`/`tag`).
- Upgraded `RunnerView` with **directional running clips** (`run_up`, `run_down` without horizontal mirroring, `run` with `flip_h`) and **per-frame `CARRY_HAND_OFFSETS`** for exact rumal attachment.
- Integrated `assets/art/ui/app_icon.png` and `assets/art/ui/splash_bg.png` into `project.godot`.
- Added `tests/verify_chatgpt_v2.gd` verifying all 96 frames, loop flags, icon, and splash background.

## [0.3.2-rumal-art-and-chatgpt-sprites] - 2026-12-19

### Added
- Sliced & baseline-aligned ChatGPT running sprite sheets (`references/sprites/aarav_run.png`, `kavya_run.png`) via [tools/slice_chatgpt_sprites.gd](tools/slice_chatgpt_sprites.gd) using exact `ANTIGRAVITY.md` grid boundaries (`x=[0,444,887,1331,1774], y=[0,444,887]`), producing 16 crisp `320×320` transparent frames in `assets/art/characters/{aarav,kavya}/chatgpt_run/`.
- Standalone animation preview scene (`scenes/debug/sprite_preview.tscn` + `scripts/debug/sprite_preview.gd`) supporting `11 fps` and `0.25×` slow-motion (`Space`) + horizontal flip (`F`) over a shared ground baseline.
- Integrated full **`rumal_art/`** library (no Gemini API calls):
  - **6 Arenas** loaded one at a time (`school` default, `village`, `society`, `beach`, `monsoon`, `stadium`) with dynamic live `GameConfig` chalk/home markings and atmospheric effects (drifting `leaf.tres`, monsoon rain streaks, stadium glow).
  - **Arena Selection Screen** inside Pause menu (`SELECT ARENA`).
  - **AtlasTexture props** placed strictly along the perimeter (`bench`, `bag_blue`, `bag_purple`, `bottle`, `bell`, `flowers`, `shrub`).
  - **AtlasTexture handkerchiefs** shown strictly one at a time (`rumal_ground.tres`, `rumal_held.tres`, `rumal_wave.tres`) + `sparkle.tres`.
  - **Arena-aware VFX** (`dust.tres` on dry ground, `splash.tres` on `monsoon` wet ground).
  - **UI icons** from `res://rumal_art/ui/*.tres` on Pause menu buttons.
- Live `SPRITE: ChatGPT` ↔ `SPRITE: Rig` toggle in Pause menu preserving `CharacterRig2D`.
- `tests/verify_rumal_art.gd` verifying **37/37** textures, AtlasTextures, and sliced ChatGPT frames.
- [CHATGPT_MISSING_ASSETS.md](CHATGPT_MISSING_ASSETS.md) documenting repeated-stride fixes, Kavya wristband note, and remaining character sheets.

## [0.3.1-phase3.1-animation] - 2026-12-19

### Added
- Git checkpoint tagged `phase-3-checkpoint` (`05bbc12`) before Phase 3.1 changes.
- `CharacterRig2D` (`scripts/game/render/character_rig_2d.gd`) — articulated hierarchical 2D bone rig for **Aarav** & **Kavya** replacing the sliding 2-frame sprites:
  - True 8-phase running cycle with zero duplicate consecutive poses.
  - Opposite arm & leg coordination with bent knees/elbows and zero horizontal stretching.
  - Speed-synced stride phase and instant clean transition to `idle` when stationary.
  - Directional poses for Left, Right, Up (`back`), Down (`front`), and Diagonal movement.
  - `+30%` visual scale (`RIG_SCALE = 1.30`) with physics/collisions completely unchanged.
  - Exact per-frame `HandAnchor` exported directly from the animated front-hand bone (mirrored cleanly, clear of torso).
- 5-exercise **Practice Mode** (`scripts/game/core/practice_controller.gd`): `MOVE`, `GRAB`, `RETURN HOME`, `CATCH`, `FAKE GRAB` with instant `RETRY (R)`, `NEXT`, and `EXIT`. Accessible from Pause menu (`PRACTICE MODE`).
- Playground visual refinements (`arena_renderer.gd`): taller visible school facade, gentle breeze-swaying neem tree & dappled leaf shadows, sunlit court gradient, double-stroke textured chalk lines, grounded bench/bag shadows, and lowered `ArenaRoot` (`y=146`) to keep larger characters clear of the scoreboard.
- `tests/verify_phase31.gd` verifying **7/7** rig, directional pose, scale, and Practice Mode checks.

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


## Phase 7.0 update

Offline 1v1 is implemented. Local Multiplayer now opens Wi-Fi and hotspot rooms with optional PIN, QR, ready lobby, host scoring, reconnection and separate match records. Group and online play remain out of scope. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
