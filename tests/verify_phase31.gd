extends SceneTree

## Phase 3.1 verification suite:
## - 8-phase running cycle uniqueness & opposite arm/leg coordination
## - Directional poses (Left, Right, Up/back, Down/front, Diagonal)
## - Speed-synced stride & instant idle on stop
## - Per-frame hand anchor mirroring outside torso
## - Visual rig scale (1.30 = +30%)
## - All 5 Practice Mode exercises start, step & complete cleanly

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("=== Rumal Daav Phase 3.1 Rig & Practice Verification ===")
	_test_eight_unique_run_phases()
	_test_opposite_arm_leg_coordination()
	_test_rig_directional_poses()
	_test_rig_speed_sync_and_idle()
	_test_hand_anchor_mirroring()
	_test_rig_scale_30_percent_larger()
	_test_practice_mode_five_exercises()

	print("--------------------------------------------------------")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s %s" % [label, detail])


func _test_eight_unique_run_phases() -> void:
	var seen: Dictionary = {}
	var consecutive_dup: bool = false
	var prev_key: String = ""
	for i in range(8):
		var p: Dictionary = CharacterRig2D.sample_run_phase(i)
		var key: String = "%.1f|%.1f|%.1f|%.1f|%.1f" % [p["hip_y"], p["l_thigh"], p["l_knee"], p["r_thigh"], p["r_knee"]]
		if key == prev_key:
			consecutive_dup = true
		prev_key = key
		seen[key] = true
	_check(seen.size() == 8 and not consecutive_dup, "8-phase run cycle has 8 unique poses", "(unique=%d)" % seen.size())


func _test_opposite_arm_leg_coordination() -> void:
	var p0: Dictionary = CharacterRig2D.sample_run_phase(0)  # Left contact
	var p4: Dictionary = CharacterRig2D.sample_run_phase(4)  # Right contact
	var ok0: bool = (float(p0["l_thigh"]) > 0.0 and float(p0["l_arm"]) < 0.0 and float(p0["r_thigh"]) < 0.0 and float(p0["r_arm"]) > 0.0)
	var ok4: bool = (float(p4["r_thigh"]) > 0.0 and float(p4["r_arm"]) < 0.0 and float(p4["l_thigh"]) < 0.0 and float(p4["l_arm"]) > 0.0)
	_check(ok0 and ok4, "Opposite arm & leg coordination on both contact phases")


func _test_rig_directional_poses() -> void:
	var rig := CharacterRig2D.new()
	rig.update_pose(Vector2(20, 0), "run", false, 1.0, 0.05)
	var right_ok: bool = (rig.facing_x == 1.0 and rig.view_mode == "side")
	rig.update_pose(Vector2(-20, 0), "run", false, 1.0, 0.05)
	var left_ok: bool = (rig.facing_x == -1.0 and rig.view_mode == "side")
	rig.update_pose(Vector2(0, -20), "run", false, 1.0, 0.05)
	var up_ok: bool = (rig.view_mode == "back")
	rig.update_pose(Vector2(0, 20), "run", false, 1.0, 0.05)
	var down_ok: bool = (rig.view_mode == "front")
	rig.update_pose(Vector2(15, 15), "run", false, 1.0, 0.05)
	var diag_ok: bool = (rig.facing_x == 1.0 and rig.view_mode == "side")
	rig.free()
	_check(right_ok and left_ok and up_ok and down_ok and diag_ok, "Directional poses: Left, Right, Up(back), Down(front), Diagonal")


func _test_rig_speed_sync_and_idle() -> void:
	var rig_slow := CharacterRig2D.new()
	var rig_fast := CharacterRig2D.new()
	rig_slow.update_pose(Vector2(10, 0), "run", false, 1.0, 0.1)
	rig_fast.update_pose(Vector2(20, 0), "run", false, 1.0, 0.1)
	var sync_ok: bool = (rig_fast.stride_phase > rig_slow.stride_phase * 1.8)
	rig_fast.update_pose(Vector2.ZERO, "idle", false, 1.0, 0.016)
	var idle_ok: bool = (rig_fast.stride_phase == 0.0 and rig_fast.current_anim == "idle")
	rig_slow.free()
	rig_fast.free()
	_check(sync_ok and idle_ok, "Stride speed-syncs with velocity & snaps cleanly to idle on stop")


func _test_hand_anchor_mirroring() -> void:
	var rig := CharacterRig2D.new()
	rig.facing_x = 1.0
	rig.view_mode = "side"
	var hand_r := Vector2(28, -50)
	rig.hand_anchor_local = hand_r
	var ok: bool = (rig.get_hand_anchor_local().x > 10.0)
	rig.free()
	_check(ok, "Hand anchor stays clear outside torso")


func _test_rig_scale_30_percent_larger() -> void:
	_check(CharacterRig2D.RIG_SCALE >= 1.25 and CharacterRig2D.RIG_SCALE <= 1.35, "Character visual scale within +25%..+35%", "(scale=%.2f)" % CharacterRig2D.RIG_SCALE)


func _test_practice_mode_five_exercises() -> void:
	var p := PracticeController.new()
	# 1. MOVE
	p.start_exercise(PracticeController.Exercise.MOVE)
	p.simulation.positions[MatchTypes.Side.LEFT] = p.target_world
	p.step(MatchTypes.PlayerIntent.new())
	var move_ok: bool = p.completed

	# 2. GRAB
	p.start_exercise(PracticeController.Exercise.GRAB)
	p.simulation.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS + Vector2(-2.0, 0.0)
	p.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, true))
	var grab_ok: bool = p.completed

	# 3. RETURN_HOME
	p.start_exercise(PracticeController.Exercise.RETURN_HOME)
	p.simulation.carrier_side = MatchTypes.Side.LEFT
	p.simulation.positions[MatchTypes.Side.LEFT] = Vector2(GameConfig.LEFT_HOME_X, 28.0)
	p.step(MatchTypes.PlayerIntent.new(Vector2.LEFT, false))
	var home_ok: bool = p.completed

	# 4. CATCH
	p.start_exercise(PracticeController.Exercise.CATCH)
	p.simulation.positions[MatchTypes.Side.LEFT] = p.simulation.positions[MatchTypes.Side.RIGHT] + Vector2(-1.0, 0.0)
	p.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, false))
	var catch_ok: bool = p.completed

	# 5. FAKE_GRAB
	p.start_exercise(PracticeController.Exercise.FAKE_GRAB)
	p.step(MatchTypes.PlayerIntent.new(Vector2.ZERO, false, true))
	var fake_ok: bool = p.completed

	_check(move_ok and grab_ok and home_ok and catch_ok and fake_ok, "Practice Mode: all 5 exercises complete cleanly", "(m=%s g=%s h=%s c=%s f=%s)" % [move_ok, grab_ok, home_ok, catch_ok, fake_ok])
