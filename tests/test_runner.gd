extends SceneTree

## Headless automated test runner for Rumal Daav core rules, Phase 2 regressions & RD-05 replay verification.
## Run with:
##   Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/test_runner.gd

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("=== Rumal Daav Headless Test Suite (Phase 2) ===")
	# Preserved Phase 1 baseline tests
	_test_equal_distance_center_reach()
	_test_t01_grab_radius_inclusive()
	_test_t02_simultaneous_equal_grab_tie()
	_test_t03_pickup_grace_17_vs_18_ticks()
	_test_t04_home_crossing_beats_tag_same_tick()
	_test_t05_final_tick_action_beats_timeout()
	_test_t06_seven_draws_match_end()
	_test_t07_alternating_sides_stable_participant_score()
	_test_t09_deterministic_replay()
	_test_diagonal_normalisation()
	_test_miss_cooldown_duration()
	# New Phase 2 regression & RD-05 tests
	_test_smooth_movement_and_clean_stop()
	_test_fake_grab_is_visual_only()
	_test_equal_physics_phase2_tuned()
	_test_rd05_replay_json_roundtrip()
	_test_bot_soak_phase2_tuned_200_matches()

	print("--------------------------------------")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % name)
	else:
		_failed += 1
		printerr("[FAIL] %s %s" % [name, detail])


func _test_equal_distance_center_reach() -> void:
	var sim := RoundSimulation.new(GameConfig.make_baseline_v1())
	sim.reset(1, "aarav", "kavya")
	var ticks_left: int = -1
	var ticks_right: int = -1
	for i in range(200):
		sim.step(
			MatchTypes.PlayerIntent.new(Vector2.RIGHT, false),
			MatchTypes.PlayerIntent.new(Vector2.LEFT, false)
		)
		if ticks_left == -1 and sim.positions[MatchTypes.Side.LEFT].distance_to(GameConfig.RUMAL_START_POS) <= GameConfig.GRAB_RADIUS:
			ticks_left = sim.tick
		if ticks_right == -1 and sim.positions[MatchTypes.Side.RIGHT].distance_to(GameConfig.RUMAL_START_POS) <= GameConfig.GRAB_RADIUS:
			ticks_right = sim.tick
	_assert(ticks_left > 0 and ticks_left == ticks_right, "RD-02 Equal distance reach (baseline)", "(left=%d, right=%d)" % [ticks_left, ticks_right])


func _test_t01_grab_radius_inclusive() -> void:
	var sim := RoundSimulation.new(GameConfig.make_baseline_v1())
	sim.reset(1, "aarav", "kavya")
	sim.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS + Vector2(-4.01, 0.0)
	sim.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, true), MatchTypes.PlayerIntent.new())
	var failed_outside: bool = (sim.carrier_side == MatchTypes.Side.NONE and sim.miss_cooldown_ticks[MatchTypes.Side.LEFT] == GameConfig.MISS_COOLDOWN_TICKS)

	sim.reset(1, "aarav", "kavya")
	sim.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS + Vector2(-4.0, 0.0)
	sim.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, true), MatchTypes.PlayerIntent.new())
	var succeeded_exact: bool = (sim.carrier_side == MatchTypes.Side.LEFT)

	_assert(failed_outside and succeeded_exact, "T01 Grab radius inclusive (4.0 vs 4.01)")


func _test_t02_simultaneous_equal_grab_tie() -> void:
	var sim := RoundSimulation.new(GameConfig.make_baseline_v1())
	sim.reset(1, "aarav", "kavya")
	sim.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS + Vector2(-3.0, 0.0)
	sim.positions[MatchTypes.Side.RIGHT] = GameConfig.RUMAL_START_POS + Vector2(3.0, 0.0)
	sim.step(
		MatchTypes.PlayerIntent.new(Vector2.ZERO, true),
		MatchTypes.PlayerIntent.new(Vector2.ZERO, true)
	)
	var ok: bool = (
		sim.carrier_side == MatchTypes.Side.NONE
		and sim.miss_cooldown_ticks[MatchTypes.Side.LEFT] == GameConfig.MISS_COOLDOWN_TICKS
		and sim.miss_cooldown_ticks[MatchTypes.Side.RIGHT] == GameConfig.MISS_COOLDOWN_TICKS
	)
	_assert(ok, "T02 Simultaneous equal-distance grab tie")


