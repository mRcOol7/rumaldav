class_name MatchController
extends RefCounted

## Orchestrates a full multi-round Rumal Daav match (first to 3, max 7 rounds).
## Manages alternating starting sides, stable participant IDs, and optional RD-05 replay logging.

signal phase_changed(new_phase: int)
signal round_started(round_number: int, side_a: int)
signal round_ended(result: MatchTypes.RoundResult, score_a: int, score_b: int)
signal match_ended(summary: MatchTypes.MatchSummary)
signal pause_changed(is_paused: bool)

const PARTICIPANT_A_ID: String = "aarav"  # Blue (Human)
const PARTICIPANT_B_ID: String = "kavya"  # Gold (Bot)

var tuning: GameConfig.TuningConfig = GameConfig.make_phase2_tuned()
var simulation: RoundSimulation
var replay_log: ReplayLog = ReplayLog.new()
var record_replays: bool = true

var points_to_win := GameConfig.POINTS_TO_WIN
var round_limit := GameConfig.MAX_ROUNDS
var match_id: String = ""
var difficulty: int = MatchTypes.BotDifficulty.MEDIUM
var starting_side_a: int = MatchTypes.Side.LEFT

var phase: int = MatchTypes.MatchPhase.READY
var is_paused: bool = false
var round_number: int = 0
var score_a: int = 0
var score_b: int = 0
var countdown_ticks_remaining: int = 0
var freeze_ticks_remaining: int = 0
var paused_return_phase: int = MatchTypes.MatchPhase.CONTEST

var round_results: Array[MatchTypes.RoundResult] = []
var recorded_round_numbers: Dictionary = {}
var last_summary: MatchTypes.MatchSummary = null


func _init(p_tuning: GameConfig.TuningConfig = null) -> void:
	if p_tuning != null:
		tuning = p_tuning.clone()
	simulation = RoundSimulation.new(tuning)


func set_tuning(p_tuning: GameConfig.TuningConfig) -> void:
	if p_tuning != null:
		tuning = p_tuning.clone()
		simulation.set_tuning(tuning)


func start_new_match(p_difficulty: int = MatchTypes.BotDifficulty.MEDIUM, p_starting_side_a: int = MatchTypes.Side.LEFT, p_match_id: String = "") -> void:
	difficulty = p_difficulty
	starting_side_a = p_starting_side_a
	match_id = p_match_id if not p_match_id.is_empty() else _generate_match_id()
	is_paused = false
	round_number = 0
	score_a = 0
	score_b = 0
	round_results.clear()
	recorded_round_numbers.clear()
	last_summary = null
	_begin_next_round()


func rematch() -> void:
	start_new_match(difficulty, starting_side_a)


func restart_current_round() -> void:
	is_paused = false
	countdown_ticks_remaining = GameConfig.COUNTDOWN_TICKS if round_number == 1 else GameConfig.SUBSEQUENT_COUNTDOWN_TICKS
	var side_a: int = get_side_for_participant(PARTICIPANT_A_ID)
	var left_id: String = PARTICIPANT_A_ID if side_a == MatchTypes.Side.LEFT else PARTICIPANT_B_ID
	var right_id: String = PARTICIPANT_B_ID if side_a == MatchTypes.Side.LEFT else PARTICIPANT_A_ID
	simulation.reset(round_number, left_id, right_id)
	if record_replays:
		replay_log.reset(round_number, left_id, right_id, tuning.preset_name, 0, simulation.round_ticks)
	_set_phase(MatchTypes.MatchPhase.COUNTDOWN)
	round_started.emit(round_number, side_a)


func set_paused(paused: bool) -> void:
	if is_paused == paused:
		return
	if phase == MatchTypes.MatchPhase.MATCH_RESULT:
		return

	if paused:
		is_paused = true
		paused_return_phase = phase
		pause_changed.emit(true)
	else:
		is_paused = false
		pause_changed.emit(false)
		if paused_return_phase == MatchTypes.MatchPhase.CONTEST or paused_return_phase == MatchTypes.MatchPhase.CARRY:
			countdown_ticks_remaining = GameConfig.RESUME_COUNTDOWN_TICKS
			_set_phase(MatchTypes.MatchPhase.COUNTDOWN)
		else:
			_set_phase(paused_return_phase)


func get_side_for_participant(participant_id: String) -> int:
	var swap: bool = ((round_number - 1) % 2) == 1
	var side_a: int = MatchTypes.opposite_side(starting_side_a) if swap else starting_side_a
	if participant_id == PARTICIPANT_A_ID:
		return side_a
	return MatchTypes.opposite_side(side_a)


