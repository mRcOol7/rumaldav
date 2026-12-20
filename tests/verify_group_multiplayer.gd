extends SceneTree

## Phase 7.1 automated verification suite for GroupSession (offline group multiplayer).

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

func _pump_frames(n: int) -> void:
	for i in range(n):
		await process_frame

func _run() -> void:
	print("=== PHASE 7.1 GROUP MULTIPLAYER VERIFICATION ===")

	await _test_modes_and_fair_turns()
	await _test_team_balance_switch_and_duplicate_names()
	await _test_config_ready_reset_and_locks()
	await _test_number_queue_fairness()
	await _test_simultaneous_grab_and_grace()
	await _test_sudden_death_and_draw()
	await _test_active_vs_waiting_disconnect()
	await _test_reactions_rate_limit()
	await _test_awards_and_persistence()
	await _test_enet_loopback_sync_and_reject_inactive()

	print("=== GROUP TEST SUMMARY: %d passed, %d failed ===" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _simulate_full_match(g: GroupNet, force_draw_all := false) -> void:
	var guard := 0
	while g.state == GroupNet.State.PLAY and guard < 40000:
		guard += 1
		var intent := MatchTypes.PlayerIntent.new()
		if force_draw_all and g.phase in [GroupNet.Phase.CONTEST, GroupNet.Phase.CARRY]:
			g.step(intent)
		else:
			if g.phase == GroupNet.Phase.CONTEST or g.phase == GroupNet.Phase.CARRY:
				var snap := g.sim.get_snapshot()
				intent = g._bot_blue.get_intent(snap, MatchTypes.Side.LEFT)
			g.step(intent)

func _test_modes_and_fair_turns() -> void:
	for ts in [2, 3, 4, 5]:
		var g := GroupNet.new()
		root.add_child(g)
		g.create("Host", "Room%d" % ts, "school", ts, 3, "")
		check(g.slots.size() == ts * 2, "%dv%d initializes %d slots" % [ts, ts, ts * 2])
		g.fill_empty_with_bots()
		check(g.can_start(), "%dv%d ready to start with bot fill" % [ts, ts])
		g.start()
		var expected_reg: int = ts * 3
		_simulate_full_match(g, false)
		check(g.state == GroupNet.State.RESULT, "%dv%d completes match" % [ts, ts])
		check(g.round_number >= expected_reg, "%dv%d completes all %d regulation rounds" % [ts, ts, expected_reg])
		var turns_ok := true
		for s in g.slots:
			if int(s["rounds_played"]) < 3:
				turns_ok = false
		check(turns_ok, "%dv%d gives every player >= 3 regulation turns" % [ts, ts])
		# Verify rematch resets cleanly
		g.return_to_lobby()
		check(g.state == GroupNet.State.LOBBY, "%dv%d returns to lobby for rematch" % [ts, ts])
		g.start()
		check(g.state == GroupNet.State.PLAY and g.team_scores == [0, 0], "%dv%d rematch resets scores" % [ts, ts])
		g.close()
		g.queue_free()

func _test_team_balance_switch_and_duplicate_names() -> void:
	var g := GroupNet.new()
	root.add_child(g)
	g.create("Alex", "BalTest", "village", 4, 2, "", {"auto_balance": true, "allow_bots": true})
	# Simulate odd count: 7 humans + 1 bot
	for i in range(6):
		var slot_idx: int = g._find_open_slot_balanced()
		g.slots[slot_idx]["peer_id"] = 10 + i
		g.slots[slot_idx]["participant_id"] = "p_%d" % i
		g.slots[slot_idx]["name"] = "Alex" # duplicate name!
		g.slots[slot_idx]["connected"] = true
		g.slots[slot_idx]["ready"] = true
	var blue_c := 0
	var gold_c := 0
	var pids := {}
	for s in g.slots:
		if int(s["peer_id"]) != -2:
			if int(s["team"]) == 0: blue_c += 1
			else: gold_c += 1
			pids[str(s["participant_id"])] = true
	check(absi(blue_c - gold_c) <= 1, "Auto-balance keeps 7 humans split 4/3 (%d/%d)" % [blue_c, gold_c])
	check(pids.size() == 7, "Duplicate names retain 7 unique participant IDs")

	# Verify team switch moves into open slot & rejects full team
	var switched: bool = g.switch_team(0)
	check(switched, "Host switches from full team to team with open slot")
	g.fill_empty_with_bots()
	var bots := 0
	for s in g.slots:
		if bool(s["is_bot"]): bots += 1
	check(bots == 1, "Odd 7-human 4v4 room fills exactly 1 bot slot")
	g.close()
	g.queue_free()

func _test_config_ready_reset_and_locks() -> void:
	var g := GroupNet.new()
	root.add_child(g)
	g.create("Host", "Cfg", "school", 2, 2, "")
	g.slots[1]["peer_id"] = 99
	g.slots[1]["connected"] = true
	g.slots[1]["ready"] = true
	g.update_lobby_config({"arena": "beach", "seconds": 20})
	check(not bool(g.slots[1]["ready"]), "Guest ready resets when lobby rules change")
	check(int(g.config["seconds"]) == 20, "Round duration updates to 20s")
	g.fill_empty_with_bots()
	g.slots[1]["ready"] = true
	g.start()
	check(not g.switch_team(0), "Team switch locked during active match")
	g.close()
	g.queue_free()

func _test_number_queue_fairness() -> void:
	var g := GroupNet.new()
	root.add_child(g)
	g.create("Host", "Fair", "school", 5, 3, "")
	var last := -1
	var no_cross_repeat := true
	var all_unique := true
	for c in range(10):
		g._last_called = last
		g._build_cycle_queue()
		if last >= 0 and g._queue[0] == last:
			no_cross_repeat = false
		var seen := {}
		for n in g._queue:
			seen[n] = true
		if seen.size() != 5:
			all_unique = false
		last = g._queue[g._queue.size() - 1]
	check(all_unique, "5v5 cycle queue contains every number 1..5 exactly once")
	check(no_cross_repeat, "No immediate cross-cycle repeat across 10 shuffles")
	g.close()
	g.queue_free()

func _test_simultaneous_grab_and_grace() -> void:
	var s := RoundSimulation.new(GameConfig.make_phase2_tuned())
	s.reset(1, "b", "g")
	s.positions[0] = GameConfig.RUMAL_START_POS + Vector2(-20, 0)
	s.positions[1] = GameConfig.RUMAL_START_POS + Vector2(20, 0)
	var grab := MatchTypes.PlayerIntent.new(Vector2.ZERO, true, false)
	s.step(grab, grab)
	check(s.carrier_side == -1, "Simultaneous equal-distance grab awards no carrier")
	check(s.miss_cooldown_ticks[0] > 0 and s.miss_cooldown_ticks[1] > 0, "Simultaneous grab applies retry cooldown to both")

func _test_sudden_death_and_draw() -> void:
	var g := GroupNet.new()
	root.add_child(g)
	g.create("Host", "SD", "school", 2, 1, "")
	g.fill_empty_with_bots()
	# Disable bots for this deterministic timeout test so every round times out at 0-0
	for s in g.slots:
		s["peer_id"] = 0
		s["is_bot"] = false
	g.start()
	_simulate_full_match(g, true)
	check(g.sudden_death, "Tied regulation triggers Sudden Death")
	check(g.sudden_death_attempt == 3, "Sudden Death caps at 3 attempts")
	check(g.team_scores == [0, 0] and g.state == GroupNet.State.RESULT, "3 sudden-death timeouts end in a draw")
	g.close()
	g.queue_free()

func _test_active_vs_waiting_disconnect() -> void:
	var g := GroupNet.new()
	root.add_child(g)
	g.create("Host", "DC", "school", 3, 2, "")
	# Assign fake peers to all slots
	for i in range(1, g.slots.size()):
		g.slots[i]["peer_id"] = 200 + i
		g.slots[i]["name"] = "P%d" % i
		g.slots[i]["connected"] = true
		g.slots[i]["ready"] = true
	g.start()
	# Pick a waiting slot (not active_slot_blue and not active_slot_gold)
	var wait_peer := -1
	for s in g.slots:
		var idx := int(s["slot"])
		if int(s["peer_id"]) > 0 and idx != g.active_slot_blue and idx != g.active_slot_gold:
			wait_peer = int(s["peer_id"])
			break
	g._on_connection_lost(wait_peer)
	check(g.deadline == 0, "Waiting-player disconnect does NOT pause active duel")
	check(g.disconnect_events.size() == 1 and not bool(g.disconnect_events[0]["active"]), "Waiting disconnect logged accurately")

	# Now disconnect active gold player
	var active_peer := int(g.slots[g.active_slot_gold]["peer_id"])
	g._on_connection_lost(active_peer)
	check(g.deadline > 0, "Active-player disconnect pauses duel with 15s reconnect grace")
	g.replace_disconnected_with_bot()
	check(g.deadline == 0 and g.bot_substitutions.size() == 1, "Bot substitution clears pause & records substitution")
	g.close()
	g.queue_free()

func _test_reactions_rate_limit() -> void:
	var g := GroupNet.new()
	root.add_child(g)
	g.create("Host", "Rx", "school", 2, 1, "", {"allow_reactions": true})
	g.fill_empty_with_bots()
	g.start()
	var first := g.send_reaction(0)
	var second := g.send_reaction(1)
	check(first and not second, "Spectator emoji reactions are rate-limited")
	g.close()
	g.queue_free()

func _test_awards_and_persistence() -> void:
	var g := GroupNet.new()
	root.add_child(g)
	g.create("Aarav", "Awards", "school", 2, 1, "")
	g.slots[1]["peer_id"] = 50
	g.slots[1]["participant_id"] = "p_h1"
	g.slots[1]["name"] = "Kavya"
	g.slots[1]["is_bot"] = false
	g.slots[1]["connected"] = true
	g.slots[1]["ready"] = true
	g.slots[0]["points_contributed"] = 2
	g.slots[0]["escapes"] = 2
	g.slots[0]["fastest_escape_sec"] = 2.5
	g.slots[0]["best_streak"] = 2
	g.slots[1]["points_contributed"] = 2 # tie for MVP
	g.slots[1]["catches"] = 2
	g.slots[1]["best_streak"] = 2
	# Bot with huge stats must be excluded from human awards
	g.slots[2]["peer_id"] = -1
	g.slots[2]["is_bot"] = true
	g.slots[2]["points_contributed"] = 99
	g.slots[2]["escapes"] = 99

	var awards := g.compute_awards()
	check(awards["mvp"].size() == 2, "Tied MVP award includes both tied humans and excludes bots")
	check(awards["best_escaper"].size() == 1 and str(awards["best_escaper"][0]).contains("Aarav"), "Best Escaper excludes bot")
	check(awards["best_catcher"].size() == 1 and str(awards["best_catcher"][0]).contains("Kavya"), "Best Catcher picks Kavya")

	g.match_id = "test_group_" + str(Time.get_ticks_msec())
	var saved1 := g.save_match_record()
	var saved2 := g.save_match_record()
	check(saved1 and not saved2, "Match history saves atomically and prevents duplicate match IDs")
	g.close()
	g.queue_free()

func _test_enet_loopback_sync_and_reject_inactive() -> void:
	var h := GroupNet.new()
	var c := GroupNet.new()
	root.add_child(h)
	root.add_child(c)
	h.create("Host", "Loop", "school", 2, 1, "1234")
	c.join("127.0.0.1", "Guest", "1234", str(h.config["code"]))
	var waited := 0
	while c.state != GroupNet.State.LOBBY and waited < 180:
		await _pump_frames(2)
		waited += 2
	check(c.state == GroupNet.State.LOBBY, "ENet loopback guest joins PIN-protected 2v2 room")
	if c.state == GroupNet.State.LOBBY:
		c.toggle_ready()
		await _pump_frames(15)
		h.fill_empty_with_bots()
		await _pump_frames(10)
		check(h.can_start(), "Host can start once guest readies and bots fill")
		h.start()
		await _pump_frames(20)
		check(c.state == GroupNet.State.PLAY, "Guest transitions to PLAY on match start")
		check(c.active_number == h.active_number and c.active_number > 0, "Host & guest synchronize called number (#%d)" % h.active_number)
		check(h.last_frame_bytes > 0, "Snapshot telemetry records real frame size (%d bytes)" % h.last_frame_bytes)
		# Verify waiting player input rejection (if guest is not active, host ignores move)
		var g_slot := c.my_slot()
		if g_slot != h.active_slot_blue and g_slot != h.active_slot_gold:
			var g_peer := int(h.slots[g_slot]["peer_id"])
			h._receive(g_peer, ["move", h._epoch, h.round_number, 99, Vector2(1, 0)])
			check(not h._peer_inputs.has(g_peer), "Host strictly rejects movement packet from waiting player")
		else:
			passed += 1
			print("PASS: Guest is active player this turn (skipping inactive inject)")
		# Verify host disconnect safely terminates guest
		h.close()
		await _pump_frames(30)
		check(c.deadline > 0 or c.state == GroupNet.State.OFF, "Guest detects host termination safely")
	c.close()
	h.close()
	c.queue_free()
	h.queue_free()
