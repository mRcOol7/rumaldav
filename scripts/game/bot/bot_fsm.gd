class_name BotFSM
extends InputProvider

## Phase 3.2 Adaptive Finite State Machine computer opponent.
## Strictly uses delayed observations (never reads hidden player inputs) and obeys
## the exact same movement, grab, and cooldown rules as the human player.
##
## Tactical repertoire:
## - Aggressive approach (direct rush)
## - Defensive waiting (hold outside centre, punish commits)
## - Fake grabbing (visual-only feint lunge)
## - Strategic retreat & baiting (draw player forward into a whiff)
## - Circling the rumal (lateral orbit around centre)
## - Predictive interception (cut off carrier's home-line angle)
## - Cross-round adaptation (adjusts opening tendencies based on observed prior rounds)

enum State {
	IDLE = 0,
	APPROACH = 1,
	FEINT = 2,
	RETREAT_BAIT = 3,
	STALK_WAIT = 4,
	CIRCLE_RUMAL = 5,
	DEFENSIVE_WAIT = 6,
	GRAB_ATTEMPT = 7,
	ESCAPE_HOME = 8,
	CHASE_CARRIER = 9,
}

var difficulty: int = MatchTypes.BotDifficulty.MEDIUM
var current_state: int = State.IDLE
var use_intercept: bool = true
var reaction_delay_override: int = -1

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _history: Array[MatchTypes.SimulationSnapshot] = []
var _delay_ticks: int = 15
var _hesitation_chance: float = 0.05
var _predict_time: float = 0.25
var _grab_accuracy_margin: float = 0.25
var _feint_prob: float = 0.03
var _bait_prob: float = 0.025
var _circle_prob: float = 0.025

var _state_timer: int = 0
var _tactic_cooldown: int = 0
var _strafe_dir: float = 1.0
var _hesitate_ticks: int = 0
var _grab_range_ticks: int = 0
var _grab_delay_target: int = 5
var _fake_grab_pending: bool = false
var _last_tactic_state: int = -1
var _opening_style: int = 0  # 0=rush, 1=defensive, 2=circle, 3=bait
var _passive_ticks: int = 0
var _max_passive_ticks: int = 240
var _grab_radius: float = GameConfig.GRAB_RADIUS

# Observable prior-round memory (updated only from completed round results / seen events)
var _mem_opp_grabbed_first: int = 0
var _mem_opp_escaped: int = 0
var _mem_opp_faked: int = 0
var _rounds_seen: int = 0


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
			_delay_ticks = 22
			_hesitation_chance = 0.08
			_predict_time = 0.10
			_grab_accuracy_margin = 0.45
			_grab_delay_target = 10  # ~167 ms human grab hesitation
			_feint_prob = 0.015
			_bait_prob = 0.018
			_circle_prob = 0.018
			_max_passive_ticks = 140
		MatchTypes.BotDifficulty.MEDIUM:
			_delay_ticks = 14
			_hesitation_chance = 0.04
			_predict_time = 0.26
			_grab_accuracy_margin = 0.20
			_grab_delay_target = 5   # ~83 ms balanced grab hesitation
			_feint_prob = 0.030
			_bait_prob = 0.028
			_circle_prob = 0.026
			_max_passive_ticks = 180
		MatchTypes.BotDifficulty.HARD:
			_delay_ticks = 7
			_hesitation_chance = 0.005
			_predict_time = 0.40
			_grab_accuracy_margin = 0.05
			_grab_delay_target = 2   # crisp competitive reaction
			_feint_prob = 0.040
			_bait_prob = 0.034
			_circle_prob = 0.028
			_max_passive_ticks = 210


func set_grab_radius(p_radius: float) -> void:
	_grab_radius = p_radius


func notify_round_outcome(opp_grabbed_first: bool, opp_escaped: bool, opp_faked: bool) -> void:
	_rounds_seen += 1
	if opp_grabbed_first:
		_mem_opp_grabbed_first += 1
	if opp_escaped:
		_mem_opp_escaped += 1
	if opp_faked:
		_mem_opp_faked += 1


func reset_memory() -> void:
	_mem_opp_grabbed_first = 0
	_mem_opp_escaped = 0
	_mem_opp_faked = 0
	_rounds_seen = 0


func _effective_delay() -> int:
	return reaction_delay_override if reaction_delay_override >= 0 else _delay_ticks


