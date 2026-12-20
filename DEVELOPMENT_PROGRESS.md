# Development Progress — Rumal Daav

## Phase 7.2 — Multiplayer Reliability, UI Polish & APK Investigation (`[x]` Headless & Single-Device Verified; Multi-Phone Pending)
- Integrated all 4 supplied assets from `references/phase7_1_assets/`: `assets/ui/team_badge_blue.png`, `assets/ui/team_badge_gold.png` (dynamic white-on-blue / navy-on-gold live `Label` jersey numbers bound to `participant_id`), `assets/ui/award_trophy_mvp.png` (MVP row, handles ties & empty human scorer), and `assets/audio/sfx_number_call.ogg` (registered as `"number_call"` on `SFX` bus, deduplicated by `match_id|phase|round_id`).
- Hardened `GroupSession._substitute_bot()` to expire old reconnect tickets and clear queued/stale peer inputs immediately on seat reassignment.
- **Pending `verify_lan.gd` resolved:** Ran two independent Windows Godot processes (`-- host quick` / `-- guest quick`) → **PASS** (`2 results`, dropped `12`/`7`, host termination verified).
- **New test suite `tests/verify_phase7_2.gd`:** **25/25 passed** (includes **4, 6, 8, and 10 real ENet loopback peers**, expired tickets, bot-disabled lobby, stale action rejection, empty MVP award, and post-warmup memory `+106,052 B` over 10 cycles).
- **APK Size Investigation:** `v1.0.0` (`56.17 MB`) → `v1.1.0`/`v1.2.0`/`v1.2.1` (`~100.6 MB`) explained by **+44.06 MB** uncompressed 16 KB-aligned `lib/arm64-v8a/libgodot_android.so` under `gradle_build/use_gradle_build=true` (`targetSdk=36`) plus `+0.63 MB` ZXing in `classes.dex`. Game assets remain `~28.6 MB`.
- **Android Build:** `builds/android/RumalDaav-v1.2.1-debug.apk` (`105,489,398 B`, `versionCode=4`, `versionName="1.2.1"`, 16 KB `zipalign` **Verification successful**) installed via `adb install -r` on `ZF62273TCG`.
- **RD-04** remains `[ ]` Pending explicit human approval.

## Phase 7.1 — Offline Group Multiplayer (`[~]` Implemented & Headless-Verified; Physical Multi-Device Pending)
- Expanded `scripts/lan/group_session.gd` (`class_name GroupSession`) and `scripts/lan/group_screen.gd` for traditional **2v2, 3v3 (default), 4v4, and 5v5** local Wi-Fi/hotspot play (`PORT = 37673`, `DISCOVERY = 37674`, `VERSION = "RD7G/1.0/1"`).
- Features: configurable round duration (10/15/20/30s), auto-balance, allow bots, spectator reactions, unique `participant_id`, manual team switch, ready reset on rule change, team lock at start, QR display + Android `RoomScanner` (`RD7G:`), shuffled no-repeat cycle queue, upcoming turn display, ping indicator, strict host-side rejection of waiting-player inputs, non-interrupting waiting disconnects, 15s active-player disconnect grace + bot substitution, sudden death (max 3 attempts), rate-limited emoji cheers (`1500 ms`), full individual stats, tied-aware human-only awards (`MVP`, `Best Escaper`, `Best Catcher`, `Fastest Escape`, `Longest Streak`), and atomic `user://group_matches/` persistence with `.bak` backup & duplicate rejection.
- **Verification:** `tests/verify_group_multiplayer.gd` **58/58 passed**; `tests/bench_group_network.gd` **164 B frame, ~20.3 Hz, ~21 µs/tick, 100% score parity at 20–200 ms / 1–10% loss**; regressions (`test_runner.gd` 16/16, `verify_phase4.gd` 7/7, `verify_phase5.gd` 9/9, `verify_chatgpt_v2.gd` 25/25, `verify_practice.gd` 13/13) all pass.
- **Android Build:** `builds/android/RumalDaav-v1.2.0-debug.apk` (`100.52 MB`, `versionCode=3`, `versionName="1.2.0"`) installed via `adb install -r` on `ZF62273TCG` (Motorola One Fusion+).
- **Docs added:** `GROUP_MULTIPLAYER_ARCHITECTURE.md`, `GROUP_MULTIPLAYER_PROTOCOL.md`, `GROUP_MULTIPLAYER_TEST_REPORT.md`, `GROUP_MULTIPLAYER_USER_GUIDE.md`, `NETWORK_PERFORMANCE_REPORT.md`, `PHASE7_1_MISSING_ASSETS.md`.
- **Remaining:** Physical 4–10 phone Wi-Fi/hotspot playtest and **RD-04** human gameplay validation (still `[ ]` Pending user approval).

