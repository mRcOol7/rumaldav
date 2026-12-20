# Group Multiplayer User Guide (Phase 7.1)

## How to Play Together (No Internet Needed)
1. Connect all Android phones to the **same Wi-Fi router** or turn on **Mobile Hotspot** on one phone and connect the others.
2. Open **Rumal Daav (રૂમાલ દાવ)** → **Play** → **Local Multiplayer** → **Group (2v2–5v5)**.

## Hosting a Group Room
1. Tap **Create Group Room**.
2. Choose:
   - **Room name** and optional **PIN**.
   - **Team size:** `2v2 (4)`, `3v3 (6, default)`, `4v4 (8)`, or `5v5 (10)`.
   - **Cycles:** `1–4` (default `3`; total regulation rounds = `team_size × cycles`).
   - **Round sec:** `10`, `15` (default), `20`, or `30` seconds.
   - **Arena**, **Auto balance**, **Allow bots**, and **Reactions**.
3. Tap **Create** to open the lobby. Share the **QR code**, **room code**, or **local IP** shown on screen.
4. For odd groups (e.g., 7 humans in `4v4`), tap **Fill Bots** to fill empty seats with labelled CPU bots.
5. Once every slot is filled and ready, tap **Start**.

## Joining a Group Room
1. Tap **Join Group Room**.
2. Select the discovered room from the list, tap **Scan QR** (Android), or enter the **Host IP / room code** (plus PIN if set).
3. In the lobby, tap **Switch Team** to request the other side (if a seat is open) and tap **Ready**.

## During the Match
- The host calls a random jersey number each round (e.g., **NUMBER 3 — Aarav vs Kavya**).
- Only the two called players see the **joystick**, **GRAB**, and **FAKE** controls.
- Waiting players watch live gameplay, see their own number and the upcoming turn, and can tap emoji reaction buttons (`👏 🔥 ⚡ 🎉 💪`) to cheer.
- **Scoring:** Safe escape home = `+1` team point; tag after 0.30s grace = `+1` team point; timeout = `0`.
- All scheduled rounds are played. If tied after regulation, **Sudden Death** runs up to 3 attempts (a draw is declared if all 3 time out).

## Disconnections
- If a **waiting** player disconnects, the current duel continues uninterrupted. If they don't return before their next turn, a bot steps in.
- If an **active** player disconnects, the match pauses for up to **15 seconds** so they can reconnect to the same seat. After 15 seconds (or immediately via the host's **Use Bot** button), a bot substitutes in.
- If the **host** closes the app or disconnects, the session ends safely without recording an invalid win/loss.