func get_participant_for_side(side: int) -> String:
	if side == get_side_for_participant(PARTICIPANT_A_ID):
		return PARTICIPANT_A_ID
	return PARTICIPANT_B_ID


func step(intent_a: MatchTypes.PlayerIntent, intent_b: MatchTypes.PlayerIntent) -> void:
	if is_paused:
		return

	match phase:
		MatchTypes.MatchPhase.COUNTDOWN:
			countdown_ticks_remaining -= 1
			if countdown_ticks_remaining <= 0:
				var next_phase: int = (
					MatchTypes.MatchPhase.CARRY
					if simulation.carrier_side != MatchTypes.Side.NONE
					else MatchTypes.MatchPhase.CONTEST
				)
				_set_phase(next_phase)

		MatchTypes.MatchPhase.CONTEST, MatchTypes.MatchPhase.CARRY:
			var side_a: int = get_side_for_participant(PARTICIPANT_A_ID)
			var left_intent: MatchTypes.PlayerIntent = intent_a if side_a == MatchTypes.Side.LEFT else intent_b
			var right_intent: MatchTypes.PlayerIntent = intent_b if side_a == MatchTypes.Side.LEFT else intent_a

			if record_replays:
				replay_log.record_tick(left_intent, right_intent)

			var prev_carrier: int = simulation.carrier_side
			var result: MatchTypes.RoundResult = simulation.step(left_intent, right_intent)

			if prev_carrier == MatchTypes.Side.NONE and simulation.carrier_side != MatchTypes.Side.NONE and result == null:
				_set_phase(MatchTypes.MatchPhase.CARRY)

			if result != null:
				if record_replays:
					replay_log.finalize(result)
				_record_round_result(result)

		MatchTypes.MatchPhase.ROUND_RESULT:
			freeze_ticks_remaining -= 1
			if freeze_ticks_remaining <= 0:
				if _is_match_over():
					_finish_match()
				else:
					_begin_next_round()

		_:
			pass


func _begin_next_round() -> void:
	round_number += 1
	var side_a: int = get_side_for_participant(PARTICIPANT_A_ID)
	var left_id: String = PARTICIPANT_A_ID if side_a == MatchTypes.Side.LEFT else PARTICIPANT_B_ID
	var right_id: String = PARTICIPANT_B_ID if side_a == MatchTypes.Side.LEFT else PARTICIPANT_A_ID
	simulation.reset(round_number, left_id, right_id)
	if record_replays:
		replay_log.reset(round_number, left_id, right_id, tuning.preset_name, 0, simulation.round_ticks)
	countdown_ticks_remaining = GameConfig.COUNTDOWN_TICKS if round_number == 1 else GameConfig.SUBSEQUENT_COUNTDOWN_TICKS
	_set_phase(MatchTypes.MatchPhase.COUNTDOWN)
	round_started.emit(round_number, side_a)


func _record_round_result(result: MatchTypes.RoundResult) -> void:
	if recorded_round_numbers.has(result.round_number):
		return
	recorded_round_numbers[result.round_number] = true
	round_results.append(result)

	if result.winning_participant_id == PARTICIPANT_A_ID:
		score_a += 1
	elif result.winning_participant_id == PARTICIPANT_B_ID:
		score_b += 1

	freeze_ticks_remaining = GameConfig.ROUND_RESULT_FREEZE_TICKS
	_set_phase(MatchTypes.MatchPhase.ROUND_RESULT)
	round_ended.emit(result, score_a, score_b)


func _is_match_over() -> bool:
	if score_a >= points_to_win or score_b >= points_to_win:
		return true
	if round_number >= round_limit:
		return true
	return false


func _finish_match() -> void:
	var summary := MatchTypes.MatchSummary.new()
	summary.match_id = match_id
	summary.rules_version = GameConfig.RULES_VERSION
	summary.difficulty = MatchTypes.difficulty_name(difficulty)
	summary.participant_a_id = PARTICIPANT_A_ID
	summary.participant_b_id = PARTICIPANT_B_ID
	summary.starting_side_a = starting_side_a
	summary.score_a = score_a
	summary.score_b = score_b
	summary.round_results = round_results.duplicate()

	if score_a > score_b:
		summary.winner_participant_id = PARTICIPANT_A_ID
	elif score_b > score_a:
		summary.winner_participant_id = PARTICIPANT_B_ID
	else:
		summary.winner_participant_id = ""

	last_summary = summary
	_set_phase(MatchTypes.MatchPhase.MATCH_RESULT)
	match_ended.emit(summary)


func _set_phase(new_phase: int) -> void:
	phase = new_phase
	phase_changed.emit(new_phase)


func _generate_match_id() -> String:
	return "match_%d_%d" % [Time.get_unix_time_from_system(), randi() % 1000000]