func reset() -> void:
	current_state = State.IDLE
	_history.clear()
	_state_timer = 0
	_tactic_cooldown = 0
	_hesitate_ticks = 0
	_grab_range_ticks = 0
	_passive_ticks = 0
	_fake_grab_pending = false
	_last_tactic_state = -1
	_strafe_dir = 1.0 if _rng.randf() > 0.5 else -1.0

	# Varied openings so CPU sometimes genuinely waits for human pickup
	var r: float = _rng.randf()
	if _rounds_seen >= 2 and _mem_opp_grabbed_first >= int(ceil(_rounds_seen * 0.65)):
		_opening_style = 1 if r < 0.42 else (3 if r < 0.72 else (2 if r < 0.88 else 0))
	elif _rounds_seen >= 2 and _mem_opp_faked >= 2:
		_opening_style = 0 if r < 0.40 else (2 if r < 0.72 else 1)
	else:
		if r < 0.24:
			_opening_style = 0  # Aggressive rush
		elif r < 0.54:
			_opening_style = 1  # Defensive wait (lets human pick up sometimes!)
		elif r < 0.78:
			_opening_style = 2  # Circle rumal
		else:
			_opening_style = 3  # Retreat & bait


func get_state_name() -> String:
	match current_state:
		State.IDLE: return "IDLE"
		State.APPROACH: return "APPROACH"
		State.FEINT: return "FEINT"
		State.RETREAT_BAIT: return "RETREAT_BAIT"
		State.STALK_WAIT: return "STALK_WAIT"
		State.CIRCLE_RUMAL: return "CIRCLE_RUMAL"
		State.DEFENSIVE_WAIT: return "DEFENSIVE_WAIT"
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
	var home_x: float = GameConfig.LEFT_HOME_X if my_side == MatchTypes.Side.LEFT else GameConfig.RIGHT_HOME_X
	var out_dir_x: float = -1.0 if my_side == MatchTypes.Side.LEFT else 1.0

	if _tactic_cooldown > 0:
		_tactic_cooldown -= 1

	var is_obs_carrier_me: bool = (obs.carrier_side == my_side or (live_me != null and live_me.is_carrier))
	var is_obs_carrier_opp: bool = (obs.carrier_side == opp_side)

	# Keep self-awareness crisp (humans know where their own feet are) while keeping
	# opponent observations strictly delayed (no hidden input reading!).
	var self_pos: Vector2 = live_me.position if live_me != null else me.position
	var self_cd: int = live_me.miss_cooldown_ticks if live_me != null else me.miss_cooldown_ticks
	var dist_self_rumal: float = self_pos.distance_to(snapshot.rumal_position)

	# --- State Transitions (opponent uses delayed obs!) ---
	if is_obs_carrier_me:
		current_state = State.ESCAPE_HOME
		_state_timer = 0
		_passive_ticks = 0
	elif is_obs_carrier_opp:
		current_state = State.CHASE_CARRIER
		_state_timer = 0
		_passive_ticks = 0
	else:
		var dist_me_obs: float = dist_self_rumal
		var dist_opp_obs: float = opp.position.distance_to(obs.rumal_position)

		# Track passive waiting time so rounds never stall indefinitely
		if current_state == State.DEFENSIVE_WAIT or current_state == State.STALK_WAIT or current_state == State.CIRCLE_RUMAL:
			_passive_ticks += 1
		else:
			_passive_ticks = maxi(0, _passive_ticks - 1)

		var force_commit: bool = (_passive_ticks >= _max_passive_ticks)

		# Track how long bot has been inside grab range for realistic grab timing
		if dist_self_rumal <= _grab_radius and self_cd == 0:
			_grab_range_ticks += 1
		else:
			_grab_range_ticks = 0

		# React visibly to observable human fake grabs (brief flinch / retreat!)
		if opp.fake_grab_ticks > 0 and dist_me_obs < 14.0 and _tactic_cooldown == 0 and _rng.randf() < (0.55 if difficulty == MatchTypes.BotDifficulty.EASY else (0.35 if difficulty == MatchTypes.BotDifficulty.MEDIUM else 0.18)):
			current_state = State.RETREAT_BAIT
			_state_timer = _rng.randi_range(12, 22)
			_tactic_cooldown = 40
		# Punish observed opponent miss cooldown!
		elif opp.miss_cooldown_ticks > 3 and dist_me_obs < 16.0 and self_cd == 0:
			current_state = State.GRAB_ATTEMPT if dist_me_obs <= _grab_radius else State.APPROACH
			_state_timer = 0
		elif force_commit:
			current_state = State.GRAB_ATTEMPT if dist_me_obs <= _grab_radius else State.APPROACH
			_state_timer = 0
		elif _state_timer > 0 and current_state in [State.FEINT, State.RETREAT_BAIT, State.STALK_WAIT, State.CIRCLE_RUMAL, State.DEFENSIVE_WAIT]:
			_state_timer -= 1
		elif dist_me_obs <= _grab_radius + _grab_accuracy_margin and self_cd == 0 and (_opening_style == 0 or _passive_ticks > 40 or dist_opp_obs < 11.0):
			current_state = State.GRAB_ATTEMPT
		elif snapshot.tick < 110 and _opening_style != 0 and dist_me_obs < 14.0 and _tactic_cooldown == 0:
			# Execute chosen opening personality near the centre
			_tactic_cooldown = _rng.randi_range(65, 110)
			if _opening_style == 1:
				current_state = State.DEFENSIVE_WAIT
				_state_timer = _rng.randi_range(30, 58)
			elif _opening_style == 2:
				current_state = State.CIRCLE_RUMAL
				_state_timer = _rng.randi_range(28, 52)
			else:
				current_state = State.RETREAT_BAIT
				_state_timer = _rng.randi_range(22, 38)
			_opening_style = 0  # Commit after executing opening once
		elif _tactic_cooldown == 0 and dist_me_obs < 15.0 and dist_opp_obs < 15.0 and dist_me_obs > _grab_radius + 1.0:
			var roll: float = _rng.randf()
			if roll < _feint_prob and _last_tactic_state != State.FEINT:
				current_state = State.FEINT
				_last_tactic_state = State.FEINT
				_state_timer = _rng.randi_range(12, 22)
				_tactic_cooldown = _rng.randi_range(45, 85)
				_strafe_dir = -_strafe_dir if _rng.randf() < 0.7 else _strafe_dir
				_fake_grab_pending = (_rng.randf() < 0.65)
			elif roll < (_feint_prob + _bait_prob) and _last_tactic_state != State.RETREAT_BAIT:
				current_state = State.RETREAT_BAIT
				_last_tactic_state = State.RETREAT_BAIT
				_state_timer = _rng.randi_range(16, 30)
				_tactic_cooldown = _rng.randi_range(55, 95)
			elif roll < (_feint_prob + _bait_prob + _circle_prob) and _last_tactic_state != State.CIRCLE_RUMAL:
				current_state = State.CIRCLE_RUMAL
				_last_tactic_state = State.CIRCLE_RUMAL
				_state_timer = _rng.randi_range(20, 38)
				_tactic_cooldown = _rng.randi_range(50, 90)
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
		_hesitate_ticks = _rng.randi_range(6, 15)
		return MatchTypes.PlayerIntent.new(Vector2.ZERO, false)

	var fire_fake: bool = _fake_grab_pending
	_fake_grab_pending = false

	# --- State Actions ---
	match current_state:
		State.APPROACH:
			var dir: Vector2 = snapshot.rumal_position - self_pos
			if dir.length_squared() > 0.01:
				dir = dir.normalized()
			var try_grab: bool = (
				snapshot.carrier_side == MatchTypes.Side.NONE
				and dist_self_rumal <= _grab_radius
				and self_cd == 0
				and _opening_style == 0
				and _grab_range_ticks >= _grab_delay_target
			)
			return MatchTypes.PlayerIntent.new(dir, try_grab, false)

		State.FEINT:
			var dir := Vector2(out_dir_x * 0.72, _strafe_dir * 0.69).normalized()
			return MatchTypes.PlayerIntent.new(dir, false, fire_fake)

		State.RETREAT_BAIT:
			var dir := Vector2(out_dir_x * 0.92, _strafe_dir * 0.39).normalized()
			return MatchTypes.PlayerIntent.new(dir, false, false)

		State.DEFENSIVE_WAIT:
			var guard_pt := Vector2(obs.rumal_position.x + out_dir_x * 8.5, obs.rumal_position.y)
			var delta_p: Vector2 = guard_pt - me.position
			if delta_p.length() < 1.2:
				return MatchTypes.PlayerIntent.new(Vector2.ZERO, false, false)
			return MatchTypes.PlayerIntent.new(delta_p.normalized(), false, false)

		State.CIRCLE_RUMAL, State.STALK_WAIT:
			var ang_target: Vector2 = obs.rumal_position + Vector2(out_dir_x * 8.5, _strafe_dir * 8.5)
			ang_target.y = clampf(ang_target.y, 8.0, GameConfig.FIELD_HEIGHT - 8.0)
			var dir: Vector2 = ang_target - me.position
			if dir.length_squared() > 0.01:
				dir = dir.normalized()
			return MatchTypes.PlayerIntent.new(dir, false, false)

		State.GRAB_ATTEMPT:
			var dir: Vector2 = snapshot.rumal_position - self_pos
			if dir.length_squared() > 0.01:
				dir = dir.normalized()
			var should_press: bool = (
				snapshot.carrier_side == MatchTypes.Side.NONE
				and dist_self_rumal <= _grab_radius
				and self_cd == 0
				and _grab_range_ticks >= _grab_delay_target
			)
			return MatchTypes.PlayerIntent.new(dir, should_press, false)

		State.ESCAPE_HOME:
			var from_opp: Vector2 = me.position - opp.position
			var dodge_y: float = 0.0
			if from_opp.length() < 17.0:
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
