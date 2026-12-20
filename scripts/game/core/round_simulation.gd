class_name RoundSimulation
extends RefCounted

## Pure deterministic 60 Hz simulation for a single Rumal Daav round.
## Zero Node or rendering dependencies — safe for headless unit tests, balance sweeps,
## replays and future host-authoritative networking.

var tuning: GameConfig.TuningConfig = GameConfig.make_phase2_tuned()

var round_number: int = 1
var round_ticks := GameConfig.ROUND_MAX_TICKS
var tick: int = 0
var phase: int = MatchTypes.MatchPhase.CONTEST

var positions: Array[Vector2] = [GameConfig.LEFT_SPAWN, GameConfig.RIGHT_SPAWN]
var velocities: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var miss_cooldown_ticks: Array[int] = [0, 0]
var fake_grab_ticks: Array[int] = [0, 0]
var participant_ids: Array[String] = ["aarav", "kavya"]

var rumal_position: Vector2 = GameConfig.RUMAL_START_POS
var carrier_side: int = MatchTypes.Side.NONE
var pickup_tick: int = -1

var round_finished: bool = false
var last_result: MatchTypes.RoundResult = null


func _init(p_tuning: GameConfig.TuningConfig = null) -> void:
	if p_tuning != null:
		tuning = p_tuning.clone()


func set_tuning(p_tuning: GameConfig.TuningConfig) -> void:
	if p_tuning != null:
		tuning = p_tuning.clone()


func reset(p_round_number: int, left_participant_id: String, right_participant_id: String) -> void:
	round_number = p_round_number
	tick = 0
	phase = MatchTypes.MatchPhase.CONTEST
	positions = [GameConfig.LEFT_SPAWN, GameConfig.RIGHT_SPAWN]
	velocities = [Vector2.ZERO, Vector2.ZERO]
	miss_cooldown_ticks = [0, 0]
	fake_grab_ticks = [0, 0]
	participant_ids = [left_participant_id, right_participant_id]
	rumal_position = GameConfig.RUMAL_START_POS
	carrier_side = MatchTypes.Side.NONE
	pickup_tick = -1
	round_finished = false
	last_result = null


## Advance the round by exactly one fixed simulation tick (1/60 s).
## Returns the RoundResult on the exact tick the round ends, or null otherwise.
func step(left_intent: MatchTypes.PlayerIntent, right_intent: MatchTypes.PlayerIntent, timed: bool = true) -> MatchTypes.RoundResult:
	if round_finished:
		return null

	tick += 1

	var intents: Array[MatchTypes.PlayerIntent] = [
		left_intent if left_intent != null else MatchTypes.PlayerIntent.new(),
		right_intent if right_intent != null else MatchTypes.PlayerIntent.new(),
	]

	# 1. Tick down miss cooldowns & visual fake-grab timers
	for i in range(2):
		if miss_cooldown_ticks[i] > 0:
			miss_cooldown_ticks[i] -= 1
		if fake_grab_ticks[i] > 0:
			fake_grab_ticks[i] -= 1
		if intents[i].fake_grab_pressed and carrier_side != i and fake_grab_ticks[i] == 0:
			fake_grab_ticks[i] = GameConfig.FAKE_GRAB_ANIM_TICKS

	# 2. Move players (equal physics for both sides, normalised diagonal, clamped to field)
	for i in range(2):
		var dir: Vector2 = intents[i].direction
		if dir.length_squared() > 1.0:
			dir = dir.normalized()

		var max_speed: float = tuning.carrier_speed if carrier_side == i else tuning.free_speed
		var target_vel: Vector2 = dir * max_speed
		var vel: Vector2 = velocities[i]

		if tuning.use_smooth_movement:
			if dir.length_squared() < 0.0001:
				# Crisp deceleration so releasing controls stops cleanly without sliding
				vel = vel.move_toward(Vector2.ZERO, tuning.decel * GameConfig.FIXED_DT)
				if vel.length() <= GameConfig.STOP_EPSILON:
					vel = Vector2.ZERO
			else:
				# Faster acceleration when reversing direction for responsive feints
				var is_turning: bool = vel.length_squared() > 1.0 and vel.normalized().dot(dir) < 0.25
				var rate: float = tuning.turn_accel if is_turning else tuning.accel
				vel = vel.move_toward(target_vel, rate * GameConfig.FIXED_DT)
		else:
			# Legacy Phase 1 instant velocity
			vel = target_vel

		velocities[i] = vel
		var next_pos: Vector2 = positions[i] + vel * GameConfig.FIXED_DT
		next_pos.x = clampf(next_pos.x, 0.0, GameConfig.FIELD_WIDTH)
		next_pos.y = clampf(next_pos.y, 0.0, GameConfig.FIELD_HEIGHT)
		positions[i] = next_pos

	# 3. Resolve pickup (only when rumal is free)
	if carrier_side == MatchTypes.Side.NONE:
		_resolve_pickup(intents)
	else:
		rumal_position = positions[carrier_side]

	# 4. Check home crossing (checked BEFORE tag so carrier wins same-tick ties)
	if carrier_side == MatchTypes.Side.LEFT and positions[MatchTypes.Side.LEFT].x <= GameConfig.LEFT_HOME_X:
		return _finish_round(MatchTypes.Side.LEFT, MatchTypes.RoundReason.ESCAPE)
	if carrier_side == MatchTypes.Side.RIGHT and positions[MatchTypes.Side.RIGHT].x >= GameConfig.RIGHT_HOME_X:
		return _finish_round(MatchTypes.Side.RIGHT, MatchTypes.RoundReason.ESCAPE)

	# 5. Check eligible tag (only after pickup grace ticks have elapsed)
	if carrier_side != MatchTypes.Side.NONE and is_tag_eligible():
		var dist: float = positions[MatchTypes.Side.LEFT].distance_to(positions[MatchTypes.Side.RIGHT])
		if dist <= tuning.tag_radius:
			var pursuer: int = MatchTypes.opposite_side(carrier_side)
			return _finish_round(pursuer, MatchTypes.RoundReason.TAG)

	# 6. Evaluate timeout (after home & tag so final-tick actions win over timeout)
	if timed and tick >= round_ticks:
		return _finish_round(MatchTypes.Side.NONE, MatchTypes.RoundReason.TIMEOUT)

	return null


