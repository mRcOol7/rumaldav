class_name GroupSession
extends Node

## Phase 7.1 Offline Group Multiplayer (2v2 - 5v5, 4-10 slots, default 3v3).
## Host-authoritative ENet session independent of the solo & 1v1 LAN controllers.
## Reuses RoundSimulation, GameConfig, BotFSM and LAN discovery patterns.
## Architecture supports expanding team_size up to 10 (10v10) in a future release.

signal changed
signal event(kind: String, info: Dictionary)
signal failed(reason: String)

const VERSION := "RD7G/1.0/1"
const PORT := 37673
const DISCOVERY := 37674
const GRACE_MS := 15000
const COUNTDOWN_TICKS := 180   # 3.0s number announcement & countdown
const FREEZE_TICKS := 90       # 1.5s result banner between turns
const MAX_SUDDEN_DEATH := 3
const REACTION_COOLDOWN_MS := 1500
const REACTION_EMOJIS := ["👏", "🔥", "⚡", "🎉", "💪"]
const SUPPORTED_TEAM_SIZES := [2, 3, 4, 5]
const SUPPORTED_DURATIONS := [10, 15, 20, 30]

const Phase = MatchTypes.MatchPhase
enum State { OFF, SEARCH, CONNECTING, LOBBY, PLAY, RESULT }

var state := State.OFF
var host := false
var peer: ENetMultiplayerPeer
var udp: PacketPeerUDP

var config := {}
var slots: Array[Dictionary] = []
var guests := {}                   # ENet peer_id -> expiry msec awaiting hello
var rooms := {}
var address := ""
var nickname := ""
var latency := -1
var deadline := 0                  # Reconnect grace deadline (msec) for active player only
var disconnected_slot := -1

var team_scores := [0, 0]          # [Blue, Gold] total (regulation + sudden death)
var regulation_scores := [0, 0]    # [Blue, Gold] regulation only
var round_number := 0
var cycle_number := 1
var cycle_id := 0
var round_id := 0
var regulation_rounds := 9
var sudden_death := false
var sudden_death_attempt := 0
var active_number := 0
var next_number := 0
var active_slot_blue := -1
var active_slot_gold := -1
var match_id := ""
var match_started_msec := 0
var match_duration_sec := 0.0
var phase := Phase.READY
var countdown_ticks := 0
var freeze_ticks := 0
var round_winner_team := -1
var round_winner_slot := -1
var round_reason := -1

var disconnect_events: Array[Dictionary] = []
var bot_substitutions: Array[Dictionary] = []

# Real runtime network telemetry (used by benchmarks & HUD)
var bytes_sent := 0
var bytes_recv := 0
var packets_sent := 0
var packets_recv := 0
var last_frame_bytes := 0

var sim: RoundSimulation = RoundSimulation.new(GameConfig.make_phase2_tuned())
var _bot_blue: BotFSM = BotFSM.new(MatchTypes.BotDifficulty.MEDIUM)
var _bot_gold: BotFSM = BotFSM.new(MatchTypes.BotDifficulty.MEDIUM)
var _queue: Array[int] = []
var _last_called := -1
var _recorded_keys := {}
var _saved_id := ""
var _prev_miss_cd := [0, 0]
var _prev_fake_ticks := [0, 0]
var _reaction_last_ms := {}        # slot_idx -> msec
var _local_reaction_ms := -REACTION_COOLDOWN_MS
var round_max_ticks := 900

var _pin := ""
var _ticket := ""
var _expected := ""
var _my_slot := 0
var _next_poll := 0
var _connect_until := 0
var _last_seen := {}               # peer_id -> msec
var _ping_at := 0
var _epoch := 0
var _serial := 0
var _received := -1
var _sent := 0
var _peer_inputs := {}             # peer_id -> {dir: Vector2, btns: int, ack: int, act_seq: int, tick: int}
var _last_dir := Vector2.ZERO
var _from := [Vector2.ZERO, Vector2.ZERO]
var _blend := 1.0
var _nonce := 0
var _rng := RandomNumberGenerator.new()

const STATS_DIR := "user://group_matches"

static func local_ip(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.contains(":"):
		return false
	var parts := ip.split(".")
	if parts.size() != 4:
		return false
	var a := int(parts[0])
	var b := int(parts[1])
	return a == 10 or a == 127 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) or (a == 169 and b == 254)

static func addresses() -> Array[String]:
	var out: Array[String] = []
	for ip in IP.get_local_addresses():
		if local_ip(ip) and not ip.begins_with("127."):
			out.append(ip)
	return out

static func token(size: int) -> String:
	return Crypto.new().generate_random_bytes(size).hex_encode()

static func clean(value: String) -> String:
	return value.strip_edges().replace("\n", " ").replace("\r", " ").replace("\t", " ").left(16)

func _ready() -> void:
	_rng.randomize()

func _exit_tree() -> void:
	close()

func reset_telemetry() -> void:
	bytes_sent = 0
	bytes_recv = 0
	packets_sent = 0
	packets_recv = 0
	last_frame_bytes = 0

func close() -> void:
	if peer:
		peer.close()
	if udp:
		udp.close()
	peer = null
	udp = null
	state = State.OFF
	deadline = 0
	disconnected_slot = -1
	latency = -1
	_ticket = ""
	_pin = ""
	_expected = ""
	_my_slot = 0
	guests.clear()
	rooms.clear()
	config.clear()
	slots.clear()
	disconnect_events.clear()
	bot_substitutions.clear()
	_peer_inputs.clear()
	_last_seen.clear()
	_reaction_last_ms.clear()
	_queue.clear()
	_recorded_keys.clear()
	_reset_input_state()

func _fail(reason: String) -> void:
	close()
	failed.emit(reason)

func my_slot() -> int:
	return _my_slot

func my_number() -> int:
	if _my_slot >= 0 and _my_slot < slots.size():
		return int(slots[_my_slot]["number"])
	return 0

