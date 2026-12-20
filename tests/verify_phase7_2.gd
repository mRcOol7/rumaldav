extends SceneTree

## Phase 7.2 verification: new assets, SFX registration, 4/6/8/10 real ENet loopback peers,
## expired tickets, post-reassignment move rejection, bot-disabled lobby, stale action rejection,
## and post-warmup memory stability across repeated lobby/match/leave cycles.

const GroupNet = preload("res://scripts/lan/group_session.gd")

var passed := 0
var failed := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		printerr("FAIL: " + msg)

func _init() -> void:
	call_deferred("_run")

func _pump(n: int) -> void:
	for i in range(n):
		await process_frame

func _run() -> void:
	print("=== PHASE 7.2 RELIABILITY & ASSET VERIFICATION ===")

	_test_assets_and_sfx()
	_test_bot_disabled_lobby_and_expired_ticket()
	_test_stale_action_and_no_false_mvp()
	await _test_enet_multi_peer(2)
	await _test_enet_multi_peer(3)
	await _test_enet_multi_peer(4)
	await _test_enet_multi_peer(5)
	_test_memory_stability_after_warmup()

	print("=== PHASE 7.2 SUMMARY: %d passed, %d failed ===" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _test_assets_and_sfx() -> void:
	var paths := [
		"res://assets/ui/team_badge_blue.png",
		"res://assets/ui/team_badge_gold.png",
		"res://assets/ui/award_trophy_mvp.png",
		"res://assets/audio/sfx_number_call.ogg",
	]
	for p in paths:
		check(ResourceLoader.exists(p) and load(p) != null, "Asset loads: " + p)
	check(AudioManager.SFX_PATHS.has("number_call"), "AudioManager registers 'number_call' SFX")
	check(AudioManager.SFX_PATHS["number_call"] == "res://assets/audio/sfx_number_call.ogg", "number_call points to sfx_number_call.ogg")

func _test_bot_disabled_lobby_and_expired_ticket() -> void:
	var h := GroupNet.new()
	root.add_child(h)
	h.create("Host", "NoBots", "school", 2, 1, "", {"allow_bots": false})
	h.fill_empty_with_bots()
	check(h.filled_count() == 1, "Bot-disabled lobby refuses fill_empty_with_bots()")

	# Simulate guest connected with secret ticket then replaced by bot
	h.slots[1]["peer_id"] = 42
	h.slots[1]["participant_id"] = "p_test"
	h.slots[1]["name"] = "OldGuest"
	h.slots[1]["ticket"] = "secret_old_ticket"
	h.slots[1]["connected"] = true
	h.slots[1]["ready"] = true
	h._peer_inputs[42] = {"dir": Vector2.RIGHT, "btns": 1, "ack": 5, "act_seq": 2, "tick": 1}
	h._substitute_bot(1, "timeout")
	check(str(h.slots[1]["ticket"]) == "", "Reassigning seat expires old reconnect ticket")
	check(not h._peer_inputs.has(42), "Reassigning seat clears old peer queued inputs")
	check(h._slot_for_peer(42) == -1, "Host ignores old peer ID after seat reassignment")
	h.close()
	h.queue_free()

func _test_stale_action_and_no_false_mvp() -> void:
	var h := GroupNet.new()
	root.add_child(h)
	h.create("Host", "Stale", "school", 2, 1, "")
	h.fill_empty_with_bots()
	h.start()
	h.phase = GroupNet.Phase.CONTEST
	# Inject stale action from previous round_number (0)
	h._accept_input(999, ["act", h._epoch, h.round_number - 1, 10, 1])
	check(not h._peer_inputs.has(999), "Host rejects stale action from previous round")
	# No eligible human scorer -> MVP award must be empty
	var awards := h.compute_awards()
	check(awards["mvp"].is_empty(), "No eligible human scorer yields empty MVP (no false award)")
	h.close()
	h.queue_free()

func _test_enet_multi_peer(team_size: int) -> void:
	var total := team_size * 2
	var h := GroupNet.new()
	root.add_child(h)
	h.create("Host", "M%dv%d" % [team_size, team_size], "school", team_size, 1, "5555")
	var guests: Array[GroupNet] = []
	for i in range(total - 1):
		var c := GroupNet.new()
		root.add_child(c)
		c.join("127.0.0.1", "P%d" % (i + 1), "5555", str(h.config["code"]))
		guests.append(c)

	var waited := 0
	var all_joined := false
	while waited < 300:
		await _pump(2)
		waited += 2
		var ok := true
		for c in guests:
			if c.state != GroupNet.State.LOBBY:
				ok = false
				break
		if ok:
			all_joined = true
			break
	check(all_joined, "%dv%d: All %d real ENet peers connect over loopback" % [team_size, team_size, total])
	if all_joined:
		for c in guests:
			c.toggle_ready()
		await _pump(20)
		check(h.can_start(), "%dv%d: Host sees all %d real peers ready" % [team_size, team_size, total])
		h.start()
		await _pump(25)
		var synced := true
		for c in guests:
			if c.state != GroupNet.State.PLAY or c.active_number != h.active_number:
				synced = false
				break
		check(synced, "%dv%d: All %d real peers sync PLAY state & active number (#%d)" % [team_size, team_size, total, h.active_number])

	for c in guests:
		c.close()
		c.queue_free()
	h.close()
	h.queue_free()
	await _pump(4)

func _test_memory_stability_after_warmup() -> void:
	# Warmup 2 cycles before measuring
	var mem_warm := 0
	for cycle in range(12):
		if cycle == 2:
			mem_warm = OS.get_static_memory_usage()
		var h := GroupNet.new()
		root.add_child(h)
		h.create("Host", "Mem%d" % cycle, "school", 3, 1, "")
		h.fill_empty_with_bots()
		h.start()
		for _t in range(120):
			h.step(MatchTypes.PlayerIntent.new())
		h.return_to_lobby()
		h.close()
		h.queue_free()
	var mem_end := OS.get_static_memory_usage()
	var delta := mem_end - mem_warm
	print("MEMORY_POST_WARMUP warm=%d B | end=%d B | delta=%d B (10 cycles)" % [mem_warm, mem_end, delta])
	check(delta < 2097152, "Post-warmup memory delta over 10 cycles < 2 MB (%d B)" % delta)
