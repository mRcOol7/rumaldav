extends Node
## Private ENet peer, independent of SceneTree RPC and of the solo controller.
signal changed
signal event(kind: String, seat: int)
signal failed(reason: String)

const VERSION := "RD7/1.1.0/2"
const PORT := 37671
const DISCOVERY := 37672
const GRACE := 15000
const Phase = MatchTypes.MatchPhase
enum State { OFF, SEARCH, CONNECTING, LOBBY, PLAY, RESULT }
var state := State.OFF
var host := false
var peer: ENetMultiplayerPeer
var udp: PacketPeerUDP
var guests := {} # ENet connection IDs awaiting admission
var remote := 0
var config := {}
var names := ["", ""]
var ready_seats := [false, false]
var rooms := {}
var address := ""
var nickname := ""
var latency := -1
var deadline := 0
var ctrl := MatchController.new()
var totals := {}
var interruptions := 0
var _pin := ""
var _ticket := ""
var _expected := ""
var _next_poll := 0
var _connect_until := 0
var _last_seen := 0
var _ping := 0
var _serial := 0
var _received := -1
var _action := -1
var _sent := 0
var _move_tick := 0
var _direction := Vector2.ZERO
var _buttons := 0
var _last_dir := Vector2.ZERO
var _elapsed := 0
var _round_reason := -1
var _round_winner := -1
var _from := [Vector2.ZERO, Vector2.ZERO]
var _blend := 1.0
var _ack := 0
var _history := {}
var _epoch := 0
var _saved_id := ""
var stats_dir := "user://lan_matches"
var _rejects := {}

var _retry_at := 0
var _nonce := 0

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
	return value.strip_edges().replace("\n", " ").replace("\r", " ").replace("\t", " ").left(18)

func _exit_tree() -> void:
	close()

func close() -> void:
	if peer:
		peer.close()
	if udp:
		udp.close()
	peer = null
	udp = null
	state = State.OFF
	remote = 0
	deadline = 0
	_ticket = ""
	_pin = ""
	_expected = ""
	latency = -1
	_next_poll = 0
	_retry_at = 0
	_ping = 0
	guests.clear()
	_rejects.clear()
	rooms.clear()
	config.clear()
	names = ["", ""]
	ready_seats = [false, false]
	_reset_inputs()

func _fail(reason: String) -> void:
	close()
	failed.emit(reason)

func create(player: String, title: String, arena: String, points: int, seconds: int, pin: String, avatar: String) -> void:
	close()
	host = true
	if arena not in ArenaRenderer.ARENA_IDS or points not in [1, 3, 5] or seconds not in [10, 15, 20, 30]:
		_fail("rules")
		return
	names[0] = clean(player)
	_pin = pin
	config = {"code": token(3).to_upper(), "title": clean(title), "arena": arena, "points": points,
		"seconds": seconds, "blue": avatar == "aarav"}
	peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 4) != OK:
		_fail("network")
		return
	peer.peer_connected.connect(_connected)
	peer.peer_disconnected.connect(_disconnected)
	udp = PacketPeerUDP.new()
	if udp.bind(DISCOVERY, "*") != OK:
		udp = null # Still allow manual and QR joining.
	state = State.LOBBY
	changed.emit()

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

func _discovery(now: int) -> void:
	if not udp:
		return
	if not host and now >= _next_poll:
		refresh()
		for key in rooms.keys():
			if now - rooms[key].seen > 5400:
				rooms.erase(key)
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
			udp.put_packet(var_to_bytes([VERSION, a[1], config.code, config.title, names[0], config.arena,
				remote != 0 or state != State.LOBBY, not _pin.is_empty()]))
		elif state == State.SEARCH and a.size() == 8 and a[1] == _nonce and a[2] is String and a[2].length() == 6 and a[2].is_valid_hex_number(false) and a[3] is String and a[4] is String and a[5] in ArenaRenderer.ARENA_IDS and a[6] is bool and a[7] is bool:
			if rooms.size() >= 32 and not rooms.has(a[2]):
				continue
			if ip.begins_with("127.") and rooms.has(a[2]) and not rooms[a[2]].ip.begins_with("127."):
				continue
			rooms[a[2]] = {"name": clean(a[3]), "player": clean(a[4]), "arena": a[5], "ip": ip,
				"full": bool(a[6]), "locked": bool(a[7]), "ms": now - _nonce, "seen": now}

func join(ip: String, player: String, pin: String, code := "") -> void:
	close()
	host = false
	if not local_ip(ip):
		_fail("address")
		return
	address = ip
	nickname = clean(player)
	_pin = pin
	_expected = code.to_upper()
	state = State.CONNECTING
	_dial()
	changed.emit()

