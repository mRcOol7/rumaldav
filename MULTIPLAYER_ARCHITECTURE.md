# Local multiplayer architecture

Phase 7.0 adds offline 1v1 to the existing mode selector. AppController mounts lan_screen.gd beside the solo menus and applies the same safe area. While playing locally the solo controller, bot and solo result writer stay inactive. Both players use the existing touch bindings, runner views, arena, sound settings and ChatGPT v2 animations.

scripts/lan/session.gd owns one manually polled ENetMultiplayerPeer and one discovery socket. Only the host advances MatchController and RoundSimulation at 60 Hz. Its two seat indices stay stable while participants exchange court sides. The guest gets the complementary character. Rules default to three points, seven rounds maximum and 15 active seconds. Hosts can choose one, three or five points, with a round cap of twice the target plus one, and 10, 15, 20 or 30 seconds.

The guest interpolates frames over 50 ms and uses unacknowledged movement for a bounded two-unit visual estimate. Corrections replace display state without affecting gameplay. Reconnect uses an in-memory seat ticket, a new input epoch and a fresh authoritative frame. After 15 seconds without recovery the session ends without awarding a win.

Each completed match writes a separate user://lan_matches/<id>.json file via temporary rename. Scores use host then guest order. Winner -1 means draw. Each device records its own pickups, catches and escapes, opponent, arena, active duration and interruption count. Solo statistics and practice are separate.

Future group play would require a negotiated roster, per-seat input queues and a team-aware simulation and frame format. This version has exactly two gameplay seats.
