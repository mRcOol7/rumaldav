# Group Multiplayer Architecture (Phase 7.1)

## Overview
Phase 7.1 adds offline local-network **Group Multiplayer (2v2, 3v3, 4v4, 5v5; 4–10 player slots, default 3v3)** to **Rumal Daav (રૂમાલ દાવ)** without internet, cloud backends, or external servers.

## Key Modules
- [group_session.gd](file:///c:/Projects/rumaldav/scripts/lan/group_session.gd) (`class_name GroupSession`): Host-authoritative ENet session (`PORT = 37673`, `DISCOVERY = 37674`, `VERSION = "RD7G/1.0/1"`). Completely independent of the solo VS Computer loop and the Phase 7.0 1v1 LAN controller (`scripts/lan/session.gd`).
- [group_screen.gd](file:///c:/Projects/rumaldav/scripts/lan/group_screen.gd): Full EN/GU UI layer (`layer = 46`) handling Home, Create Room, Join Room (discovery, manual IP/code, Android QR scan), Waiting Lobby (QR display, Team Blue/Gold columns, team switching, ready, bot fill/clear), Live Play HUD (team scoreboard, active pair, next turn, ping, animated `#number` announcement, waiting spectator badges behind home lines, rate-limited emoji cheers), and Team Match Results (awards, stats table, Return to Lobby / Leave / Home).
- Reuses existing core modules without modifying tuned physics: `RoundSimulation`, `GameConfig.make_phase2_tuned()`, `BotFSM`, `ArenaRenderer`, `UIThemeHelper`, `AudioManager`, and `RoomQR` (`scripts/lan/room_qr.gd`).

## Authority & Scalability Model
- **Host-authoritative simulation:** Only the host executes `RoundSimulation` at a fixed 60 Hz tick rate.
- **Constant active pair:** Regardless of team size (`2v2` through `5v5`, extensible to `10v10`), only **two** runners are simulated per round. All other participants receive live snapshots and spectator reactions, keeping frame size constant at **164 bytes**.
- **Strict inactive-input rejection:** The host checks `sender_slot == active_slot_blue or sender_slot == active_slot_gold` before accepting `move` or `act` packets.
- **Traditional number calling:** Shuffled per-cycle queue guarantees every player receives equal regulation turns with no immediate cross-cycle repeat.
- **Disconnect handling:** Waiting-player disconnects log silently without pausing the active duel and substitute a bot if absent at turn start. Active-player disconnects pause the duel for a 15-second reconnect grace using session-bound random tickets (not player names). Host disconnects safely terminate guest sessions without bogus win/loss records.

## Persistence
Group match records are stored separately from solo and 1v1 stats under `user://group_matches/<match_id>.json` using atomic temp-file writes, a rolling `latest_match.bak` backup, and duplicate match ID rejection.