func _dial() -> void:
	peer = ENetMultiplayerPeer.new()
	_connect_until = Time.get_ticks_msec() + (2500 if deadline else 7000)
	if peer.create_client(address, PORT) != OK:
		_lost()
		return
	peer.peer_connected.connect(_connected)
	peer.peer_disconnected.connect(_disconnected)

func _connected(id: int) -> void:
	if host:
		var socket := peer.get_peer(id)
		if not socket or not local_ip(socket.get_remote_address()):
			peer.disconnect_peer(id, true)
			return
		guests[id] = Time.get_ticks_msec() + 4500
	elif id == 1:
		_send(["hello", VERSION, _expected, nickname, _pin, _ticket], true, 1)

func _disconnected(id: int) -> void:
	guests.erase(id)
	_rejects.erase(id)
	if id == remote or (not host and id == 1):
		_retry_at = Time.get_ticks_msec() # close outside the ENet poll callback

func _lost() -> void:
	var disconnected := _retry_at != 0
	_retry_at = 0
	if host and remote:
		if not disconnected:
			peer.disconnect_peer(remote, true)
	if not host and peer:
		peer.close()
		peer = null
	remote = 0
	if state == State.PLAY:
		if not deadline:
			deadline = Time.get_ticks_msec() + GRACE
			interruptions += 1
			_reset_inputs()
			changed.emit()
		_connect_until = Time.get_ticks_msec() + 450
	elif host and state == State.RESULT:
		changed.emit()
	elif host:
		_ticket = ""
		names[1] = ""
		ready_seats = [false, false]
		changed.emit()
	elif state == State.RESULT:
		changed.emit()
	else:
		_fail("timeout" if state == State.CONNECTING else "host")

func _send(a: Array, reliable := true, target := 0) -> void:
	var id := target if target else remote
	if not id or not peer or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	peer.set_target_peer(id)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	peer.put_packet(var_to_bytes(a))

func _process(_dt: float) -> void:
	if state == State.OFF:
		return
	var now := Time.get_ticks_msec()
	_discovery(now)
	if deadline and now >= deadline:
		_fail("guest" if host else "host")
		return
	if not peer:
		if deadline and now >= _connect_until:
			_dial()
		return
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		peer.poll()
	if _retry_at or peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_lost()
		return
	for i in range(mini(peer.get_available_packet_count(), 96)):
		var id := peer.get_packet_peer()
		var raw := peer.get_packet()
		if raw.size() < 4 or raw.size() > (512 if host else 2048):
			continue
		var a = bytes_to_var(raw)
		if a is Array and a.size() > 0 and a[0] is String:
			_receive(id, a)
		if not peer:
			return
	for id in guests.keys():
		if now > guests[id]:
			guests.erase(id)
			peer.disconnect_peer(id, true)
	if not host and not remote and now >= _connect_until:
		_lost()
	elif remote and now - _last_seen > 3500:
		_lost()
	elif remote and now >= _ping:
		_ping = now + 700
		_send(["ping", now], false)

func _reject(id: int, reason: String) -> void:
	_send(["error", reason], true, id)
	_rejects[id] = true
	guests[id] = Time.get_ticks_msec() + 400

func _admit(id: int, a: Array) -> void:
	if not guests.has(id) or _rejects.has(id) or a.size() != 6:
		return
	for field in a:
		if not field is String or field.length() > 64:
			return
	if a[1] != VERSION or (a[2] != "" and a[2] != config.code):
		_reject(id, "version")
		return
	if remote and deadline == 0 and state == State.PLAY and a[5] == _ticket and a[4] == _pin:
		# A fresh socket can reach us before the old ENet link times out.
		_lost()
	if remote or (state != State.LOBBY and not deadline):
		_reject(id, "full")
		return
	if deadline and a[5] != _ticket:
		_reject(id, "full")
		return
	if not deadline and a[5] != "":
		_reject(id, "duplicate")
		return
	if a[4] != _pin:
		_reject(id, "pin")
		return
	guests.erase(id)
	remote = id
	_last_seen = Time.get_ticks_msec()
	if not deadline:
		names[1] = clean(a[3])
		_ticket = token(16)
	_send(["welcome", VERSION, config, names, _ticket])
	if deadline:
		deadline = 0
		_epoch += 1
		_reset_inputs()
		if ctrl.phase in [Phase.CONTEST, Phase.CARRY]:
			ctrl.set_paused(true)
			ctrl.set_paused(false)
		_send(["begin", ctrl.match_id, _epoch, true])
		_publish(true)
	else:
		_lobby()
	changed.emit()

