# Test Cases — Rumal Daav

## Phase 6.1 - 19 December 2026

| Scope | Status | Result |
|---|---|---|
| Headless regression | PASS | test_runner 16, assets 23, ChatGPT v2 25, phase4 7, phase5 9, practice 13, rumal_art 37, pack 14 and mobile 14. Updated the stale run-frame test to call the v2 validator. Expected corrupt JSON fixture logged parse diagnostics and recovered from backup. |
| Replay and simulation | PASS | T09 and RD-05 exact replay, 200 seeded soak matches, balance and strategy benchmarks completed. |
| Rendered desktop | PASS | tests/verify_layout.gd checked seven requested resolutions, six playgrounds, edges, Home and Settings button bounds and overlap, both control layouts. Waits for asynchronous resize before checking actual frame size. |
| Input regression | PASS | tests/verify_mobile.gd verified master and bus mute, simultaneous pointers, quick taps, held approach and countdown lock for both hands. |
| Android | PASS | Injected two pointers on Motorola during Practice 2 with Auto off. Verified movement and pickup completion. See DEVICE_TEST_REPORT.md. |
| Manual acceptance | UNVERIFIED | RD-04 pending explicit human approval. Real call interruption, 16 KB runtime and production delivery remain open. |

Maps to Section 9 of [Rumal_Daav_SDLC_Roadmap.md](Rumal_Daav_SDLC_Roadmap.md).

| ID | Scenario | Verification Status | Method / Notes |
|---|---|---|---|
| RD-02 | Both runners reach grab range at equal ticks from opposite starts | **Verified (Pass)** | `tests/test_runner.gd::_test_equal_distance_center_reach` |
| T01 | Grab exactly 4.0 units away succeeds; 4.01 units fails + cooldown | **Verified (Pass)** | `tests/test_runner.gd::_test_t01_grab_radius_inclusive` |
| T02 | Simultaneous equal-distance grab tie leaves cloth & cools both | **Verified (Pass)** | `tests/test_runner.gd::_test_t02_simultaneous_equal_grab_tie` |
| T03 | Touch carrier 17 ticks after pickup = no tag; 18 ticks = tag | **Verified (Pass)** | `tests/test_runner.gd::_test_t03_pickup_grace_17_vs_18_ticks` |
| T04 | Home crossing & tag on same tick → carrier wins (escape) | **Verified (Pass)** | `tests/test_runner.gd::_test_t04_home_crossing_beats_tag_same_tick` |
| T05 | Valid tag on tick 900 resolves before timeout | **Verified (Pass)** | `tests/test_runner.gd::_test_t05_final_tick_action_beats_timeout` |
| T06 | Seven timeout draws end match 0–0 | **Verified (Pass)** | `tests/test_runner.gd::_test_t06_seven_draws_match_end` |
| T07 | Same participant scores on alternating sides + duplicate guard | **Verified (Pass)** | `tests/test_runner.gd::_test_t07_alternating_sides_stable_participant_score` |
| T08 | Multitouch steer + grab + interrupt/resume without stuck inputs | **Not yet verified** | Implemented in `LocalPlayerInput` / `ThumbJoystick` / `GrabButton`; requires physical Android device test. |
| T09 | Identical recorded inputs yield identical deterministic result | **Verified (Pass)** | `tests/test_runner.gd::_test_t09_deterministic_replay` (fixed-tick core). |
| T10 | Duplicate completion event rejected / persisted once | **Partially verified** | Core round duplicate guard verified; `SettingsStore` disk write test pending outside sandbox. |
| T11 | Upgrade preserves saved stats & Gujarati selection | **Not yet verified** | Pending RD-08 / RD-09. |
| T12 | Offline launch with sound disabled remains understandable | **Not yet verified** | Pending manual device check (game is already offline-only with no audio yet). |
| T13 | Stability over 20+ matches and repeated pauses | **Partially verified** | 100-match headless bot soak passed (`303` escapes, `88` tags, `0` timeouts). Interactive UI soak pending. |
| T14 | Corrupted save / recovery fallback | **Not yet verified** | Atomic write + `.bak` fallback written in `SettingsStore`; fault-injection test pending. |
| Phase 5 | `verify_pack.gd` (14/14 assets, Gujarati glyphs, looping music) + `verify_phase5.gd` (buses, AudioManager, fonts, avatars, 9-patch) | **Verified (Pass)** | `verify_pack.gd` (`14/14`) & `tests/verify_phase5.gd` (`PASSED: 9 \| FAILED: 0`) |
| Phase 4 | Navigation, back stack, profile edit, character/arena/difficulty persistence, stats math, duplicate guard, practice exclusion, `.bak` recovery, EN/GU switch, rematch | **Verified (Pass)** | `tests/verify_phase4.gd` (`PASSED: 7 \| FAILED: 0`) |
| Phase 3.3 | Practice auto-pickup (default OFF), transitions `3s/1.5s/1s`, `PlaytestStats` 13 metrics | **Verified (Pass)** | `tests/verify_practice.gd` (`PASSED: 8 \| FAILED: 0`) |
| Practice | All 5 Practice Mode exercises (`MOVE`, `GRAB`, `RETURN HOME`, `CATCH`, `FAKE GRAB`) complete | **Verified (Pass)** | `tests/verify_practice.gd` |
| Phase 3.2 | 720-match 6-strategy benchmark across Easy/Medium/Hard (fixed passive-wait timeout) | **Verified (Pass)** | `tests/strategy_benchmark.gd` → [STRATEGY_BENCHMARK_REPORT.md](STRATEGY_BENCHMARK_REPORT.md) |
| ChatGPT v2 | All 20 sheets (96 frames), loop rules, `app_icon.png`, `splash_bg.png` load cleanly | **Verified (Pass)** | `tests/verify_chatgpt_v2.gd` (`PASSED: 25 \| FAILED: 0`) |
| `rumal_art` | All 6 arenas, 27 AtlasTextures & 16 sliced ChatGPT running frames load cleanly | **Verified (Pass)** | `tests/verify_rumal_art.gd` (`PASSED: 37 \| FAILED: 0`) |
| Phase 3.1 | 8 unique run phases, opposite arm/leg, L/R/U/D/Diag, speed sync, hand anchor, `+30%` scale, 5 Practice Mode exercises | **Verified (Pass)** | `tests/verify_phase31.gd` (`PASSED: 7 \| FAILED: 0`) |
| Phase 3 | All 5 environment/prop textures & all 16 character animation states load cleanly | **Verified (Pass)** | `tests/verify_assets.gd` (`PASSED: 23 \| FAILED: 0`) |
| RD-05 | Replay JSON round-trip yields identical winner, reason & tick | **Verified (Pass)** | `tests/test_runner.gd::_test_rd05_replay_json_roundtrip` |
| Extra | Smooth accel & clean stop (zero drift on release) | **Verified (Pass)** | `tests/test_runner.gd::_test_smooth_movement_and_clean_stop` |
| Extra | Visual fake grab never picks up or triggers miss cooldown | **Verified (Pass)** | `tests/test_runner.gd::_test_fake_grab_is_visual_only` |
| Extra | Both runners remain physically equal under `phase2_tuned` | **Verified (Pass)** | `tests/test_runner.gd::_test_equal_physics_phase2_tuned` |
| Extra | 200-match `phase2_tuned` bot soak (`374` escapes / `449` tags / `0` timeouts) | **Verified (Pass)** | `tests/test_runner.gd::_test_bot_soak_phase2_tuned_200_matches` |
| Extra | 1,200-match balance comparison across 6 presets | **Verified (Pass)** | `tests/balance_benchmark.gd` → [GAMEPLAY_BALANCE_REPORT.md](GAMEPLAY_BALANCE_REPORT.md) |
| Extra | Diagonal movement normalised to `FREE_SPEED` | **Verified (Pass)** | `tests/test_runner.gd::_test_diagonal_normalisation` |
| Extra | Miss cooldown lasts exactly 21 ticks (0.35 s) | **Verified (Pass)** | `tests/test_runner.gd::_test_miss_cooldown_duration` |
| Extra | Main scene loads cleanly in Godot 4.8 headless (`--quit-after 10`) | **Verified (Pass)** | Zero GDScript/scene errors. |