## Phase 6.1 - 19 December 2026

**PASS** for the local Android debug build, in-place Motorola install, APK and bundle alignment checks, unsigned bundle validation and mobile regression suite. **WARNING** for release readiness. RD-04 remains pending explicit human approval. No new services or multiplayer work.

See [Play compliance](GOOGLE_PLAY_COMPLIANCE_REPORT.md), [16 KB](ANDROID_16KB_COMPATIBILITY_REPORT.md), [device measurements](DEVICE_PERFORMANCE_REPORT.md), [AAB](AAB_READINESS_REPORT.md) and [privacy](PRIVACY_AND_DATA_SAFETY_REPORT.md).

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
| `[~]` | RD-06 | Add multitouch and lifecycle handling | **Phase 6 APK built & running on `motorola one fusion+` (`ZF62273TCG`, Android 11):** Installed `builds/android/RumalDaav-v1.0.0-debug.apk` (`60.22 MB`, `arm64-v8a`, `gl_compatibility`, `VIBRATE` only, 0 `godot:E` startup errors). Fixed Android `.pck` thumbnail loading bug. Manual multitouch/audio/cutout playtest awaiting user confirmation in [DEVICE_TEST_REPORT.md](DEVICE_TEST_REPORT.md). |
| `[~]` | RD-07 | Add bot decisions | **Phase 3.2 adaptive `BotFSM`:** Added varied openings (`APPROACH`, `DEFENSIVE_WAIT`, `CIRCLE_RUMAL`, `RETREAT_BAIT`, `FEINT`), cross-round observable adaptation, passive-wait caps, and delayed-opponent-only fairness. 720-match strategy benchmark in [STRATEGY_BENCHMARK_REPORT.md](STRATEGY_BENCHMARK_REPORT.md); 200-match bot soak is **48.6% escape / 51.4% tag (0 timeouts)**. |
| `[x]` | RD-08 | Build tutorial, results and saves | **Phase 4 complete:** Full navigation shell (`MenuShell`), Splash → Home → Mode → Character (`aarav`/`kavya` with CPU swap) → Arena (6 cached thumbnails) → Difficulty → Profile → Stats (last 50 matches) → Settings (EN/GU, SFX, Music, Vibration, Reduced Motion, Left-Handed Controls, Joystick Sensitivity, Reset w/ confirm, About, How to Play) → Result (confetti & outcome anim). Versioned atomic JSON persistence (`profile.json`, `settings.json`, `statistics.json`, `match_history.json`) with `.bak` recovery & practice exclusion. |
| `[x]` | RD-09 | Polish and localise | **Phase 5 complete:** Integrated all 14 `phase4_assets` (`rumal_daav_logo.png`, `avatar_aarav.png`, `avatar_kavya.png`, `btn_frame_gold.png` `NinePatchRect`, `NotoSansGujarati-Bold/Regular.ttf`, 7 SFX `.ogg`, looping `playground_bgm.ogg`), **Master / Music / SFX** buses, persistent `AudioManager` with fade ducking & duplicate suppression, and haptic feedback. Verified via `verify_pack.gd` (`14/14`) & `verify_phase5.gd`. |
| `[ ]` | RD-10 | Test, sign and distribute | Release signing keystore, Play Console submission, and full device regression pending. |

## Environment Status (19 Dec 2026)

- **Godot Engine:** `4.8-stable` installed via `winget`.
- **Java:** Eclipse Adoptium JDK 17 (`JAVA_HOME`).
- **Android SDK:** `C:\Users\viral\AppData\Local\Android\Sdk` (`adb`, `sdkmanager`, `platforms\android-37.0`, `build-tools\36.0.0`, `37.0.0`).
- **Android Export Preset:** `export_presets.cfg` created (debug-only, landscape, offline, gitignored).
- **Godot 4.8 Export Templates:** Not yet installed (`1,288.5 MB` download verified reachable on GitHub Releases).


## Phase 7.0 update

Offline 1v1 is implemented. Local Multiplayer now opens Wi-Fi and hotspot rooms with optional PIN, QR, ready lobby, host scoring, reconnection and separate match records. Group and online play remain out of scope. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