func _test_t03_pickup_grace_17_vs_18_ticks() -> void:
	var sim := RoundSimulation.new(GameConfig.make_baseline_v1())
	sim.reset(1, "aarav", "kavya")
	sim.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS + Vector2(-1.0, 0.0)
	sim.positions[MatchTypes.Side.RIGHT] = GameConfig.RUMAL_START_POS + Vector2(1.0, 0.0)
	sim.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, true), MatchTypes.PlayerIntent.new())
	var pickup_ok: bool = (sim.carrier_side == MatchTypes.Side.LEFT and sim.pickup_tick == 1)

	var tagged_early: bool = false
	for i in range(17):
		var res := sim.step(MatchTypes.PlayerIntent.new(), MatchTypes.PlayerIntent.new())
		if res != null:
			tagged_early = true

	var final_res := sim.step(MatchTypes.PlayerIntent.new(), MatchTypes.PlayerIntent.new())
	var tagged_at_18: bool = (
		final_res != null
		and final_res.reason == MatchTypes.RoundReason.TAG
		and final_res.winning_side == MatchTypes.Side.RIGHT
		and final_res.simulation_tick == 19
	)
	_assert(pickup_ok and not tagged_early and tagged_at_18, "T03 Pickup grace (no tag at 17, tag at 18 ticks)")


func _test_t04_home_crossing_beats_tag_same_tick() -> void:
	var sim := RoundSimulation.new(GameConfig.make_baseline_v1())
	sim.reset(1, "aarav", "kavya")
	sim.carrier_side = MatchTypes.Side.LEFT
	sim.pickup_tick = 0
	sim.tick = 30
	sim.positions[MatchTypes.Side.LEFT] = Vector2(GameConfig.LEFT_HOME_X, 28.0)
	sim.positions[MatchTypes.Side.RIGHT] = Vector2(GameConfig.LEFT_HOME_X + 1.0, 28.0)
	var res := sim.step(MatchTypes.PlayerIntent.new(), MatchTypes.PlayerIntent.new())
	_assert(res != null and res.reason == MatchTypes.RoundReason.ESCAPE and res.winning_side == MatchTypes.Side.LEFT, "T04 Home crossing beats tag on same tick")


func _test_t05_final_tick_action_beats_timeout() -> void:
	var sim := RoundSimulation.new(GameConfig.make_baseline_v1())
	sim.reset(1, "aarav", "kavya")
	sim.carrier_side = MatchTypes.Side.LEFT
	sim.pickup_tick = 0
	sim.tick = GameConfig.ROUND_MAX_TICKS - 1
	sim.positions[MatchTypes.Side.LEFT] = Vector2(50.0, 28.0)
	sim.positions[MatchTypes.Side.RIGHT] = Vector2(52.0, 28.0)
	var res := sim.step(MatchTypes.PlayerIntent.new(), MatchTypes.PlayerIntent.new())
	_assert(res != null and res.reason == MatchTypes.RoundReason.TAG and res.simulation_tick == GameConfig.ROUND_MAX_TICKS, "T05 Tag on tick 900 resolves before timeout")


func _test_t06_seven_draws_match_end() -> void:
	var ctrl := MatchController.new(GameConfig.make_baseline_v1())
	ctrl.start_new_match(MatchTypes.BotDifficulty.MEDIUM, MatchTypes.Side.LEFT, "test_t06")
	var idle := MatchTypes.PlayerIntent.new()
	var safety: int = 0
	while ctrl.phase != MatchTypes.MatchPhase.MATCH_RESULT and safety < 20000:
		ctrl.step(idle, idle)
		safety += 1
	var ok: bool = (
		ctrl.phase == MatchTypes.MatchPhase.MATCH_RESULT
		and ctrl.score_a == 0
		and ctrl.score_b == 0
		and ctrl.round_results.size() == GameConfig.MAX_ROUNDS
		and ctrl.last_summary != null
		and ctrl.last_summary.winner_participant_id == ""
	)
	_assert(ok, "T06 Seven timeout draws end 0-0")


func _test_t07_alternating_sides_stable_participant_score() -> void:
	var ctrl := MatchController.new(GameConfig.make_baseline_v1())
	ctrl.start_new_match(MatchTypes.BotDifficulty.EASY, MatchTypes.Side.LEFT, "test_t07")
	var s1: int = ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
	ctrl.round_number = 2
	var s2: int = ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
	ctrl.round_number = 3
	var s3: int = ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
	var sides_ok: bool = (s1 == MatchTypes.Side.LEFT and s2 == MatchTypes.Side.RIGHT and s3 == MatchTypes.Side.LEFT)

	ctrl.round_number = 2
	var res := MatchTypes.RoundResult.new()
	res.round_number = 2
	res.winning_side = MatchTypes.Side.RIGHT
	res.winning_participant_id = MatchController.PARTICIPANT_A_ID
	res.reason = MatchTypes.RoundReason.ESCAPE
	res.simulation_tick = 120
	ctrl._record_round_result(res)
	ctrl._record_round_result(res)
	var score_ok: bool = (ctrl.score_a == 1 and ctrl.score_b == 0 and ctrl.round_results.size() == 1)

	_assert(sides_ok and score_ok, "T07 Alternating sides & duplicate result guard")


