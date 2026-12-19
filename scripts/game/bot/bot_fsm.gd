class_name BotFSM
extends InputProvider

## Phase 2 Finite State Machine computer opponent using delayed observations.
## Plays by the exact same movement, grab and cooldown rules as the human player.
## Capabilities:
## - Pretend approach / feint (optional visual-only fake grab)
## - Strategic retreat & baiting near the centre circle
## - Waiting for opponent miss-cooldown mistakes
## - Predictive interception of the carrier (configurable vs direct chase)
## - Anti-repetition cooldowns & lateral variation

enum State {
	IDLE = 0,
	APPROACH = 1,
	FEINT = 2,
	RETREAT_BAIT = 3,
	STALK_WAIT = 4,
	GRAB_ATTEMPT = 5,
	ESCAPE_HOME = 6,
	CHASE_CARRIER = 7,
}

var difficulty: int = MatchTypes.BotDifficulty.MEDIUM
var current_state: int = State.IDLE
var use_intercept: bool = true  # Configurable for balance sweeps
var reaction_delay_override: int = -1  # >= 0 overrides default delay ticks

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _history: Array[MatchTypes.SimulationSnapshot] = []
var _delay_ticks: int = 15
var _hesitation_chance: float = 0.05
var _predict_time: float = 0.25
var _grab_accuracy_margin: float = 0.25
var _feint_prob: float = 0.03
var _bait_prob: float = 0.025

var _state_timer: int = 0
var _tactic_cooldown: int = 0
var _strafe_dir: float = 1.0
var _hesitate_ticks: int = 0
var _fake_grab_pending: bool = false
var _last_tactic_state: int = -1
var _grab_radius: float = GameConfig.GRAB_RADIUS


func _init(p_difficulty: int = MatchTypes.BotDifficulty.MEDIUM, seed_value: int = 0) -> void:
	set_difficulty(p_difficulty)
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


func set_difficulty(p_difficulty: int) -> void:
	difficulty = p_difficulty
	match difficulty:
		MatchTypes.BotDifficulty.EASY:
			_delay_ticks = 26  # ~430 ms
			_hesitation_chance = 0.14
			_predict_time = 0.10
			_grab_accuracy_margin = 0.70
			_feint_prob = 0.015
			_bait_prob = 0.010
		MatchTypes.BotDifficulty.MEDIUM:
			_delay_ticks = 14  # ~233 ms
			_hesitation_chance = 0.04
			_predict_time = 0.28
			_grab_accuracy_margin = 0.25
			_feint_prob = 0.030
			_bait_prob = 0.022
		MatchTypes.BotDifficulty.HARD:
			_delay_ticks = 7   # ~117 ms
			_hesitation_chance = 0.005
			_predict_time = 0.42
			_grab_accuracy_margin = 0.08
			_feint_prob = 0.045
			_bait_prob = 0.035


func set_grab_radius(p_radius: float) -> void:
	_grab_radius = p_radius


func _effective_delay() -> int:
	return reaction_delay_override if reaction_delay_override >= 0 else _delay_ticks


func reset() -> void:
	current_state = State.IDLE
	_history.clear()
	_state_timer = 0
	_tactic_cooldown = 0
	_hesitate_ticks = 0
	_fake_grab_pending = false
	_last_tactic_state = -1
	_strafe_dir = 1.0 if _rng.randf() > 0.5 else -1.0


func get_state_name() -> String:
	match current_state:
		State.IDLE: return "IDLE"
		State.APPROACH: return "APPROACH"
		State.FEINT: return "FEINT"
		State.RETREAT_BAIT: return "RETREAT_BAIT"
		State.STALK_WAIT: return "STALK_WAIT"
		State.GRAB_ATTEMPT: return "GRAB_ATTEMPT"
		State.ESCAPE_HOME: return "ESCAPE_HOME"
		State.CHASE_CARRIER: return "CHASE_CARRIER"
		_: return "UNKNOWN"


