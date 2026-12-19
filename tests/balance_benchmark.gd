extends SceneTree

## Reproducible 1,200-match balance simulation suite for Rumal Daav Phase 2.
## Run with:
##   Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/balance_benchmark.gd

const MATCHES_PER_CONFIG: int = 200


func _init() -> void:
	print("=== Rumal Daav Balance Benchmark (1,200 Matches) ===")
	var configs: Array[Dictionary] = [
		{
			"label": "baseline_v1 (22/19, g18, t3.0, instant, direct)",
			"tuning": GameConfig.make_baseline_v1(),
			"intercept": false,
			"delay_override": -1,
		},
		{
			"label": "speed_diff (23/17.5, g18, t3.0, smooth, intercept)",
			"tuning": _make_tuning("speed_diff", 23.0, 17.5, 4.0, 3.0, 18, true),
			"intercept": true,
			"delay_override": -1,
		},
		{
			"label": "shorter_grace (22/19, g10, t3.0, smooth, intercept)",
			"tuning": _make_tuning("shorter_grace", 22.0, 19.0, 4.0, 3.0, 10, true),
			"intercept": true,
			"delay_override": -1,
		},
		{
			"label": "larger_tag (22/19, g18, t3.8, smooth, intercept)",
			"tuning": _make_tuning("larger_tag", 22.0, 19.0, 4.0, 3.8, 18, true),
			"intercept": true,
			"delay_override": -1,
		},
		{
			"label": "fast_react_intercept (22/19, g18, t3.0, d6, intercept)",
			"tuning": _make_tuning("fast_react", 22.0, 19.0, 4.0, 3.0, 18, true),
			"intercept": true,
			"delay_override": 6,
		},
		{
			"label": "phase2_tuned (23/17.5, g12, t3.4, smooth, intercept)",
			"tuning": GameConfig.make_phase2_tuned(),
			"intercept": true,
			"delay_override": -1,
		},
	]

	var total_matches: int = 0
	for cfg in configs:
		var res := _run_config(cfg["tuning"], cfg["intercept"], cfg["delay_override"])
		total_matches += res["matches"]
		var total_rounds: int = res["escapes"] + res["tags"] + res["timeouts"]
		var esc_pct: float = (float(res["escapes"]) / float(maxi(1, total_rounds))) * 100.0
		var tag_pct: float = (float(res["tags"]) / float(maxi(1, total_rounds))) * 100.0
		var to_pct: float = (float(res["timeouts"]) / float(maxi(1, total_rounds))) * 100.0
		var avg_sec: float = float(res["total_ticks"]) / float(maxi(1, total_rounds)) * GameConfig.FIXED_DT
		print("")
		print("CONFIG: %s" % cfg["label"])
		print("  Matches: %d | Rounds: %d | Avg Round: %.2fs" % [res["matches"], total_rounds, avg_sec])
		print("  Escapes: %d (%.1f%%) | Tags: %d (%.1f%%) | Timeouts: %d (%.1f%%)" % [res["escapes"], esc_pct, res["tags"], tag_pct, res["timeouts"], to_pct])
		print("  Side Wins -> Left: %d | Right: %d | Draws: %d" % [res["left_wins"], res["right_wins"], res["timeouts"]])
		print("  By Difficulty (Esc/Tag): Easy %d/%d | Med %d/%d | Hard %d/%d" % [
			res["diff_esc"][0], res["diff_tag"][0],
			res["diff_esc"][1], res["diff_tag"][1],
			res["diff_esc"][2], res["diff_tag"][2],
		])

	print("")
	print("TOTAL MATCHES SIMULATED: %d" % total_matches)
	quit(0)


func _make_tuning(p_name: String, free_s: float, carry_s: float, grab_r: float, tag_r: float, grace: int, smooth: bool) -> GameConfig.TuningConfig:
	var c := GameConfig.TuningConfig.new()
	c.preset_name = p_name
	c.free_speed = free_s
	c.carrier_speed = carry_s
	c.grab_radius = grab_r
	c.tag_radius = tag_r
	c.pickup_grace_ticks = grace
	c.miss_cooldown_ticks = 21
	c.use_smooth_movement = smooth
	return c


func _run_config(tuning: GameConfig.TuningConfig, use_intercept: bool, delay_override: int) -> Dictionary:
	var escapes: int = 0
	var tags: int = 0
	var timeouts: int = 0
	var left_wins: int = 0
	var right_wins: int = 0
	var total_ticks: int = 0
	var diff_esc: Array[int] = [0, 0, 0]
	var diff_tag: Array[int] = [0, 0, 0]

	for m in range(MATCHES_PER_CONFIG):
		var diff: int = m % 3  # Cycle Easy / Medium / Hard evenly
		var start_side: int = MatchTypes.Side.LEFT if (m % 2 == 0) else MatchTypes.Side.RIGHT

		var ctrl := MatchController.new(tuning)
		ctrl.record_replays = false
		var bot_a := BotFSM.new(diff, 50000 + m * 7)
		var bot_b := BotFSM.new(diff, 90000 + m * 13)
		bot_a.use_intercept = use_intercept
		bot_b.use_intercept = use_intercept
		bot_a.reaction_delay_override = delay_override
		bot_b.reaction_delay_override = delay_override
		bot_a.set_grab_radius(tuning.grab_radius)
		bot_b.set_grab_radius(tuning.grab_radius)

		ctrl.start_new_match(diff, start_side, "bench_%d" % m)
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

		for r in ctrl.round_results:
			total_ticks += r.simulation_tick
			if r.reason == MatchTypes.RoundReason.ESCAPE:
				escapes += 1
				diff_esc[diff] += 1
			elif r.reason == MatchTypes.RoundReason.TAG:
				tags += 1
				diff_tag[diff] += 1
			else:
				timeouts += 1

			if r.winning_side == MatchTypes.Side.LEFT:
				left_wins += 1
			elif r.winning_side == MatchTypes.Side.RIGHT:
				right_wins += 1

	return {
		"matches": MATCHES_PER_CONFIG,
		"escapes": escapes,
		"tags": tags,
		"timeouts": timeouts,
		"left_wins": left_wins,
		"right_wins": right_wins,
		"total_ticks": total_ticks,
		"diff_esc": diff_esc,
		"diff_tag": diff_tag,
	}
