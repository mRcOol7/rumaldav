class_name MatchTypes
extends RefCounted

## Shared data contracts for Rumal Daav simulation, rendering, bots and future multiplayer.
## Mirrors Section 6 "Core contracts" in Rumal_Daav_SDLC_Roadmap.md.

enum Side {
	LEFT = 0,
	RIGHT = 1,
	NONE = -1,
}

enum RoundReason {
	NONE = 0,
	ESCAPE = 1,
	TAG = 2,
	TIMEOUT = 3,
}

enum MatchPhase {
	READY = 0,
	COUNTDOWN = 1,
	CONTEST = 2,
	CARRY = 3,
	ROUND_RESULT = 4,
	MATCH_RESULT = 5,
}

enum BotDifficulty {
	EASY = 0,
	MEDIUM = 1,
	HARD = 2,
}


static func opposite_side(side: int) -> int:
	if side == Side.LEFT:
		return Side.RIGHT
	if side == Side.RIGHT:
		return Side.LEFT
	return Side.NONE


static func side_name(side: int) -> String:
	match side:
		Side.LEFT:
			return "LEFT"
		Side.RIGHT:
			return "RIGHT"
		_:
			return "NONE"


static func reason_name(reason: int) -> String:
	match reason:
		RoundReason.ESCAPE:
			return "ESCAPE"
		RoundReason.TAG:
			return "TAG"
		RoundReason.TIMEOUT:
			return "TIMEOUT"
		_:
			return "NONE"


static func difficulty_name(diff: int) -> String:
	match diff:
		BotDifficulty.EASY:
			return "Easy"
		BotDifficulty.MEDIUM:
			return "Medium"
		BotDifficulty.HARD:
			return "Hard"
		_:
			return "Medium"


## Per-tick player intent. Shared contract for keyboard, touch, bot and future network input.
class PlayerIntent:
	extends RefCounted

	var direction: Vector2 = Vector2.ZERO
	var grab_pressed: bool = false
	var fake_grab_pressed: bool = false  # Visual-only lunge/feint, never alters possession

	func _init(dir: Vector2 = Vector2.ZERO, grab: bool = false, fake_grab: bool = false) -> void:
		if dir.length_squared() > 1.0:
			direction = dir.normalized()
		else:
			direction = dir
		grab_pressed = grab
		fake_grab_pressed = fake_grab

	func duplicate_intent() -> PlayerIntent:
		return PlayerIntent.new(direction, grab_pressed, fake_grab_pressed)

	func to_compact_array() -> Array:
		return [snappedf(direction.x, 0.001), snappedf(direction.y, 0.001), 1 if grab_pressed else 0, 1 if fake_grab_pressed else 0]

	static func from_compact_array(arr: Array) -> PlayerIntent:
		if arr.size() < 3:
			return PlayerIntent.new()
		var fg: bool = (int(arr[3]) != 0) if arr.size() >= 4 else false
		return PlayerIntent.new(Vector2(float(arr[0]), float(arr[1])), int(arr[2]) != 0, fg)


## Immutable result emitted exactly once when a round finishes.
class RoundResult:
	extends RefCounted

	var round_number: int = 0
	var winning_side: int = Side.NONE
	var winning_participant_id: String = ""
	var reason: int = RoundReason.NONE
	var simulation_tick: int = 0

	func to_dict() -> Dictionary:
		return {
			"roundNumber": round_number,
			"winningSide": MatchTypes.side_name(winning_side),
			"winningParticipantId": winning_participant_id,
			"reason": MatchTypes.reason_name(reason),
			"simulationTick": simulation_tick,
		}


## Summary of a completed match, ready for local JSON persistence (RD-08).
class MatchSummary:
	extends RefCounted

	var match_id: String = ""
	var rules_version: int = GameConfig.RULES_VERSION
	var difficulty: String = "Medium"
	var score_a: int = 0
	var score_b: int = 0
	var participant_a_id: String = "aarav"
	var participant_b_id: String = "kavya"
	var starting_side_a: int = Side.LEFT
	var winner_participant_id: String = ""
	var round_results: Array[RoundResult] = []

	func to_dict() -> Dictionary:
		var rounds_arr: Array[Dictionary] = []
		for r in round_results:
			rounds_arr.append(r.to_dict())
		return {
			"matchId": match_id,
			"rulesVersion": rules_version,
			"difficulty": difficulty,
			"participantAId": participant_a_id,
			"participantBId": participant_b_id,
			"startingSideA": MatchTypes.side_name(starting_side_a),
			"scoreA": score_a,
			"scoreB": score_b,
			"winnerParticipantId": winner_participant_id,
			"roundResults": rounds_arr,
		}


## Read-only snapshot of one runner for rendering or delayed bot observation.
class RunnerSnapshot:
	extends RefCounted

	var side: int = Side.LEFT
	var participant_id: String = ""
	var position: Vector2 = Vector2.ZERO
	var velocity: Vector2 = Vector2.ZERO
	var is_carrier: bool = false
	var miss_cooldown_ticks: int = 0
	var in_grab_range: bool = false
	var fake_grab_ticks: int = 0

	func clone() -> RunnerSnapshot:
		var s := RunnerSnapshot.new()
		s.side = side
		s.participant_id = participant_id
		s.position = position
		s.velocity = velocity
		s.is_carrier = is_carrier
		s.miss_cooldown_ticks = miss_cooldown_ticks
		s.in_grab_range = in_grab_range
		s.fake_grab_ticks = fake_grab_ticks
		return s


## Complete read-only snapshot of the current simulation state.
class SimulationSnapshot:
	extends RefCounted

	var tick: int = 0
	var ticks_remaining: int = GameConfig.ROUND_MAX_TICKS
	var phase: int = MatchPhase.CONTEST
	var carrier_side: int = Side.NONE
	var pickup_tick: int = -1
	var grace_remaining_ticks: int = 0
	var tag_eligible: bool = false
	var rumal_position: Vector2 = GameConfig.RUMAL_START_POS
	var runners: Array[RunnerSnapshot] = []
	var round_finished: bool = false
	var last_result: RoundResult = null

	func get_runner(side: int) -> RunnerSnapshot:
		for r in runners:
			if r.side == side:
				return r
		return null

	func clone() -> SimulationSnapshot:
		var s := SimulationSnapshot.new()
		s.tick = tick
		s.ticks_remaining = ticks_remaining
		s.phase = phase
		s.carrier_side = carrier_side
		s.pickup_tick = pickup_tick
		s.grace_remaining_ticks = grace_remaining_ticks
		s.tag_eligible = tag_eligible
		s.rumal_position = rumal_position
		s.round_finished = round_finished
		s.last_result = last_result
		for r in runners:
			s.runners.append(r.clone())
		return s