func is_active_player() -> bool:
	return state == State.PLAY and deadline == 0 and (_my_slot == active_slot_blue or _my_slot == active_slot_gold) and phase in [Phase.CONTEST, Phase.CARRY]

func my_side() -> int:
	if _my_slot == active_slot_blue:
		return MatchTypes.Side.LEFT
	if _my_slot == active_slot_gold:
		return MatchTypes.Side.RIGHT
	return MatchTypes.Side.NONE

func _zero_slot_stats(s: Dictionary) -> void:
	s["rounds_played"] = 0
	s["turns"] = 0
	s["grabs"] = 0
	s["escapes"] = 0
	s["catches"] = 0
	s["missed_grabs"] = 0
	s["fake_grabs"] = 0
	s["wins"] = 0
	s["losses"] = 0
	s["draws"] = 0
	s["points_contributed"] = 0
	s["fastest_escape_sec"] = -1.0
	s["current_streak"] = 0
	s["best_streak"] = 0
	s["sd_turns"] = 0
	s["sd_escapes"] = 0
	s["sd_catches"] = 0

func _init_slots(team_size: int) -> void:
	slots.clear()
	var idx := 0
	for team in range(2):
		for num in range(1, team_size + 1):
			var d := {
				"slot": idx,
				"participant_id": "",
				"team": team,
				"number": num,
				"name": "",
				"avatar": "aarav" if team == 0 else "kavya",
				"peer_id": -2,   # -2=empty, -1=bot, 0=host, >0=guest
				"is_bot": false,
				"ready": false,
				"connected": false,
				"ticket": "",
			}
			_zero_slot_stats(d)
			slots.append(d)
			idx += 1

func _apply_round_duration(seconds: int) -> void:
	round_max_ticks = maxi(1, seconds) * GameConfig.TICKS_PER_SECOND
	sim = RoundSimulation.new(GameConfig.make_phase2_tuned())

func create(player: String, title: String, arena: String, team_size: int, cycles: int, pin: String, options := {}) -> void:
	close()
	host = true
	var round_sec := int(options.get("seconds", 15))
	if arena not in ArenaRenderer.ARENA_IDS or team_size not in SUPPORTED_TEAM_SIZES or cycles not in [1, 2, 3, 4] or round_sec not in SUPPORTED_DURATIONS:
		_fail("rules")
		return
	_pin = pin
	config = {
		"code": token(3).to_upper(),
		"title": clean(title),
		"arena": arena,
		"team_size": team_size,
		"cycles": cycles,
		"seconds": round_sec,
		"auto_balance": bool(options.get("auto_balance", true)),
		"allow_bots": bool(options.get("allow_bots", true)),
		"allow_reactions": bool(options.get("allow_reactions", true)),
	}
	_apply_round_duration(round_sec)
	_init_slots(team_size)
	_my_slot = 0
	slots[0]["participant_id"] = "p_" + token(6)
	slots[0]["name"] = clean(player) if not clean(player).is_empty() else "Host"
	slots[0]["peer_id"] = 0
	slots[0]["connected"] = true
	slots[0]["ready"] = true

	peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 10) != OK:
		_fail("network")
		return
	peer.peer_connected.connect(_on_peer_connected)
	peer.peer_disconnected.connect(_on_peer_disconnected)

	udp = PacketPeerUDP.new()
	if udp.bind(DISCOVERY, "*") != OK:
		udp = null

	state = State.LOBBY
	changed.emit()

func update_lobby_config(patch: Dictionary) -> void:
	if not host or state != State.LOBBY:
		return
	var reset_ready := false
	if patch.has("arena") and str(patch["arena"]) in ArenaRenderer.ARENA_IDS and config["arena"] != patch["arena"]:
		config["arena"] = str(patch["arena"])
		reset_ready = true
	if patch.has("cycles") and int(patch["cycles"]) in [1, 2, 3, 4] and int(config["cycles"]) != int(patch["cycles"]):
		config["cycles"] = int(patch["cycles"])
		reset_ready = true
	if patch.has("seconds") and int(patch["seconds"]) in SUPPORTED_DURATIONS and int(config["seconds"]) != int(patch["seconds"]):
		config["seconds"] = int(patch["seconds"])
		_apply_round_duration(int(config["seconds"]))
		reset_ready = true
	if patch.has("auto_balance"):
		config["auto_balance"] = bool(patch["auto_balance"])
	if patch.has("allow_bots"):
		config["allow_bots"] = bool(patch["allow_bots"])
	if patch.has("allow_reactions"):
		config["allow_reactions"] = bool(patch["allow_reactions"])
	if reset_ready:
		for s in slots:
			if int(s["peer_id"]) > 0:
				s["ready"] = false
	_broadcast_lobby()

func search() -> void:
	close()
	host = false
	state = State.SEARCH
	udp = PacketPeerUDP.new()
	if udp.bind(0, "*") != OK:
		udp = null
		return
	udp.set_broadcast_enabled(true)
	refresh()

func refresh() -> void:
	_next_poll = Time.get_ticks_msec() + 1800
	if not udp or state != State.SEARCH:
		return
	_nonce = Time.get_ticks_msec()
	for ip in ["255.255.255.255", "127.0.0.1"]:
		udp.set_dest_address(ip, DISCOVERY)
		udp.put_packet(var_to_bytes([VERSION, _nonce]))

func filled_count() -> int:
	var n := 0
	for s in slots:
		if int(s["peer_id"]) != -2:
			n += 1
	return n

