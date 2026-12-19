extends SceneTree

## Phase 3.2 Scripted Player Strategy Benchmark (720 reproducible matches).
## Tests 6 scripted human strategies across Easy / Medium / Hard against the adaptive BotFSM:
##   0: Always wait           3: Frequently fake grab
##   1: Always grab immediate 4: Approach and retreat
##   2: Always chase          5: Stand completely still

const MATCHES_PER_CELL: int = 40
const STRATEGIES: Array[String] = [
	"Always wait",
	"Always grab immediately",
	"Always chase",
	"Frequently fake grab",
	"Approach and retreat",
	"Stand completely still",
]


func _init() -> void:
	print("=== Rumal Daav 6-Strategy Bot Benchmark (720 Matches) ===")
	var tuning := GameConfig.make_phase2_tuned()
	for s_idx in range(STRATEGIES.size()):
		print("")
		print("STRATEGY: %s" % STRATEGIES[s_idx])
		for diff in [MatchTypes.BotDifficulty.EASY, MatchTypes.BotDifficulty.MEDIUM, MatchTypes.BotDifficulty.HARD]:
			var res := _run_cell(tuning, s_idx, diff)
			var total_m: float = float(maxi(1, res["matches"]))
			var total_r: float = float(maxi(1, res["rounds"]))
			var total_p: float = float(maxi(1, res["first_h"] + res["first_b"]))
			var avg_pickup_s: float = (float(res["pickup_ticks"]) / total_p) * GameConfig.FIXED_DT
			print("  [%s] HumanWin: %.1f%% | CPUWin: %.1f%% | Draw: %.1f%% | 1stPick H/C: %.1f%%/%.1f%% | AvgPick: %.2fs | Esc: %d | Tag: %d | TO: %.1f%%" % [
				MatchTypes.difficulty_name(diff),
				(float(res["h_match_wins"]) / total_m) * 100.0,
				(float(res["b_match_wins"]) / total_m) * 100.0,
				(float(res["match_draws"]) / total_m) * 100.0,
				(float(res["first_h"]) / total_p) * 100.0,
				(float(res["first_b"]) / total_p) * 100.0,
				avg_pickup_s,
				res["escapes"],
				res["tags"],
				(float(res["timeouts"]) / total_r) * 100.0,
			])
	print("")
	print("=== Benchmark Complete ===")
	quit(0)


func _scripted_intent(strategy: int, snap: MatchTypes.SimulationSnapshot, my_side: int) -> MatchTypes.PlayerIntent:
	var me: MatchTypes.RunnerSnapshot = snap.get_runner(my_side)
	var opp_side: int = MatchTypes.opposite_side(my_side)
	var opp: MatchTypes.RunnerSnapshot = snap.get_runner(opp_side)
	if me == null or opp == null:
		return MatchTypes.PlayerIntent.new()

	var home_x: float = GameConfig.LEFT_HOME_X if my_side == MatchTypes.Side.LEFT else GameConfig.RIGHT_HOME_X
	var out_x: float = -1.0 if my_side == MatchTypes.Side.LEFT else 1.0
	var to_rumal: Vector2 = snap.rumal_position - me.position
	var dist_rumal: float = to_rumal.length()

	# If carrying, always sprint straight home
	if snap.carrier_side == my_side:
		return MatchTypes.PlayerIntent.new(Vector2(home_x - me.position.x, 0.0).normalized(), false, false)

	match strategy:
		0: # Always wait (waits 2.5s then rushes)
			if snap.carrier_side == opp_side:
				return MatchTypes.PlayerIntent.new((opp.position - me.position).normalized(), false, false)
			if snap.tick < 150:
				return MatchTypes.PlayerIntent.new(Vector2.ZERO, false, false)
			return MatchTypes.PlayerIntent.new(to_rumal.normalized(), dist_rumal <= GameConfig.GRAB_RADIUS, false)

		1: # Always grab immediately
			if snap.carrier_side == opp_side:
				return MatchTypes.PlayerIntent.new((opp.position - me.position).normalized(), false, false)
			return MatchTypes.PlayerIntent.new(to_rumal.normalized(), dist_rumal <= GameConfig.GRAB_RADIUS, false)

		2: # Always chase (never grabs; waits for CPU to take cloth then chases)
			if snap.carrier_side == opp_side:
				return MatchTypes.PlayerIntent.new((opp.position - me.position).normalized(), false, false)
			var hold_pt := Vector2(snap.rumal_position.x + out_x * 9.0, snap.rumal_position.y)
			var d := hold_pt - me.position
			return MatchTypes.PlayerIntent.new(d.normalized() if d.length() > 1.0 else Vector2.ZERO, false, false)

		3: # Frequently fake grab
			if snap.carrier_side == opp_side:
				return MatchTypes.PlayerIntent.new((opp.position - me.position).normalized(), false, false)
			var do_fake: bool = (dist_rumal < 11.0 and snap.tick % 32 == 0)
			var do_grab: bool = (dist_rumal <= GameConfig.GRAB_RADIUS and snap.tick > 160)
			return MatchTypes.PlayerIntent.new(to_rumal.normalized(), do_grab, do_fake)

		4: # Approach and retreat
			if snap.carrier_side == opp_side:
				return MatchTypes.PlayerIntent.new((opp.position - me.position).normalized(), false, false)
			var phase: int = (snap.tick / 35) % 2
			if phase == 0 or snap.tick > 210:
				return MatchTypes.PlayerIntent.new(to_rumal.normalized(), dist_rumal <= GameConfig.GRAB_RADIUS, false)
			return MatchTypes.PlayerIntent.new(Vector2(out_x, 0.0), false, false)

		5: # Stand completely still
			return MatchTypes.PlayerIntent.new(Vector2.ZERO, false, false)

		_:
			return MatchTypes.PlayerIntent.new()