func _resolve_pickup(intents: Array[MatchTypes.PlayerIntent]) -> void:
	var valid_left: bool = false
	var valid_right: bool = false
	var dist_left: float = positions[MatchTypes.Side.LEFT].distance_to(rumal_position)
	var dist_right: float = positions[MatchTypes.Side.RIGHT].distance_to(rumal_position)

	if intents[MatchTypes.Side.LEFT].grab_pressed and miss_cooldown_ticks[MatchTypes.Side.LEFT] == 0:
		if dist_left <= tuning.grab_radius:
			valid_left = true
		else:
			miss_cooldown_ticks[MatchTypes.Side.LEFT] = tuning.miss_cooldown_ticks

	if intents[MatchTypes.Side.RIGHT].grab_pressed and miss_cooldown_ticks[MatchTypes.Side.RIGHT] == 0:
		if dist_right <= tuning.grab_radius:
			valid_right = true
		else:
			miss_cooldown_ticks[MatchTypes.Side.RIGHT] = tuning.miss_cooldown_ticks

	if valid_left and valid_right:
		var diff: float = dist_left - dist_right
		if absf(diff) <= GameConfig.TIE_EPSILON:
			miss_cooldown_ticks[MatchTypes.Side.LEFT] = tuning.miss_cooldown_ticks
			miss_cooldown_ticks[MatchTypes.Side.RIGHT] = tuning.miss_cooldown_ticks
			return
		elif diff < 0.0:
			_assign_carrier(MatchTypes.Side.LEFT)
		else:
			_assign_carrier(MatchTypes.Side.RIGHT)
	elif valid_left:
		_assign_carrier(MatchTypes.Side.LEFT)
	elif valid_right:
		_assign_carrier(MatchTypes.Side.RIGHT)


func _assign_carrier(side: int) -> void:
	carrier_side = side
	pickup_tick = tick
	phase = MatchTypes.MatchPhase.CARRY
	rumal_position = positions[side]


func is_tag_eligible() -> bool:
	if carrier_side == MatchTypes.Side.NONE or pickup_tick < 0:
		return false
	return (tick - pickup_tick) >= tuning.pickup_grace_ticks


func get_grace_remaining_ticks() -> int:
	if carrier_side == MatchTypes.Side.NONE or pickup_tick < 0:
		return 0
	var elapsed: int = tick - pickup_tick
	return maxi(0, tuning.pickup_grace_ticks - elapsed)


func _finish_round(winning_side: int, reason: int) -> MatchTypes.RoundResult:
	if round_finished:
		return null

	round_finished = true
	phase = MatchTypes.MatchPhase.ROUND_RESULT

	var result := MatchTypes.RoundResult.new()
	result.round_number = round_number
	result.winning_side = winning_side
	result.reason = reason
	result.simulation_tick = tick
	if winning_side == MatchTypes.Side.LEFT or winning_side == MatchTypes.Side.RIGHT:
		result.winning_participant_id = participant_ids[winning_side]
	else:
		result.winning_participant_id = ""

	last_result = result
	return result


func get_snapshot() -> MatchTypes.SimulationSnapshot:
	var snap := MatchTypes.SimulationSnapshot.new()
	snap.tick = tick
	snap.ticks_remaining = maxi(0, round_ticks - tick)
	snap.phase = phase
	snap.carrier_side = carrier_side
	snap.pickup_tick = pickup_tick
	snap.grace_remaining_ticks = get_grace_remaining_ticks()
	snap.tag_eligible = is_tag_eligible()
	snap.rumal_position = rumal_position
	snap.round_finished = round_finished
	snap.last_result = last_result

	for i in range(2):
		var r := MatchTypes.RunnerSnapshot.new()
		r.side = i
		r.participant_id = participant_ids[i]
		r.position = positions[i]
		r.velocity = velocities[i]
		r.is_carrier = (carrier_side == i)
		r.miss_cooldown_ticks = miss_cooldown_ticks[i]
		r.in_grab_range = (
			carrier_side == MatchTypes.Side.NONE
			and positions[i].distance_to(rumal_position) <= tuning.grab_radius
		)
		r.fake_grab_ticks = fake_grab_ticks[i]
		snap.runners.append(r)

	return snap