func _discovery(now: int) -> void:
	if not udp:
		return
	if not host and now >= _next_poll:
		refresh()
		for k in rooms.keys():
			if now - int(rooms[k]["seen"]) > 5400:
				rooms.erase(k)
	for i in range(mini(udp.get_available_packet_count(), 24)):
		var raw := udp.get_packet()
		var ip := udp.get_packet_ip()
		if raw.size() > 512 or not local_ip(ip):
			continue
		var a = bytes_to_var(raw)
		if not a is Array or a.size() < 2 or a[0] != VERSION or not a[1] is int:
			continue
		if host and a.size() == 2:
			udp.set_dest_address(ip, udp.get_packet_port())
			udp.put_packet(var_to_bytes([VERSION, a[1], config.code, config.title, config.arena,
				config.team_size, filled_count(), state != State.LOBBY, not _pin.is_empty()]))
		elif state == State.SEARCH and a.size() == 9 and a[1] == _nonce and a[2] is String and a[2].length() == 6:
			if rooms.size() >= 32 and not rooms.has(a[2]):
				continue
			rooms[a[2]] = {
				"name": clean(str(a[3])),
				"arena": str(a[4]),
				"team_size": int(a[5]),
				"count": int(a[6]),
				"playing": bool(a[7]),
				"locked": bool(a[8]),
				"ip": ip,
				"ms": now - _nonce,
				"seen": now,
			}

func join(ip: String, player: String, pin: String, code := "") -> void:
	close()
	host = false
	if not local_ip(ip):
		_fail("address")
		return
	address = ip
	nickname = clean(player) if not clean(player).is_empty() else "Player"
	_pin = pin
	_expected = code.to_upper()
	state = State.CONNECTING
	_dial()
	changed.emit()

func _dial() -> void:
	peer = ENetMultiplayerPeer.new()
	_connect_until = Time.get_ticks_msec() + (2500 if deadline else 7000)
	if peer.create_client(address, PORT) != OK:
		_on_connection_lost(1)
		return
	peer.peer_connected.connect(_on_peer_connected)
	peer.peer_disconnected.connect(_on_peer_disconnected)

func _on_peer_connected(id: int) -> void:
	if host:
		var socket := peer.get_peer(id)
		if not socket or not local_ip(socket.get_remote_address()):
			peer.disconnect_peer(id, true)
			return
		guests[id] = Time.get_ticks_msec() + 5000
	elif id == 1:
		_send(["hello", VERSION, _expected, nickname, _pin, _ticket], true, 1)

func _on_peer_disconnected(id: int) -> void:
	guests.erase(id)
	_last_seen.erase(id)
	_peer_inputs.erase(id)
	_on_connection_lost(id)

func _on_connection_lost(id: int) -> void:
	if not host:
		if state == State.PLAY:
			if deadline == 0:
				deadline = Time.get_ticks_msec() + GRACE_MS
				changed.emit()
			if peer:
				peer.close()
				peer = null
			_connect_until = Time.get_ticks_msec() + 500
		else:
			_fail("host" if state != State.CONNECTING else "timeout")
		return

	# Host handling guest disconnect
	for s in slots:
		if int(s["peer_id"]) == id:
			s["connected"] = false
			var idx := int(s["slot"])
			if state == State.LOBBY:
				s["peer_id"] = -2
				s["participant_id"] = ""
				s["name"] = ""
				s["ready"] = false
				s["is_bot"] = false
				s["ticket"] = ""
				_broadcast_lobby()
			elif state == State.PLAY:
				var is_active := (idx == active_slot_blue or idx == active_slot_gold)
				disconnect_events.append({
					"slot": idx,
					"name": str(s["name"]),
					"team": int(s["team"]),
					"number": int(s["number"]),
					"round": round_number,
					"active": is_active,
					"at_ms": Time.get_ticks_msec(),
				})
				# Only active-player disconnects pause the duel!
				if is_active:
					disconnected_slot = idx
					if deadline == 0:
						deadline = Time.get_ticks_msec() + GRACE_MS
				_broadcast_lobby()
			changed.emit()
			return

func _find_open_slot_balanced() -> int:
	if bool(config.get("auto_balance", true)):
		var counts := [0, 0]
		for s in slots:
			if int(s["peer_id"]) != -2:
				counts[int(s["team"])] += 1
		var preferred_team := 0 if counts[0] <= counts[1] else 1
		for s in slots:
			if int(s["team"]) == preferred_team and int(s["peer_id"]) == -2:
				return int(s["slot"])
	for s in slots:
		if int(s["peer_id"]) == -2:
			return int(s["slot"])
	return -1

func fill_empty_with_bots() -> void:
	if not host or state != State.LOBBY or not bool(config.get("allow_bots", true)):
		return
	for s in slots:
		if int(s["peer_id"]) == -2:
			s["peer_id"] = -1
			s["participant_id"] = "bot_" + token(4)
			s["is_bot"] = true
			s["name"] = "Bot %s%d" % ["B" if int(s["team"]) == 0 else "G", int(s["number"])]
			s["ready"] = true
			s["connected"] = true
	_broadcast_lobby()

func clear_bots() -> void:
	if not host or state != State.LOBBY:
		return
	for s in slots:
		if int(s["peer_id"]) == -1:
			s["peer_id"] = -2
			s["participant_id"] = ""
			s["is_bot"] = false
			s["name"] = ""
			s["ready"] = false
			s["connected"] = false
	_broadcast_lobby()

func switch_team(slot_idx: int) -> bool:
	if state != State.LOBBY:
		return false
	if not host:
		_send(["switch_team"], true, 1)
		return true
	if slot_idx < 0 or slot_idx >= slots.size():
		return false
	var cur := slots[slot_idx]
	if int(cur["peer_id"]) == -2:
		return false
	var target_team := 1 - int(cur["team"])
	for s in slots:
		if int(s["team"]) == target_team and int(s["peer_id"]) == -2:
			var moved_pid := int(cur["peer_id"])
			s["peer_id"] = moved_pid
			s["participant_id"] = cur["participant_id"]
			s["name"] = cur["name"]
			s["is_bot"] = cur["is_bot"]
			s["ready"] = (moved_pid <= 0) # reset guest ready on team change
			s["connected"] = cur["connected"]
			s["ticket"] = cur["ticket"]
			if moved_pid == 0:
				_my_slot = int(s["slot"])
			cur["peer_id"] = -2
			cur["participant_id"] = ""
			cur["name"] = ""
			cur["is_bot"] = false
			cur["ready"] = false
			cur["connected"] = false
			cur["ticket"] = ""
			_broadcast_lobby()
			return true
	return false