func _lobby() -> void:
	_send(["lobby", ready_seats])
	changed.emit()

func toggle_ready() -> void:
	if state != State.LOBBY or not remote:
		return
	if host:
		ready_seats[0] = not ready_seats[0]
		_lobby()
	else:
		_send(["ready", not ready_seats[1]])

func start() -> void:
	if not host or state != State.LOBBY or not remote or false in ready_seats:
		return
	_epoch += 1
	_begin(token(16), false)
	_send(["begin", ctrl.match_id, _epoch, false])
	_publish(true)

func rematch() -> void:
	if state != State.RESULT or not remote:
		return
	if host:
		state = State.LOBBY
		ready_seats = [true, false]
		_lobby()
	else:
		_send(["again"])

func _begin(id: String, resumed: bool) -> void:
	if not resumed:
		_round_reason = -1
		ctrl = MatchController.new()
		ctrl.points_to_win = config.points
		ctrl.round_limit = 2 * ctrl.points_to_win + 1
		ctrl.simulation.round_ticks = config.seconds * 60
		ctrl.start_new_match(MatchTypes.BotDifficulty.MEDIUM, 0, id)
		totals = {"grabs": [0, 0], "catches": [0, 0], "escapes": [0, 0]}
		interruptions = 0
		_elapsed = 0
	_serial = 0
	_received = -1
	_reset_inputs()
	state = State.PLAY
	deadline = 0
	changed.emit()

func _reset_inputs() -> void:
	_sent = 0
	_ack = 0
	_action = -1
	_move_tick = -1
	_buttons = 0
	_direction = Vector2.ZERO
	_last_dir = Vector2.ZERO
	_history.clear()
	_blend = 1.0

func side(seat: int) -> int:
	return ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID if seat == 0 else MatchController.PARTICIPANT_B_ID)

func active() -> bool:
	return state == State.PLAY and not deadline and ctrl.phase in [Phase.CONTEST, Phase.CARRY]

func _receive(id: int, a: Array) -> void:
	var now := Time.get_ticks_msec()
	if host and a[0] == "hello":
		_admit(id, a)
		return
	if not host and id == 1 and not remote:
		if a[0] == "error" and a.size() == 2 and a[1] is String:
			_fail(a[1])
		elif a[0] == "welcome" and a.size() == 5 and a[1] == VERSION and valid_config(a[2]) and a[3] is Array and a[3].size() == 2 and a[3][0] is String and a[3][1] is String and a[4] is String:
			config = a[2]
			names = [clean(a[3][0]), clean(a[3][1])]
			_ticket = a[4]
			_expected = config.code
			remote = 1
			_last_seen = now
		return
	if id != remote or not remote:
		return
	if a.size() == 2 and a[1] is int:
		if a[0] == "ping":
			_last_seen = now
			_send(["pong", a[1]], false)
			return
		if a[0] == "pong" and a[1] <= now and a[1] >= now - 3500:
			latency = now - a[1]
			_last_seen = now
			return
	if host:
		if a[0] == "ready" and state == State.LOBBY and a.size() == 2 and a[1] is bool:
			ready_seats[1] = a[1]
			_lobby()
		elif a[0] == "again" and state in [State.RESULT, State.LOBBY]:
			state = State.LOBBY
			ready_seats[1] = true
			_lobby()
		elif active():
			_accept_input(a)
		return
	match a[0]:
		"lobby":
			if a.size() == 2 and a[1] is Array and a[1].size() == 2 and a[1][0] is bool and a[1][1] is bool:
				ready_seats = a[1]
				state = State.LOBBY
				changed.emit()
		"begin":
			if a.size() == 4 and a[1] is String and a[1].length() == 32 and a[2] is int and a[3] is bool:
				_epoch = a[2]
				_begin(a[1], a[3])
		"frame":
			if state == State.PLAY:
				_apply(a)
		"end":
			if a.size() == 5 and a[1] == ctrl.match_id and state == State.PLAY and ctrl.phase == Phase.MATCH_RESULT and a[2] is Dictionary and a[3] is int and a[4] is int:
				totals = a[2]
				_elapsed = a[3]
				interruptions = a[4]
				_finish()