## Phase 7.0 update

Offline 1v1 is implemented. The desktop delay and loss simulation is separate from device acceptance. RD-04 remains pending human approval. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).

## Phase 7.1 — Offline Group Multiplayer (`tests/verify_group_multiplayer.gd`)
| ID | Case | Result |
|---|---|---|
| GM-01 | `2v2` / `3v3` / `4v4` / `5v5` complete all `team_size × cycles` rounds with equal turns | `[x]` PASS |
| GM-02 | Odd count (7 humans in `4v4`) auto-balances `4/3` & fills 1 bot; duplicate names keep unique `participant_id` | `[x]` PASS |
| GM-03 | Ready reset on rule change & team switch locked during match | `[x]` PASS |
| GM-04 | Number queue uniqueness & no cross-cycle repeat across 10 shuffles | `[x]` PASS |
| GM-05 | Simultaneous grab tie & retry cooldown | `[x]` PASS |
| GM-06 | Tied regulation triggers Sudden Death; 3 timeouts end in `0–0` draw | `[x]` PASS |
| GM-07 | Waiting disconnect does not pause duel; active disconnect pauses 15s & bot substitutes | `[x]` PASS |
| GM-08 | Spectator emoji reactions rate-limited (`1500 ms`) | `[x]` PASS |
| GM-09 | Awards handle ties & exclude bots; atomic `user://group_matches/` rejects duplicates | `[x]` PASS |
| GM-10 | ENet loopback PIN join, synced `#number`, `164 B` frame, inactive input rejection, safe host exit | `[x]` PASS |
| GM-11 | Physical 4–10 phone Wi-Fi/hotspot playtest | `[ ]` Pending real devices |