func toggle_ready() -> void:
	if state != State.LOBBY:
		return
	if host:
		slots[_my_slot]["ready"] = not bool(slots[_my_slot]["ready"])
		_broadcast_lobby()
	else:
		_send(["ready", not bool(slots[_my_slot]["ready"])], true, 1)

func _substitute_bot(idx: int, reason: String) -> void:
	if idx < 0 or idx >= slots.size():
		return
	var s := slots[idx]
	var prev_pid := int(s["peer_id"])
	var prev_name := str(s["name"])
	if prev_pid > 0:
		_peer_inputs.erase(prev_pid)
		_last_seen.erase(prev_pid)
	s["peer_id"] = -1
	s["ticket"] = "" # Expire old reconnect ticket once seat is reassigned
	s["is_bot"] = true
	s["connected"] = true
	s["ready"] = true
	if prev_name.is_empty():
		s["name"] = "Bot %s%d" % ["B" if int(s["team"]) == 0 else "G", int(s["number"])]
	bot_substitutions.append({
		"slot": idx,
		"replaced_name": prev_name,
		"team": int(s["team"]),
		"number": int(s["number"]),
		"round": round_number,
		"reason": reason,
	})

func replace_disconnected_with_bot() -> void:
	if not host or disconnected_slot < 0 or disconnected_slot >= slots.size():
		return
	_substitute_bot(disconnected_slot, "active_disconnect_timeout")
	disconnected_slot = -1
	deadline = 0
	_broadcast_lobby()
	changed.emit()

func send_reaction(emoji_idx: int) -> bool:
	if not bool(config.get("allow_reactions", true)) or state != State.PLAY:
		return false
	if emoji_idx < 0 or emoji_idx >= REACTION_EMOJIS.size():
		return false
	var now := Time.get_ticks_msec()
	if now - _local_reaction_ms < REACTION_COOLDOWN_MS:
		return false
	_local_reaction_ms = now
	if host:
		_handle_reaction(_my_slot, emoji_idx)
	else:
		_send(["react", emoji_idx], false, 1)
	return true

func _handle_reaction(slot_idx: int, emoji_idx: int) -> void:
	if not bool(config.get("allow_reactions", true)):
		return
	if slot_idx < 0 or slot_idx >= slots.size() or emoji_idx < 0 or emoji_idx >= REACTION_EMOJIS.size():
		return
	var now := Time.get_ticks_msec()
	if now - int(_reaction_last_ms.get(slot_idx, -REACTION_COOLDOWN_MS)) < REACTION_COOLDOWN_MS:
		return
	_reaction_last_ms[slot_idx] = now
	var info := {"slot": slot_idx, "emoji": REACTION_EMOJIS[emoji_idx], "name": str(slots[slot_idx]["name"]), "team": int(slots[slot_idx]["team"])}
	_broadcast(["react", slot_idx, emoji_idx], false)
	event.emit("react", info)

func can_start() -> bool:
	if not host or state != State.LOBBY:
		return false
	for s in slots:
		if int(s["peer_id"]) == -2:
			return false
		if not bool(s["ready"]):
			return false
	return true

func start() -> void:
	if not can_start():
		return
	_epoch += 1
	match_id = token(16)
	_begin_match(false)
	_broadcast(["begin", match_id, _epoch, config, _public_slots()], true)
	_publish_frame(true)

func return_to_lobby() -> void:
	if not host:
		_send(["to_lobby"], true, 1)
		return
	state = State.LOBBY
	phase = Phase.READY
	deadline = 0
	disconnected_slot = -1
	for s in slots:
		if int(s["peer_id"]) != -2:
			s["ready"] = (int(s["peer_id"]) <= 0)
			_zero_slot_stats(s)
	_broadcast_lobby()

func _public_slots() -> Array:
	var out: Array = []
	for s in slots:
		var d := s.duplicate()
		d.erase("ticket")
		out.append(d)
	return out

