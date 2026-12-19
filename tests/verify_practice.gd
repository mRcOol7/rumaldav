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