func _test_t09_deterministic_replay() -> void:
	var run_once := func() -> Array:
		var sim := RoundSimulation.new(GameConfig.make_phase2_tuned())
		sim.reset(1, "aarav", "kavya")
		for t in range(150):
			var grab_a: bool = (t == 115)
			var dir_a: Vector2 = Vector2.RIGHT if t < 115 else Vector2.LEFT
			var dir_b: Vector2 = Vector2.LEFT
			var r := sim.step(MatchTypes.PlayerIntent.new(dir_a, grab_a), MatchTypes.PlayerIntent.new(dir_b, false))
			if r != null:
				return [r.winning_side, r.reason, r.simulation_tick]
		return [sim.positions[0], sim.positions[1], sim.carrier_side]

	var out1: Array = run_once.call()
	var out2: Array = run_once.call()
	_assert(out1 == out2, "T09 Deterministic fixed-tick replay")


func _test_diagonal_normalisation() -> void:
	var sim := RoundSimulation.new(GameConfig.make_baseline_v1())
	sim.reset(1, "aarav", "kavya")
	var start: Vector2 = sim.positions[MatchTypes.Side.LEFT]
	sim.step(MatchTypes.PlayerIntent.new(Vector2(1.0, 1.0), false), MatchTypes.PlayerIntent.new())
	var moved: float = sim.positions[MatchTypes.Side.LEFT].distance_to(start)
	var expected: float = GameConfig.FREE_SPEED * GameConfig.FIXED_DT
	_assert(absf(moved - expected) < 0.001, "Diagonal movement normalised (baseline)")


func _test_miss_cooldown_duration() -> void:
	var sim := RoundSimulation.new(GameConfig.make_baseline_v1())
	sim.reset(1, "aarav", "kavya")
	sim.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, true), MatchTypes.PlayerIntent.new())
	var started_cd: bool = (sim.miss_cooldown_ticks[MatchTypes.Side.LEFT] == GameConfig.MISS_COOLDOWN_TICKS)
	for i in range(GameConfig.MISS_COOLDOWN_TICKS):
		sim.step(MatchTypes.PlayerIntent.new(), MatchTypes.PlayerIntent.new())
	var cleared_cd: bool = (sim.miss_cooldown_ticks[MatchTypes.Side.LEFT] == 0)
	_assert(started_cd and cleared_cd, "Miss cooldown exact 21 ticks (0.35s)")


func _test_smooth_movement_and_clean_stop() -> void:
	var sim := RoundSimulation.new(GameConfig.make_phase2_tuned())
	sim.reset(1, "aarav", "kavya")
	# Accelerate for 15 ticks
	for i in range(15):
		sim.step(MatchTypes.PlayerIntent.new(Vector2.RIGHT, false), MatchTypes.PlayerIntent.new())
	var moving_speed: float = sim.velocities[MatchTypes.Side.LEFT].length()
	# Release controls for 10 ticks -> must decelerate cleanly to exact zero
	for i in range(10):
		sim.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, false), MatchTypes.PlayerIntent.new())
	var stopped_speed: float = sim.velocities[MatchTypes.Side.LEFT].length()
	_assert(moving_speed > 20.0 and stopped_speed == 0.0, "Phase 2 Smooth accel & clean stop (no drift)", "(move=%.2f, stop=%.2f)" % [moving_speed, stopped_speed])


func _test_fake_grab_is_visual_only() -> void:
	var sim := RoundSimulation.new(GameConfig.make_phase2_tuned())
	sim.reset(1, "aarav", "kavya")
	sim.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS + Vector2(-2.0, 0.0)
	# Press fake grab right next to rumal -> must animate fake_grab_ticks WITHOUT picking up or triggering miss cooldown
	sim.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, false, true), MatchTypes.PlayerIntent.new())
	var ok: bool = (
		sim.carrier_side == MatchTypes.Side.NONE
		and sim.miss_cooldown_ticks[MatchTypes.Side.LEFT] == 0
		and sim.fake_grab_ticks[MatchTypes.Side.LEFT] == GameConfig.FAKE_GRAB_ANIM_TICKS
	)
	_assert(ok, "Phase 2 Fake grab is visual-only (no pickup or cooldown)")


