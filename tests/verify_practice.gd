extends SceneTree

## Verifies Practice Mode (all 5 exercises) cleanly after unifying to ChatGPT v2 sprites.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("=== Rumal Daav Practice Mode Verification ===")
	var p := PracticeController.new()

	p.start_exercise(PracticeController.Exercise.MOVE)
	p.simulation.positions[MatchTypes.Side.LEFT] = p.target_world
	p.step(MatchTypes.PlayerIntent.new())
	_check(p.completed, "Practice 1/5 MOVE completes")

	p.start_exercise(PracticeController.Exercise.GRAB)
	p.simulation.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS + Vector2(-2.0, 0.0)
	p.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, true))
	_check(p.completed, "Practice 2/5 GRAB completes")

	p.start_exercise(PracticeController.Exercise.RETURN_HOME)
	p.simulation.carrier_side = MatchTypes.Side.LEFT
	p.simulation.positions[MatchTypes.Side.LEFT] = Vector2(GameConfig.LEFT_HOME_X, 28.0)
	p.step(MatchTypes.PlayerIntent.new(Vector2.LEFT, false))
	_check(p.completed, "Practice 3/5 RETURN HOME completes")

	p.start_exercise(PracticeController.Exercise.CATCH)
	p.simulation.positions[MatchTypes.Side.LEFT] = p.simulation.positions[MatchTypes.Side.RIGHT] + Vector2(-1.0, 0.0)
	p.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, false))
	_check(p.completed, "Practice 4/5 CATCH completes")

	p.start_exercise(PracticeController.Exercise.FAKE_GRAB)
	p.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, false, true))
	_check(p.completed, "Practice 5/5 FAKE GRAB completes")

	# Verify Practice-only optional auto pickup (default OFF, works when ON)
	p.start_exercise(PracticeController.Exercise.GRAB)
	var default_off: bool = (not p.auto_pickup_enabled)
	p.simulation.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS + Vector2(-2.0, 0.0)
	p.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, false))
	var stayed_manual: bool = (not p.completed)
	p.auto_pickup_enabled = true
	p.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, false))
	_check(default_off and stayed_manual and p.completed, "Practice optional auto-pickup works (default OFF)")

	for drill in range(5):
		p.start_exercise(drill)
		var start: Vector2 = p.simulation.positions[MatchTypes.Side.RIGHT]
		var moved := false
		for tick in range(GameConfig.ROUND_MAX_TICKS + 120):
			p.step(MatchTypes.PlayerIntent.new())
			if start.distance_to(p.simulation.positions[MatchTypes.Side.RIGHT]) > 3.0:
				moved = true
		_check(moved and not p.failed and p.simulation.tick > GameConfig.ROUND_MAX_TICKS,
			"Practice %d: moving opponent and no match timeout" % (drill + 1))

	# Verify Phase 3.3 round transition timings (3s / 1.5s / 1s)
	var ctrl := MatchController.new()
	ctrl.start_new_match(MatchTypes.BotDifficulty.MEDIUM, MatchTypes.Side.LEFT, "timings_test")
	var r1_ok: bool = (ctrl.countdown_ticks_remaining == GameConfig.COUNTDOWN_TICKS)
	ctrl._begin_next_round()
	var r2_ok: bool = (ctrl.countdown_ticks_remaining == GameConfig.SUBSEQUENT_COUNTDOWN_TICKS)
	var res := MatchTypes.RoundResult.new()
	res.round_number = 2
	res.winning_side = MatchTypes.Side.LEFT
	res.winning_participant_id = MatchController.PARTICIPANT_A_ID
	res.reason = MatchTypes.RoundReason.ESCAPE
	res.simulation_tick = 120
	ctrl._record_round_result(res)
	var freeze_ok: bool = (ctrl.freeze_ticks_remaining == GameConfig.ROUND_RESULT_FREEZE_TICKS)
	_check(r1_ok and r2_ok and freeze_ok, "Round transitions: 3.0s first / 1.5s next / 1.0s result")

	# Verify PlaytestStats records all 13 required fields
	var stats := PlaytestStats.new()
	stats.reset("Medium")
	stats.record_tick(true)
	stats.record_tick(false)
	stats.record_first_pickup(true, 110)
	stats.record_missed_grab()
	stats.record_fake_grab()
	stats.record_round_result(res)
	var d: Dictionary = stats.to_dict()
	var keys_ok: bool = (
		d.has("totalRounds") and d.has("humanFirstPickups") and d.has("cpuFirstPickups")
		and d.has("humanEscapes") and d.has("cpuEscapes") and d.has("humanCatches") and d.has("cpuCatches")
		and d.has("missedGrabs") and d.has("fakeGrabs") and d.has("avgPickupSeconds")
		and d.has("activeGameplaySeconds") and d.has("waitingSeconds") and d.has("difficulty")
	)
	_check(keys_ok and int(d["humanFirstPickups"]) == 1 and int(d["humanEscapes"]) == 1, "PlaytestStats exports all 13 local metrics")

	print("---------------------------------------------")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)