func get_intent(snapshot: MatchTypes.SimulationSnapshot, my_side: int) -> MatchTypes.PlayerIntent:
	if snapshot == null or snapshot.round_finished:
		current_state = State.IDLE
		return MatchTypes.PlayerIntent.new()

	var delay: int = _effective_delay()
	_history.append(snapshot.clone())
	var obs_index: int = maxi(0, _history.size() - 1 - delay)
	var obs: MatchTypes.SimulationSnapshot = _history[obs_index]

	while _history.size() > (delay + 12):
		_history.pop_front()

	var me: MatchTypes.RunnerSnapshot = obs.get_runner(my_side)
	var opp_side: int = MatchTypes.opposite_side(my_side)
	var opp: MatchTypes.RunnerSnapshot = obs.get_runner(opp_side)
	if me == null or opp == null:
		return MatchTypes.PlayerIntent.new()

	var live_me: MatchTypes.RunnerSnapshot = snapshot.get_runner(my_side)
	var live_dist_to_rumal: float = live_me.position.distance_to(snapshot.rumal_position) if live_me != null else 999.0

	var home_x: float = GameConfig.LEFT_HOME_X if my_side == MatchTypes.Side.LEFT else GameConfig.RIGHT_HOME_X
	var out_dir_x: float = -1.0 if my_side == MatchTypes.Side.LEFT else 1.0

	if _tactic_cooldown > 0:
		_tactic_cooldown -= 1

	# --- State Transitions ---
	if obs.carrier_side == my_side or (live_me != null and live_me.is_carrier):
		current_state = State.ESCAPE_HOME
		_state_timer = 0
	elif obs.carrier_side == opp_side:
		current_state = State.CHASE_CARRIER
		_state_timer = 0
	else:
		# Free rumal contest
		var dist_me: float = me.position.distance_to(obs.rumal_position)
		var dist_opp: float = opp.position.distance_to(obs.rumal_position)

		# Punish opponent mistake immediately if they missed grab & are on cooldown
		if opp.miss_cooldown_ticks > 4 and dist_me < 14.0 and (live_me != null and live_me.miss_cooldown_ticks == 0):
			current_state = State.GRAB_ATTEMPT if live_dist_to_rumal <= _grab_radius else State.APPROACH
			_state_timer = 0
		elif _state_timer > 0 and (current_state == State.FEINT or current_state == State.RETREAT_BAIT or current_state == State.STALK_WAIT):
			_state_timer -= 1
		elif dist_me <= _grab_radius + _grab_accuracy_margin and me.miss_cooldown_ticks == 0:
			current_state = State.GRAB_ATTEMPT
		elif _tactic_cooldown == 0 and dist_me < 15.0 and dist_opp < 14.0 and dist_me > _grab_radius + 1.5:
			var roll: float = _rng.randf()
			if roll < _feint_prob and _last_tactic_state != State.FEINT:
				current_state = State.FEINT
				_last_tactic_state = State.FEINT
				_state_timer = _rng.randi_range(12, 24)
				_tactic_cooldown = _rng.randi_range(40, 75)
				_strafe_dir = -_strafe_dir if _rng.randf() < 0.7 else _strafe_dir
				_fake_grab_pending = (_rng.randf() < 0.55)
			elif roll < (_feint_prob + _bait_prob) and _last_tactic_state != State.RETREAT_BAIT:
				current_state = State.RETREAT_BAIT
				_last_tactic_state = State.RETREAT_BAIT
				_state_timer = _rng.randi_range(18, 34)
				_tactic_cooldown = _rng.randi_range(50, 90)
				_strafe_dir = 1.0 if _rng.randf() > 0.5 else -1.0
			elif roll < (_feint_prob + _bait_prob + 0.015) and _last_tactic_state != State.STALK_WAIT:
				current_state = State.STALK_WAIT
				_last_tactic_state = State.STALK_WAIT
				_state_timer = _rng.randi_range(14, 28)
				_tactic_cooldown = _rng.randi_range(45, 85)
				_strafe_dir = 1.0 if _rng.randf() > 0.5 else -1.0
			else:
				current_state = State.APPROACH
		else:
			current_state = State.APPROACH

	# --- Hesitation for lower difficulties ---
	if _hesitate_ticks > 0:
		_hesitate_ticks -= 1
		return MatchTypes.PlayerIntent.new(Vector2.ZERO, false)

	if current_state == State.APPROACH and _rng.randf() < (_hesitation_chance * 0.05):
		_hesitate_ticks = _rng.randi_range(6, 14)
		return MatchTypes.PlayerIntent.new(Vector2.ZERO, false)

	# --- Actions ---
	var fire_fake_grab: bool = _fake_grab_pending
	_fake_grab_pending = false

	match current_state:
		State.APPROACH:
			var target: Vector2 = obs.rumal_position
			var dir: Vector2 = target - me.position
			if dir.length_squared() > 0.01:
				dir = dir.normalized()
			var try_grab: bool = (
				snapshot.carrier_side == MatchTypes.Side.NONE
				and live_dist_to_rumal <= _grab_radius
				and live_me != null
				and live_me.miss_cooldown_ticks == 0
			)
			return MatchTypes.PlayerIntent.new(dir, try_grab, false)

		State.FEINT:
			# Quick lateral step + slight pull-back (optionally flashes visual fake grab)
			var dir := Vector2(out_dir_x * 0.72, _strafe_dir * 0.69).normalized()
			return MatchTypes.PlayerIntent.new(dir, false, fire_fake_grab)

		State.RETREAT_BAIT:
			# Back off toward home slightly to lure opponent forward
			var dir := Vector2(out_dir_x * 0.94, _strafe_dir * 0.34).normalized()
			return MatchTypes.PlayerIntent.new(dir, false, false)

		State.STALK_WAIT:
			# Circle just outside the centre waiting for the opponent to commit or whiff
			var desired_x: float = obs.rumal_position.x + out_dir_x * 9.5
			var desired_y: float = clampf(obs.rumal_position.y + _strafe_dir * 6.5, 8.0, GameConfig.FIELD_HEIGHT - 8.0)
			var dir: Vector2 = Vector2(desired_x, desired_y) - me.position
			if dir.length_squared() > 0.01:
				dir = dir.normalized()
			return MatchTypes.PlayerIntent.new(dir, false, false)

		State.GRAB_ATTEMPT:
			var dir: Vector2 = obs.rumal_position - me.position
			if dir.length_squared() > 0.01:
				dir = dir.normalized()
			var should_press: bool = (
				snapshot.carrier_side == MatchTypes.Side.NONE
				and live_dist_to_rumal <= _grab_radius
				and live_me != null
				and live_me.miss_cooldown_ticks == 0
			)
			return MatchTypes.PlayerIntent.new(dir, should_press, false)

		State.ESCAPE_HOME:
			var from_opp: Vector2 = me.position - opp.position
			var dodge_y: float = 0.0
			if from_opp.length() < 17.0:
				# Juke away from pursuer's vertical lane
				dodge_y = 0.62 if me.position.y >= opp.position.y else -0.62
				if me.position.y < 9.0:
					dodge_y = 0.72
				elif me.position.y > GameConfig.FIELD_HEIGHT - 9.0:
					dodge_y = -0.72
			var escape_dir := Vector2(home_x - me.position.x, dodge_y * 14.0)
			if escape_dir.length_squared() > 0.01:
				escape_dir = escape_dir.normalized()
			return MatchTypes.PlayerIntent.new(escape_dir, false, false)

		State.CHASE_CARRIER:
			var target_pos: Vector2 = opp.position
			if use_intercept:
				# Intercept between carrier and their home line, factoring observed velocity
				var opp_home_x: float = GameConfig.LEFT_HOME_X if opp_side == MatchTypes.Side.LEFT else GameConfig.RIGHT_HOME_X
				var lead_pos: Vector2 = opp.position + opp.velocity * _predict_time
				var intercept_x: float = lerpf(lead_pos.x, opp_home_x, 0.24)
				target_pos = Vector2(
					clampf(intercept_x, 0.0, GameConfig.FIELD_WIDTH),
					clampf(lead_pos.y, 0.0, GameConfig.FIELD_HEIGHT)
				)
			var chase_dir: Vector2 = target_pos - me.position
			if chase_dir.length_squared() > 0.01:
				chase_dir = chase_dir.normalized()
			return MatchTypes.PlayerIntent.new(chase_dir, false, false)

		_:
			return MatchTypes.PlayerIntent.new()