func _build_cycle_queue() -> void:
	var n: int = int(config.get("team_size", 3))
	_queue.clear()
	for i in range(1, n + 1):
		_queue.append(i)
	for i in range(_queue.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := _queue[i]
		_queue[i] = _queue[j]
		_queue[j] = tmp
	if _queue.size() > 1 and _queue[0] == _last_called:
		var tmp := _queue[0]
		_queue[0] = _queue[1]
		_queue[1] = tmp

func _begin_match(resumed: bool) -> void:
	if not resumed:
		team_scores = [0, 0]
		regulation_scores = [0, 0]
		round_number = 0
		cycle_number = 1
		cycle_id = 0
		round_id = 0
		regulation_rounds = int(config.get("team_size", 3)) * int(config.get("cycles", 3))
		sudden_death = false
		sudden_death_attempt = 0
		match_started_msec = Time.get_ticks_msec()
		match_duration_sec = 0.0
		disconnect_events.clear()
		bot_substitutions.clear()
		_last_called = -1
		_recorded_keys.clear()
		_queue.clear()
		for s in slots:
			_zero_slot_stats(s)
		if host:
			_start_next_round()
	state = State.PLAY
	deadline = 0
	disconnected_slot = -1
	_received = -1
	_serial = 0
	_reset_input_state()
	changed.emit()

func _find_slot_by_team_num(team: int, num: int) -> int:
	for s in slots:
		if int(s["team"]) == team and int(s["number"]) == num:
			return int(s["slot"])
	return -1

func _start_next_round() -> void:
	if _queue.is_empty():
		_build_cycle_queue()
		cycle_id += 1
	active_number = _queue.pop_front()
	next_number = _queue[0] if not _queue.is_empty() else 0
	_last_called = active_number
	round_number += 1
	round_id += 1
	if not sudden_death:
		cycle_number = int(floor(float(round_number - 1) / float(config.get("team_size", 3)))) + 1
	active_slot_blue = _find_slot_by_team_num(0, active_number)
	active_slot_gold = _find_slot_by_team_num(1, active_number)

	# If a waiting player disconnected earlier and hasn't returned before their turn, sub a bot now
	for idx in [active_slot_blue, active_slot_gold]:
		if idx >= 0 and int(slots[idx]["peer_id"]) > 0 and not bool(slots[idx]["connected"]):
			_substitute_bot(idx, "waiting_player_absent_at_turn")

	for idx in [active_slot_blue, active_slot_gold]:
		if idx >= 0:
			slots[idx]["turns"] = int(slots[idx]["turns"]) + 1
			slots[idx]["rounds_played"] = int(slots[idx]["rounds_played"]) + 1
			if sudden_death:
				slots[idx]["sd_turns"] = int(slots[idx]["sd_turns"]) + 1

	sim.reset(round_number, "blue_%d" % active_number, "gold_%d" % active_number)
	_prev_miss_cd = [0, 0]
	_prev_fake_ticks = [0, 0]
	_bot_blue.reset()
	_bot_gold.reset()
	_peer_inputs.clear()
	round_winner_team = -1
	round_winner_slot = -1
	round_reason = -1
	countdown_ticks = COUNTDOWN_TICKS
	phase = Phase.COUNTDOWN
	event.emit("call", {"number": active_number, "next": next_number, "round": round_number, "round_id": round_id, "cycle": cycle_number})

func _reset_input_state() -> void:
	_sent = 0
	_last_dir = Vector2.ZERO
	_peer_inputs.clear()
	_blend = 1.0

func _send(a: Array, reliable := true, target := 1) -> void:
	if not peer or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	var raw := var_to_bytes(a)
	bytes_sent += raw.size()
	packets_sent += 1
	peer.set_target_peer(target)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	peer.put_packet(raw)

func _broadcast(a: Array, reliable := true) -> void:
	if not host or not peer:
		return
	for s in slots:
		var pid := int(s["peer_id"])
		if pid > 0 and bool(s["connected"]):
			_send(a, reliable, pid)

func _broadcast_lobby() -> void:
	_broadcast(["lobby", _public_slots(), state, deadline, disconnected_slot], true)
	changed.emit()

func _process(_dt: float) -> void:
	if state == State.OFF:
		return
	var now := Time.get_ticks_msec()
	_discovery(now)
	if deadline > 0 and now >= deadline:
		if host:
			replace_disconnected_with_bot()
		else:
			_fail("host")
			return
	if not peer:
		if deadline > 0 and now >= _connect_until:
			_dial()
		return
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		peer.poll()
	if not peer:
		return
	for i in range(mini(peer.get_available_packet_count(), 128)):
		var id := peer.get_packet_peer()
		var raw := peer.get_packet()
		bytes_recv += raw.size()
		packets_recv += 1
		if raw.size() < 4 or raw.size() > 8192:
			continue
		var a = bytes_to_var(raw)
		if a is Array and a.size() > 0 and a[0] is String:
			_receive(id, a)
		if not peer:
			return
	if host:
		for id in guests.keys():
			if now > int(guests[id]):
				guests.erase(id)
				peer.disconnect_peer(id, true)
		if now >= _ping_at:
			_ping_at = now + 1000
			_broadcast(["ping", now], false)
	elif not host and state == State.CONNECTING and now >= _connect_until:
		_on_connection_lost(1)

func _receive(id: int, a: Array) -> void:
	var now := Time.get_ticks_msec()
	if host and a[0] == "hello":
		_admit(id, a)
		return
	if not host and id == 1:
		match a[0]:
			"error":
				_fail(str(a[1]) if a.size() > 1 else "error")
			"welcome":
				if a.size() == 6 and a[1] == VERSION:
					config = a[2]
					slots.clear()
					for d in a[3]:
						slots.append(d)
					_my_slot = int(a[4])
					_ticket = str(a[5])
					state = State.LOBBY
					changed.emit()
			"lobby":
				if a.size() >= 2 and a[1] is Array:
					slots.clear()
					for d in a[1]:
						slots.append(d)
					if a.size() >= 5:
						deadline = int(a[3])
						disconnected_slot = int(a[4])
					if state != State.PLAY:
						state = State.LOBBY
					changed.emit()
			"begin":
				if a.size() == 5:
					match_id = str(a[1])
					_epoch = int(a[2])
					config = a[3]
					slots.clear()
					for d in a[4]:
						slots.append(d)
					_begin_match(false)
			"frame":
				if state == State.PLAY:
					_apply_frame(a)
			"react":
				if a.size() == 3 and state == State.PLAY:
					var sidx := int(a[1])
					var eidx := int(a[2])
					if sidx >= 0 and sidx < slots.size() and eidx >= 0 and eidx < REACTION_EMOJIS.size():
						event.emit("react", {"slot": sidx, "emoji": REACTION_EMOJIS[eidx], "name": str(slots[sidx]["name"]), "team": int(slots[sidx]["team"])})
			"end":
				if a.size() >= 5:
					match_id = str(a[1])
					team_scores = a[2]
					slots.clear()
					for d in a[3]:
						slots.append(d)
					sudden_death = bool(a[4])
					if a.size() >= 6:
						match_duration_sec = float(a[5])
					if a.size() >= 7:
						regulation_scores = a[6]
					_finish_match()
			"ping":
				_send(["pong", a[1]], false, 1)
		return

	# Host receives authenticated peer message
	if not host:
		return
	if a[0] == "pong" and a.size() == 2:
		_last_seen[id] = now
		latency = now - int(a[1])
		return

	var sender_slot := _slot_for_peer(id)
	if sender_slot < 0:
		return

	match a[0]:
		"ready":
			if state == State.LOBBY and a.size() == 2 and a[1] is bool:
				slots[sender_slot]["ready"] = a[1]
				_broadcast_lobby()
		"switch_team":
			if state == State.LOBBY:
				switch_team(sender_slot)
		"react":
			if state == State.PLAY and a.size() == 2 and a[1] is int:
				_handle_reaction(sender_slot, int(a[1]))
		"to_lobby":
			if state == State.RESULT:
				return_to_lobby()
		"move", "act":
			# STRICT HOST AUTHORITY: reject inputs from inactive/waiting players!
			if state != State.PLAY or deadline > 0 or not phase in [Phase.CONTEST, Phase.CARRY]:
				return
			if sender_slot != active_slot_blue and sender_slot != active_slot_gold:
				return
			_accept_input(id, a)

func _slot_for_peer(id: int) -> int:
	for s in slots:
		if int(s["peer_id"]) == id:
			return int(s["slot"])
	return -1

func _admit(id: int, a: Array) -> void:
	if not guests.has(id) or a.size() != 6:
		return
	if str(a[1]) != VERSION or (str(a[2]) != "" and str(a[2]) != str(config.get("code", ""))):
		_send(["error", "version"], true, id)
		return
	if str(a[4]) != _pin:
		_send(["error", "pin"], true, id)
		return
	var ticket := str(a[5])
	var target_slot := -1
	if not ticket.is_empty():
		for s in slots:
			if str(s["ticket"]) == ticket:
				target_slot = int(s["slot"])
				break
	if target_slot < 0:
		if state != State.LOBBY:
			_send(["error", "full"], true, id)
			return
		target_slot = _find_open_slot_balanced()
		if target_slot < 0:
			_send(["error", "full"], true, id)
			return
		slots[target_slot]["participant_id"] = "p_" + token(6)
		slots[target_slot]["name"] = clean(str(a[3])) if not clean(str(a[3])).is_empty() else "P%d" % (target_slot + 1)
		slots[target_slot]["ticket"] = token(16)
		slots[target_slot]["ready"] = false

	guests.erase(id)
	slots[target_slot]["peer_id"] = id
	slots[target_slot]["is_bot"] = false
	slots[target_slot]["connected"] = true
	if disconnected_slot == target_slot:
		disconnected_slot = -1
		deadline = 0
	_send(["welcome", VERSION, config, _public_slots(), target_slot, slots[target_slot]["ticket"]], true, id)
	if state == State.PLAY:
		_send(["begin", match_id, _epoch, config, _public_slots()], true, id)
		_publish_frame(true)
	else:
		_broadcast_lobby()

func _accept_input(id: int, a: Array) -> void:
	if a.size() != 5 or int(a[1]) != _epoch or int(a[2]) != round_number:
		return
	if not _peer_inputs.has(id):
		_peer_inputs[id] = {"dir": Vector2.ZERO, "btns": 0, "ack": -1, "act_seq": -1, "tick": _sent}
	var st: Dictionary = _peer_inputs[id]
	var seq := int(a[3])
	if a[0] == "move" and seq > int(st["ack"]) and a[4] is Vector2:
		var v: Vector2 = a[4]
		if v.is_finite() and v.length_squared() <= 1.001:
			st["dir"] = v.limit_length()
			st["ack"] = seq
			st["tick"] = _sent
	elif a[0] == "act" and seq > int(st["act_seq"]) and a[4] is int:
		st["act_seq"] = seq
		st["btns"] = int(st["btns"]) | (int(a[4]) & 3)

func step(local_intent: MatchTypes.PlayerIntent) -> void:
	if state != State.PLAY or deadline > 0:
		return
	_sent += 1
	if not host:
		if is_active_player():
			if _sent % 3 == 0 or not _last_dir.is_equal_approx(local_intent.direction):
				_send(["move", _epoch, round_number, _sent, local_intent.direction], false, 1)
				_last_dir = local_intent.direction
			var mask := int(local_intent.grab_pressed) + 2 * int(local_intent.fake_grab_pressed)
			if mask != 0:
				_send(["act", _epoch, round_number, _sent, mask], true, 1)
		return

	# Host fixed-tick simulation
	var dirty := false
	match phase:
		Phase.COUNTDOWN:
			countdown_ticks -= 1
			if countdown_ticks <= 0:
				phase = Phase.CONTEST
				event.emit("go", {})
				dirty = true
		Phase.CONTEST, Phase.CARRY:
			var snap := sim.get_snapshot()
			var intent_b := _intent_for_slot(active_slot_blue, local_intent, snap, MatchTypes.Side.LEFT, _bot_blue)
			var intent_g := _intent_for_slot(active_slot_gold, local_intent, snap, MatchTypes.Side.RIGHT, _bot_gold)
			var prev_carrier := sim.carrier_side
			var res := sim.step(intent_b, intent_g)
			if res == null and sim.tick >= round_max_ticks:
				res = MatchTypes.RoundResult.new()
				res.round_number = round_number
				res.winning_side = MatchTypes.Side.NONE
				res.reason = MatchTypes.RoundReason.TIMEOUT
				res.duration_ticks = sim.tick

			# Track per-runner action stats (miss & fake)
			for i in range(2):
				var sidx := active_slot_blue if i == 0 else active_slot_gold
				if sidx >= 0:
					if sim.miss_cooldown_ticks[i] > _prev_miss_cd[i]:
						slots[sidx]["missed_grabs"] = int(slots[sidx]["missed_grabs"]) + 1
					if sim.fake_grab_ticks[i] > _prev_fake_ticks[i]:
						slots[sidx]["fake_grabs"] = int(slots[sidx]["fake_grabs"]) + 1
				_prev_miss_cd[i] = sim.miss_cooldown_ticks[i]
				_prev_fake_ticks[i] = sim.fake_grab_ticks[i]

			if prev_carrier == -1 and sim.carrier_side != -1:
				phase = Phase.CARRY
				var grab_slot := active_slot_blue if sim.carrier_side == MatchTypes.Side.LEFT else active_slot_gold
				if grab_slot >= 0:
					slots[grab_slot]["grabs"] = int(slots[grab_slot]["grabs"]) + 1
				dirty = true
				event.emit("grab", {"side": sim.carrier_side, "slot": grab_slot})
			if res != null:
				_record_round_result(res)
				dirty = true
		Phase.ROUND_RESULT:
			freeze_ticks -= 1
			if freeze_ticks <= 0:
				if _is_match_over():
					match_duration_sec = float(Time.get_ticks_msec() - match_started_msec) / 1000.0
					_broadcast(["end", match_id, team_scores, _public_slots(), sudden_death, match_duration_sec, regulation_scores], true)
					_finish_match()
					return
				_start_next_round()
				dirty = true

	if dirty or _sent % 3 == 0:
		_publish_frame(dirty)

func _intent_for_slot(slot_idx: int, local_intent: MatchTypes.PlayerIntent, snap: MatchTypes.SimulationSnapshot, side_val: int, bot: BotFSM) -> MatchTypes.PlayerIntent:
	if slot_idx < 0 or slot_idx >= slots.size():
		return MatchTypes.PlayerIntent.new()
	var s := slots[slot_idx]
	var pid := int(s["peer_id"])
	if pid == 0:
		return local_intent
	if pid == -1 or not bool(s["connected"]):
		return bot.get_intent(snap, side_val)
	if _peer_inputs.has(pid):
		var st: Dictionary = _peer_inputs[pid]
		var btns := int(st["btns"])
		st["btns"] = 0
		var d: Vector2 = st["dir"] if (_sent - int(st["tick"]) < 18) else Vector2.ZERO
		return MatchTypes.PlayerIntent.new(d, bool(btns & 1), bool(btns & 2))
	return MatchTypes.PlayerIntent.new()

func _record_round_result(res: MatchTypes.RoundResult) -> void:
	var key := "%s_%d" % [match_id, res.round_number]
	if _recorded_keys.has(key):
		return
	_recorded_keys[key] = true
	round_reason = res.reason
	var win_slot := -1
	var lose_slot := -1
	if res.winning_side == MatchTypes.Side.LEFT:
		round_winner_team = 0
		win_slot = active_slot_blue
		lose_slot = active_slot_gold
		team_scores[0] += 1
		if not sudden_death:
			regulation_scores[0] += 1
	elif res.winning_side == MatchTypes.Side.RIGHT:
		round_winner_team = 1
		win_slot = active_slot_gold
		lose_slot = active_slot_blue
		team_scores[1] += 1
		if not sudden_death:
			regulation_scores[1] += 1
	else:
		round_winner_team = -1

	round_winner_slot = win_slot
	if win_slot >= 0 and lose_slot >= 0:
		var ws := slots[win_slot]
		var ls := slots[lose_slot]
		ws["wins"] = int(ws["wins"]) + 1
		ws["points_contributed"] = int(ws["points_contributed"]) + 1
		ws["current_streak"] = int(ws["current_streak"]) + 1
		ws["best_streak"] = maxi(int(ws["best_streak"]), int(ws["current_streak"]))
		ls["losses"] = int(ls["losses"]) + 1
		ls["current_streak"] = 0
		if res.reason == MatchTypes.RoundReason.ESCAPE:
			ws["escapes"] = int(ws["escapes"]) + 1
			if sudden_death:
				ws["sd_escapes"] = int(ws["sd_escapes"]) + 1
			var esc_sec := maxf(0.01, float(maxi(1, sim.tick - sim.pickup_tick)) / 60.0)
			var prev_best := float(ws["fastest_escape_sec"])
			if prev_best < 0.0 or esc_sec < prev_best:
				ws["fastest_escape_sec"] = snappedf(esc_sec, 0.01)
		elif res.reason == MatchTypes.RoundReason.TAG:
			ws["catches"] = int(ws["catches"]) + 1
			if sudden_death:
				ws["sd_catches"] = int(ws["sd_catches"]) + 1
	else:
		for idx in [active_slot_blue, active_slot_gold]:
			if idx >= 0:
				slots[idx]["draws"] = int(slots[idx]["draws"]) + 1

	freeze_ticks = FREEZE_TICKS
	phase = Phase.ROUND_RESULT
	event.emit("round", {"team": round_winner_team, "reason": round_reason})

func _is_match_over() -> bool:
	if round_number < regulation_rounds:
		return false
	if team_scores[0] != team_scores[1]:
		return true
	if not sudden_death:
		sudden_death = true
		sudden_death_attempt = 1
		_queue.clear()
		return false
	if sudden_death_attempt >= MAX_SUDDEN_DEATH:
		return true
	sudden_death_attempt += 1
	return false

func _publish_frame(reliable: bool) -> void:
	_serial += 1
	var values := PackedInt32Array([
		_epoch, _serial, round_number, cycle_number, phase, countdown_ticks,
		sim.tick, sim.carrier_side, sim.pickup_tick, team_scores[0], team_scores[1],
		active_number, active_slot_blue, active_slot_gold,
		round_winner_team, round_reason, int(sudden_death), sudden_death_attempt,
		next_number, cycle_id, round_id,
	])
	for i in range(2):
		values.append_array(PackedInt32Array([
			roundi(sim.positions[i].x * 100.0), roundi(sim.positions[i].y * 100.0),
			roundi(sim.velocities[i].x * 100.0), roundi(sim.velocities[i].y * 100.0),
			sim.miss_cooldown_ticks[i], sim.fake_grab_ticks[i],
		]))
	var pkt := ["frame", values]
	last_frame_bytes = var_to_bytes(pkt).size()
	_broadcast(pkt, reliable)

func _apply_frame(a: Array) -> void:
	if a.size() != 2 or not a[1] is PackedInt32Array:
		return
	var v: PackedInt32Array = a[1]
	if v.size() != 33 or v[0] != _epoch or v[1] <= _received:
		return
	var prev_phase := phase
	var prev_carrier := sim.carrier_side
	var prev_num := active_number
	_received = v[1]
	round_number = v[2]
	cycle_number = v[3]
	phase = v[4]
	countdown_ticks = v[5]
	sim.tick = v[6]
	sim.carrier_side = v[7]
	sim.pickup_tick = v[8]
	team_scores = [v[9], v[10]]
	active_number = v[11]
	active_slot_blue = v[12]
	active_slot_gold = v[13]
	round_winner_team = v[14]
	round_reason = v[15]
	sudden_death = bool(v[16])
	sudden_death_attempt = v[17]
	next_number = v[18]
	cycle_id = v[19]
	round_id = v[20]
	sim.round_number = round_number
	sim.phase = phase
	sim.round_finished = phase >= Phase.ROUND_RESULT
	for i in range(2):
		var j := 21 + i * 6
		_from[i] = sim.positions[i]
		sim.positions[i] = Vector2(v[j], v[j + 1]) / 100.0
		sim.velocities[i] = Vector2(v[j + 2], v[j + 3]) / 100.0
		sim.miss_cooldown_ticks[i] = v[j + 4]
		sim.fake_grab_ticks[i] = v[j + 5]
	sim.rumal_position = GameConfig.RUMAL_START_POS if sim.carrier_side == -1 else sim.positions[sim.carrier_side]
	_blend = 0.0 if (prev_phase == phase and phase in [Phase.CONTEST, Phase.CARRY]) else 1.0
	if active_number != prev_num:
		event.emit("call", {"number": active_number, "next": next_number, "round": round_number, "round_id": round_id, "cycle": cycle_number})
	if prev_phase == Phase.COUNTDOWN and phase in [Phase.CONTEST, Phase.CARRY]:
		event.emit("go", {})
	if prev_carrier == -1 and sim.carrier_side != -1:
		event.emit("grab", {"side": sim.carrier_side})
	if prev_phase != phase and phase == Phase.ROUND_RESULT:
		event.emit("round", {"team": round_winner_team, "reason": round_reason})

func display_snapshot(dt: float) -> MatchTypes.SimulationSnapshot:
	var snap := sim.get_snapshot()
	snap.ticks_remaining = maxi(0, round_max_ticks - sim.tick)
	if host or phase not in [Phase.CONTEST, Phase.CARRY]:
		return snap
	_blend = minf(1.0, _blend + dt * 18.0)
	for r in snap.runners:
		r.position = _from[r.side].lerp(r.position, _blend)
	return snap

func compute_awards() -> Dictionary:
	var humans: Array[Dictionary] = []
	for s in slots:
		if int(s["peer_id"]) != -2 and not bool(s["is_bot"]):
			humans.append(s)
	var out := {
		"mvp": [],
		"best_escaper": [],
		"best_catcher": [],
		"fastest_escape": [],
		"longest_streak": [],
	}
	if humans.is_empty():
		return out

	var max_pts := 0
	var max_esc := 0
	var max_cat := 0
	var max_str := 0
	var min_fast := -1.0
	for s in humans:
		max_pts = maxi(max_pts, int(s.get("points_contributed", 0)))
		max_esc = maxi(max_esc, int(s.get("escapes", 0)))
		max_cat = maxi(max_cat, int(s.get("catches", 0)))
		max_str = maxi(max_str, int(s.get("best_streak", 0)))
		var fe := float(s.get("fastest_escape_sec", -1.0))
		if fe >= 0.0 and (min_fast < 0.0 or fe < min_fast):
			min_fast = fe

	for s in humans:
		var label := "%s#%d %s" % ["B" if int(s["team"]) == 0 else "G", int(s["number"]), str(s["name"])]
		if max_pts > 0 and int(s.get("points_contributed", 0)) == max_pts:
			out["mvp"].append(label)
		if max_esc > 0 and int(s.get("escapes", 0)) == max_esc:
			out["best_escaper"].append(label)
		if max_cat > 0 and int(s.get("catches", 0)) == max_cat:
			out["best_catcher"].append(label)
		if max_str > 0 and int(s.get("best_streak", 0)) == max_str:
			out["longest_streak"].append(label)
		var fe := float(s.get("fastest_escape_sec", -1.0))
		if min_fast >= 0.0 and absf(fe - min_fast) < 0.005:
			out["fastest_escape"].append("%s (%.2fs)" % [label, fe])
	return out

func _finish_match() -> void:
	state = State.RESULT
	phase = Phase.MATCH_RESULT
	if _saved_id != match_id and not match_id.is_empty():
		_saved_id = match_id
		save_match_record()
	changed.emit()

func save_match_record() -> bool:
	if match_id.is_empty():
		return false
	var winner := -1 if team_scores[0] == team_scores[1] else (0 if team_scores[0] > team_scores[1] else 1)
	var record := {
		"id": match_id,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"mode": "%dv%d" % [int(config.get("team_size", 3)), int(config.get("team_size", 3))],
		"arena": config.get("arena", "school"),
		"cycles": int(config.get("cycles", 3)),
		"round_duration": int(config.get("seconds", 15)),
		"total_rounds": round_number,
		"regulation_scores": regulation_scores.duplicate(),
		"sudden_death": sudden_death,
		"sudden_death_attempt": sudden_death_attempt,
		"scores": team_scores.duplicate(),
		"winner_team": winner,
		"duration_sec": snappedf(match_duration_sec, 0.1),
		"disconnect_events": disconnect_events.duplicate(),
		"bot_substitutions": bot_substitutions.duplicate(),
		"awards": compute_awards(),
		"players": _public_slots(),
	}
	var abs_dir := ProjectSettings.globalize_path(STATS_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var path := STATS_DIR.path_join(match_id + ".json")
	if FileAccess.file_exists(path):
		return false
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(record))
	f.close()
	var bak := STATS_DIR.path_join("latest_match.bak")
	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_bak := ProjectSettings.globalize_path(bak)
	DirAccess.copy_absolute(abs_tmp, abs_bak)
	DirAccess.rename_absolute(abs_tmp, abs_path)
	return true