func _run_cell(tuning: GameConfig.TuningConfig, strategy: int, diff: int) -> Dictionary:
	var h_wins: int = 0
	var b_wins: int = 0
	var draws: int = 0
	var first_h: int = 0
	var first_b: int = 0
	var pickup_ticks: int = 0
	var escapes: int = 0
	var tags: int = 0
	var timeouts: int = 0
	var rounds: int = 0

	for m in range(MATCHES_PER_CELL):
		var ctrl := MatchController.new(tuning)
		ctrl.record_replays = false
		var bot := BotFSM.new(diff, 70000 + strategy * 500 + diff * 100 + m)
		bot.set_grab_radius(tuning.grab_radius)
		ctrl.start_new_match(diff, MatchTypes.Side.LEFT if (m % 2 == 0) else MatchTypes.Side.RIGHT, "strat_%d_%d" % [strategy, m])

		var last_round: int = 0
		var picked_this_round: bool = false
		var human_picked_first: bool = false
		var safety: int = 0

		while ctrl.phase != MatchTypes.MatchPhase.MATCH_RESULT and safety < 18000:
			if ctrl.round_number != last_round:
				if last_round > 0:
					var lr: MatchTypes.RoundResult = ctrl.round_results[ctrl.round_results.size() - 1]
					var h_esc: bool = (lr.winning_participant_id == MatchController.PARTICIPANT_A_ID and lr.reason == MatchTypes.RoundReason.ESCAPE)
					bot.notify_round_outcome(human_picked_first, h_esc, strategy == 3)
				last_round = ctrl.round_number
				picked_this_round = false
				human_picked_first = false
				bot.reset()

			var snap := ctrl.simulation.get_snapshot()
			var sa := ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
			var sb := MatchTypes.opposite_side(sa)

			if not picked_this_round and snap.carrier_side != MatchTypes.Side.NONE:
				picked_this_round = true
				pickup_ticks += snap.tick
				if snap.carrier_side == sa:
					first_h += 1
					human_picked_first = true
				else:
					first_b += 1

			var ih := _scripted_intent(strategy, snap, sa)
			var ib := bot.get_intent(snap, sb)
			ctrl.step(ih, ib)
			safety += 1

		if ctrl.last_summary != null:
			if ctrl.last_summary.winner_participant_id == MatchController.PARTICIPANT_A_ID:
				h_wins += 1
			elif ctrl.last_summary.winner_participant_id == MatchController.PARTICIPANT_B_ID:
				b_wins += 1
			else:
				draws += 1

		for r in ctrl.round_results:
			rounds += 1
			if r.reason == MatchTypes.RoundReason.ESCAPE:
				escapes += 1
			elif r.reason == MatchTypes.RoundReason.TAG:
				tags += 1
			else:
				timeouts += 1

	return {
		"matches": MATCHES_PER_CELL,
		"rounds": rounds,
		"h_match_wins": h_wins,
		"b_match_wins": b_wins,
		"match_draws": draws,
		"first_h": first_h,
		"first_b": first_b,
		"pickup_ticks": pickup_ticks,
		"escapes": escapes,
		"tags": tags,
		"timeouts": timeouts,
	}
