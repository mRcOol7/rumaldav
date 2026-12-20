# Group Multiplayer Test Report (Phase 7.1)

## Automated Test Suites Executed (Godot 4.8.stable Headless)
| Suite | Script | Result |
|---|---|---|
| Phase 7.2 Assets, Multi-Peer & Reliability | [verify_phase7_2.gd](file:///c:/Projects/rumaldav/tests/verify_phase7_2.gd) | **25 passed, 0 failed** (4, 6, 8, 10 real ENet peers!) |
| Phase 7.1 Group Multiplayer | [verify_group_multiplayer.gd](file:///c:/Projects/rumaldav/tests/verify_group_multiplayer.gd) | **58 passed, 0 failed** |
| Phase 7.0 1v1 LAN (two-process `-- quick`) | [verify_lan.gd](file:///c:/Projects/rumaldav/tests/verify_lan.gd) | **PASS** (Host: `2 results, dropped 12, fake true`; Guest: `2 results, dropped 7, fake true`, `ERROR PATH host`) |
| Core Gameplay & Determinism | [test_runner.gd](file:///c:/Projects/rumaldav/tests/test_runner.gd) | **16 passed, 0 failed** |
| Phase 4 UI & Persistence | [verify_phase4.gd](file:///c:/Projects/rumaldav/tests/verify_phase4.gd) | **7 passed, 0 failed** |
| Phase 5 Audio & Gujarati (8 SFX cues) | [verify_phase5.gd](file:///c:/Projects/rumaldav/tests/verify_phase5.gd) | **9 passed, 0 failed** |
| ChatGPT v2 Animations (96 frames) | [verify_chatgpt_v2.gd](file:///c:/Projects/rumaldav/tests/verify_chatgpt_v2.gd) | **25 passed, 0 failed** |
| Practice Mode & PlaytestStats | [verify_practice.gd](file:///c:/Projects/rumaldav/tests/verify_practice.gd) | **13 passed, 0 failed** |
| Network & Sim Benchmark | [bench_group_network.gd](file:///c:/Projects/rumaldav/tests/bench_group_network.gd) | **Exit 0 (100% score parity)** |

## What `verify_group_multiplayer.gd` Verified
- `2v2` (4 slots), `3v3` (6 slots), `4v4` (8 slots), `5v5` (10 slots) full matches complete all `team_size × cycles` regulation rounds with `>= 3` turns per player.
- Repeated rematches via `return_to_lobby()` → `start()` reset scores cleanly.
- Odd count (7 humans in `4v4`) auto-balances `4/3`, fills exactly `1` bot, and preserves unique `participant_id`s across duplicate player names.
- Team switch validation and ready-status reset on rule changes (`arena`, `seconds`); team switch locked during active play.
- Number queue fairness: every number `1..5` appears once per cycle with zero immediate cross-cycle repeats across 10 shuffles.
- Simultaneous equal-distance grabs yield no carrier and apply retry cooldown to both runners.
- Tied regulation triggers Sudden Death, caps at 3 attempts, and ends in a `0–0` draw if all 3 time out.
- Waiting-player disconnect does **not** pause active duel and logs accurately; active-player disconnect pauses with 15s grace and bot substitution clears pause & records substitution.
- Spectator emoji reactions enforce the `1500 ms` rate limit.
- Awards (`MVP`, `Best Escaper`, `Best Catcher`, `Fastest Escape`, `Longest Streak`) handle ties and exclude bots.
- Atomic `user://group_matches/` persistence creates `.bak` and rejects duplicate match IDs.
- Real ENet loopback (`127.0.0.1:37673`): PIN-protected join, ready/bot fill, synchronized `#number`, `164 B` frame telemetry, host rejects waiting-player `move` packet, guest safely detects host termination.

## Physical Multi-Device Status
- **Not yet executed:** Live 4–10 phone Wi-Fi/hotspot playtest (requires multiple physical Android devices).
- **RD-04 Human Playtest:** Remains **pending** explicit user approval.

## Reproduction
```powershell
& "<Godot_v4.8-stable_win64_console.exe>" --headless --path "c:\Projects\rumaldav" --script "res://tests/verify_group_multiplayer.gd"
& "<Godot_v4.8-stable_win64_console.exe>" --headless --path "c:\Projects\rumaldav" --script "res://tests/bench_group_network.gd"
```