func _test_equal_physics_phase2_tuned() -> void:
	var sim := RoundSimulation.new(GameConfig.make_phase2_tuned())
	sim.reset(1, "aarav", "kavya")
	for i in range(120):
		sim.step(MatchTypes.PlayerIntent.new(Vector2.RIGHT, false), MatchTypes.PlayerIntent.new(Vector2.LEFT, false))
	var d_left: float = sim.positions[MatchTypes.Side.LEFT].distance_to(GameConfig.RUMAL_START_POS)
	var d_right: float = sim.positions[MatchTypes.Side.RIGHT].distance_to(GameConfig.RUMAL_START_POS)
	_assert(absf(d_left - d_right) < 0.001, "Phase 2 Both runners physically equal", "(left=%.4f, right=%.4f)" % [d_left, d_right])


func _test_rd05_replay_json_roundtrip() -> void:
	var tuning := GameConfig.make_phase2_tuned()
	var ctrl := MatchController.new(tuning)
	var bot_a := BotFSM.new(MatchTypes.BotDifficulty.MEDIUM, 4242)
	var bot_b := BotFSM.new(MatchTypes.BotDifficulty.MEDIUM, 8484)
	ctrl.start_new_match(MatchTypes.BotDifficulty.MEDIUM, MatchTypes.Side.LEFT, "rd05_test")
	var safety: int = 0
	while ctrl.round_results.is_empty() and safety < 3000:
		var snap := ctrl.simulation.get_snapshot()
		var sa := ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
		var sb := MatchTypes.opposite_side(sa)
		ctrl.step(bot_a.get_intent(snap, sa), bot_b.get_intent(snap, sb))
		safety += 1

	var json_str: String = JSON.stringify(ctrl.replay_log.to_dict())
	var parsed = JSON.parse_string(json_str)
	var restored := ReplayLog.from_dict(parsed)
	var verify_res: Dictionary = restored.verify(tuning)
	_assert(bool(verify_res.get("ok", false)), "RD-05 Replay JSON round-trip exact verification", str(verify_res))


func _test_bot_soak_phase2_tuned_200_matches() -> void:
	var tuning := GameConfig.make_phase2_tuned()
	var completed: int = 0
	var escapes: int = 0
	var tags: int = 0
	var timeouts: int = 0

	for m in range(200):
		var diff: int = m % 3
		var ctrl := MatchController.new(tuning)
		ctrl.record_replays = false
		var bot_a := BotFSM.new(diff, 10000 + m)
		var bot_b := BotFSM.new(diff, 20000 + m)
		bot_a.set_grab_radius(tuning.grab_radius)
		bot_b.set_grab_radius(tuning.grab_radius)
		ctrl.start_new_match(diff, MatchTypes.Side.LEFT if (m % 2 == 0) else MatchTypes.Side.RIGHT, "soak_%d" % m)
		var last_round: int = 0
		var safety: int = 0
		while ctrl.phase != MatchTypes.MatchPhase.MATCH_RESULT and safety < 15000:
			if ctrl.round_number != last_round:
				last_round = ctrl.round_number
				bot_a.reset()
				bot_b.reset()
			var snap := ctrl.simulation.get_snapshot()
			var sa := ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
			var sb := MatchTypes.opposite_side(sa)
			ctrl.step(bot_a.get_intent(snap, sa), bot_b.get_intent(snap, sb))
			safety += 1

		if ctrl.phase == MatchTypes.MatchPhase.MATCH_RESULT:
			completed += 1
			for r in ctrl.round_results:
				if r.reason == MatchTypes.RoundReason.ESCAPE:
					escapes += 1
				elif r.reason == MatchTypes.RoundReason.TAG:
					tags += 1
				elif r.reason == MatchTypes.RoundReason.TIMEOUT:
					timeouts += 1

	var total_r: int = maxi(1, escapes + tags + timeouts)
	print("   [Phase 2 Tuned Soak] Matches: %d/200 | Escapes: %d (%.1f%%) | Tags: %d (%.1f%%) | Timeouts: %d" % [
		completed, escapes, (float(escapes) / float(total_r)) * 100.0, tags, (float(tags) / float(total_r)) * 100.0, timeouts
	])
	_assert(completed == 200, "RD-07 Phase 2 Bot soak: 200 seeded matches completed")