static func valid_config(c: Variant) -> bool:
	return c is Dictionary and c.has_all(["code","title","arena","seconds","points","blue"]) and c.code is String and c.code.length() == 6 and c.code.is_valid_hex_number(false) and c.title is String and c.title == clean(c.title) and c.arena in ArenaRenderer.ARENA_IDS and c.seconds in [10,15,20,30] and c.points in [1,3,5] and c.blue is bool


func _accept_input(a: Array) -> void:
	if a.size() != 6 or not a[1] is int or not a[2] is int or a[1] != _epoch or a[2] != ctrl.round_number or not a[3] is int or not a[4] is int:
		return
	var seq: int = a[3]
	if seq < 1 or seq > _sent + 300 or a[4] < 0 or a[4] > ctrl.simulation.round_ticks or abs(a[4] - ctrl.simulation.tick) > 120:
		return
	if a[0] == "move" and seq > _ack and a[5] is Vector2:
		var v: Vector2 = a[5]
		if v.is_finite() and v.length_squared() <= 1.001:
			_direction = v.limit_length()
			_ack = seq
			_move_tick = _sent
	elif a[0] == "act" and seq > _action and a[5] is int and a[5] in [1,2,3]:
		_action = seq
		_buttons |= a[5]

func step(intent: MatchTypes.PlayerIntent) -> void:
	if state != State.PLAY or deadline or not remote:
		return
	_sent += 1
	var sim := ctrl.simulation
	if not host:
		if active():
			if _sent % 3 == 0 or not _last_dir.is_equal_approx(intent.direction):
				_send(["move", _epoch, ctrl.round_number, _sent, sim.tick, intent.direction], false)
				_last_dir = intent.direction
			var mask := int(intent.grab_pressed) + 2 * int(intent.fake_grab_pressed)
			if mask:
				_send(["act", _epoch, ctrl.round_number, _sent, sim.tick, mask])
			_history[_sent] = intent.direction
			_history.erase(_sent - 10)
		return
	var old_phase := ctrl.phase
	var old_carrier := sim.carrier_side
	var old_round := ctrl.round_number
	var other := MatchTypes.PlayerIntent.new(_direction if _sent - _move_tick < 15 else Vector2.ZERO, bool(_buttons & 1), bool(_buttons & 2))
	_buttons = 0
	var dirty := active() and (intent.grab_pressed or other.grab_pressed or intent.fake_grab_pressed or other.fake_grab_pressed)
	if active():
		_elapsed += 1
	ctrl.step(intent, other)
	if ctrl.round_number != old_round:
		_round_reason = -1
		_direction = Vector2.ZERO
	if old_carrier == -1 and sim.carrier_side != -1:
		var owner := 0 if sim.carrier_side == side(0) else 1
		totals.grabs[owner] += 1
		event.emit("grab", owner)
	if old_phase != ctrl.phase and ctrl.phase == Phase.ROUND_RESULT:
		var result := sim.last_result
		_round_reason = result.reason
		_round_winner = -1 if result.winning_side == -1 else (0 if result.winning_side == side(0) else 1)
		if _round_reason == MatchTypes.RoundReason.TAG:
			totals.catches[_round_winner] += 1
		elif _round_reason == MatchTypes.RoundReason.ESCAPE:
			totals.escapes[_round_winner] += 1
		event.emit("round", _round_winner)
	if old_phase == Phase.COUNTDOWN and old_phase != ctrl.phase:
		event.emit("go", -1)
	dirty = dirty or old_phase != ctrl.phase or old_carrier != sim.carrier_side
	if dirty or _sent % 3 == 0:
		_publish(dirty)
	if ctrl.phase == Phase.MATCH_RESULT:
		_send(["end", ctrl.match_id, totals, _elapsed, interruptions])
		_finish()

func _publish(important: bool) -> void:
	_serial += 1
	var sim := ctrl.simulation
	var values := PackedInt32Array([_epoch, _serial, ctrl.round_number, ctrl.phase, ctrl.countdown_ticks_remaining,
		sim.tick, sim.carrier_side, sim.pickup_tick, ctrl.score_a, ctrl.score_b, _ack, _round_reason, _round_winner])
	for i in range(2):
		values.append_array(PackedInt32Array([roundi(sim.positions[i].x * 100), roundi(sim.positions[i].y * 100),
			roundi(sim.velocities[i].x * 100), roundi(sim.velocities[i].y * 100), sim.miss_cooldown_ticks[i], sim.fake_grab_ticks[i]]))
	_send(["frame", values], important)

