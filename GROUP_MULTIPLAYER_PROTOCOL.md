# Group Multiplayer Protocol (Phase 7.1)

## Transport
- **Game transport:** ENet via `ENetMultiplayerPeer` on UDP port `37673` (max 10 peers; isolated from 1v1 LAN port `37671`).
- **LAN discovery:** `PacketPeerUDP` broadcast on port `37674` (isolated from 1v1 discovery port `37672`).
- **Protocol version:** `RD7G/1.0/1`
- **QR payload:** `RD7G:<local_ipv4>:<6_char_room_code>`
- **Address filter:** Local IPv4 only (`10.x`, `127.x`, `192.168.x`, `172.16-31.x`, `169.254.x`).

## Discovery Messages (UDP 37674)
- **Probe (client → broadcast):** `[VERSION, nonce_int]`
- **Reply (host → client):** `[VERSION, nonce_int, code, title, arena, team_size, filled_count, is_playing, is_locked]`

## Reliable Control Messages (ENet)
- **Client → Host:**
  - `["hello", VERSION, expected_code, nickname, pin, reconnect_ticket]`
  - `["ready", bool]`
  - `["switch_team"]`
  - `["to_lobby"]`
  - `["act", epoch, round_number, seq, button_mask]` (`bit 0 = grab`, `bit 1 = fake_grab`)
- **Host → Client:**
  - `["welcome", VERSION, config_dict, public_slots_array, assigned_slot_idx, secret_ticket]`
  - `["error", reason]` (`"version"`, `"pin"`, `"full"`)
  - `["lobby", public_slots_array, state, grace_deadline_ms, disconnected_slot]`
  - `["begin", match_id, epoch, config_dict, public_slots_array]`
  - `["end", match_id, team_scores, public_slots_array, sudden_death, duration_sec, regulation_scores]`

## Unreliable / High-Frequency Messages (ENet)
- **Move (client → host):** `["move", epoch, round_number, seq, Vector2]` (validated finite & unit-length; rejected if stale or from inactive slot).
- **Reaction (client ↔ host):** `["react", emoji_idx]` (client → host) / `["react", slot_idx, emoji_idx]` (host → all); rate-limited at `1500 ms` per participant.
- **Heartbeat:** `["ping", msec]` / `["pong", msec]` every `1000 ms`.
- **Snapshot Frame (host → all):** `["frame", PackedInt32Array(33)]` (164 bytes serialized; sent at ~20 Hz or reliably on phase transitions).

### Frame `PackedInt32Array` Layout (33 × int32)
| Index | Field |
|---|---|
| `0..5` | `epoch`, `serial`, `round_number`, `cycle_number`, `phase`, `countdown_ticks` |
| `6..10` | `sim_tick`, `carrier_side`, `pickup_tick`, `score_blue`, `score_gold` |
| `11..15` | `active_number`, `active_slot_blue`, `active_slot_gold`, `round_winner_team`, `round_reason` |
| `16..20` | `sudden_death (0/1)`, `sudden_death_attempt`, `next_number`, `cycle_id`, `round_id` |
| `21..26` | Blue runner: `pos.x*100`, `pos.y*100`, `vel.x*100`, `vel.y*100`, `miss_cd`, `fake_ticks` |
| `27..32` | Gold runner: `pos.x*100`, `pos.y*100`, `vel.x*100`, `vel.y*100`, `miss_cd`, `fake_ticks` |