func _apply(a: Array) -> void:
	if a.size() != 2 or not a[1] is PackedInt32Array:
		return
	var v: PackedInt32Array = a[1]
	if v.size() != 25 or v[0] != _epoch or v[1] <= _received or v[6] not in [-1,0,1] or v[2] < 1 or v[2] > ctrl.round_limit or v[3] < 1 or v[3] > Phase.MATCH_RESULT:
		return
	if v[12] not in [-1,0,1] or v[5] < 0 or v[5] > ctrl.simulation.round_ticks or v[8] < 0 or v[9] < 0 or maxi(v[8],v[9]) > ctrl.points_to_win:
		return
	var sim := ctrl.simulation
	var phase := ctrl.phase
	var held := sim.carrier_side
	var reset := ctrl.round_number != v[2] or _received == -1
	var prev := display_snapshot(0)
	_received = v[1]
	ctrl.round_number = v[2]
	ctrl.phase = v[3]
	ctrl.countdown_ticks_remaining = v[4]
	sim.tick = v[5]
	sim.carrier_side = v[6]
	sim.pickup_tick = v[7]
	ctrl.score_a = v[8]
	ctrl.score_b = v[9]
	_ack = v[10]
	_round_reason = v[11]
	_round_winner = v[12]
	sim.round_number = ctrl.round_number
	sim.phase = ctrl.phase
	sim.round_finished = ctrl.phase >= Phase.ROUND_RESULT
	for i in range(2):
		var j := 13 + i * 6
		sim.positions[i] = Vector2(v[j], v[j+1]) / 100.0
		sim.velocities[i] = Vector2(v[j+2], v[j+3]) / 100.0
		sim.miss_cooldown_ticks[i] = v[j+4]
		sim.fake_grab_ticks[i] = v[j+5]
		_from[i] = prev.runners[i].position
	sim.rumal_position = GameConfig.RUMAL_START_POS if v[6] == -1 else sim.positions[v[6]]
	_blend = 1.0 if reset or not active() else 0.0
	for seq in _history.keys():
		if reset or seq <= _ack:
			_history.erase(seq)
	if held == -1 and v[6] != -1:
		event.emit("grab", 0 if v[6] == side(0) else 1)
	if phase != ctrl.phase and ctrl.phase == Phase.ROUND_RESULT:
		event.emit("round", _round_winner)
	if phase == Phase.COUNTDOWN and active():
		event.emit("go", -1)

func display_snapshot(dt: float) -> MatchTypes.SimulationSnapshot:
	var snap := ctrl.simulation.get_snapshot()
	if host or not active():
		return snap
	_blend = minf(1.0, _blend + dt * 20.0)
	for runner in snap.runners:
		var i: int = runner.side
		if i == side(1):
			# Presentation-only estimate. Never feed predicted positions back to rules.
			var delta := Vector2.ZERO
			var speed := ctrl.tuning.carrier_speed if runner.is_carrier else ctrl.tuning.free_speed
			for seq in _history:
				delta += _history[seq] * speed * GameConfig.FIXED_DT
			runner.position += delta.limit_length(2.0)
			runner.position = runner.position.clamp(Vector2.ZERO, Vector2(100,56))
		runner.position = _from[i].lerp(runner.position, _blend)
	return snap

func _finish() -> void:
	for key in ["grabs", "catches", "escapes"]:
		if not totals.has(key) or not totals[key] is Array or totals[key].size() != 2 or not totals[key][0] is int or not totals[key][1] is int:
			_fail("version")
			return
	state = State.RESULT
	if _saved_id != ctrl.match_id and ctrl.match_id.is_valid_hex_number(false) and ctrl.match_id.length() == 32:
		_saved_id = ctrl.match_id
		var seat := 0 if host else 1
		var winner := -1 if ctrl.score_a == ctrl.score_b else (0 if ctrl.score_a > ctrl.score_b else 1)
		var record := {"id": ctrl.match_id, "opponent": names[1-seat], "arena": config.arena, "seat": seat,
			"score": [ctrl.score_a, ctrl.score_b], "winner": winner, "winner_name": names[winner] if winner >= 0 else "",
			"grabs": totals.grabs[seat], "catches": totals.catches[seat], "escapes": totals.escapes[seat],
			"seconds": _elapsed / 60.0, "interruptions": interruptions}
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(stats_dir))
		var file := stats_dir.path_join(_saved_id + ".json")
		if not FileAccess.file_exists(file):
			var out := FileAccess.open(file + ".tmp", FileAccess.WRITE)
			if out:
				out.store_string(JSON.stringify(record))
				out.close()
				DirAccess.rename_absolute(ProjectSettings.globalize_path(file + ".tmp"), ProjectSettings.globalize_path(file))
	changed.emit()

