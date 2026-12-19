class_name PracticeController
extends RefCounted

## Optional 5-exercise Practice Mode controller (zero UI dependencies).
## Exercises:
##   0: MOVE        - Steer to the green target marker
##   1: GRAB        - Approach the rumal and press Grab
##   2: RETURN_HOME - Grab the rumal and cross your blue left home line
##   3: CATCH       - Tag the jogging CPU carrier after pickup grace
##   4: FAKE_GRAB   - Perform a visual fake grab (F / Shift) near the rumal

enum Exercise {
	MOVE = 0,
	GRAB = 1,
	RETURN_HOME = 2,
	CATCH = 3,
	FAKE_GRAB = 4,
}

var active: bool = false
var exercise: int = Exercise.MOVE
var completed: bool = false
var auto_pickup_enabled: bool = false  # Optional Practice-only helper; manual grabbing stays default
var simulation: RoundSimulation = RoundSimulation.new(GameConfig.make_phase2_tuned())
var target_world: Vector2 = Vector2(-1, -1)

var failed := false


func start_exercise(p_exercise: int) -> void:
	active = true
	exercise = p_exercise
	completed = false
	failed = false
	simulation.reset(1, MatchController.PARTICIPANT_A_ID, MatchController.PARTICIPANT_B_ID)
	target_world = Vector2(-1, -1)

	match exercise:
		Exercise.MOVE:
			simulation.positions[MatchTypes.Side.LEFT] = Vector2(20.0, 28.0)
			simulation.positions[MatchTypes.Side.RIGHT] = Vector2(92.0, 28.0)
			target_world = Vector2(40.0, 18.0)
		Exercise.GRAB:
			simulation.positions[MatchTypes.Side.LEFT] = Vector2(36.0, 28.0)
			simulation.positions[MatchTypes.Side.RIGHT] = Vector2(92.0, 28.0)
		Exercise.RETURN_HOME:
			simulation.positions[MatchTypes.Side.LEFT] = Vector2(40.0, 28.0)
			simulation.positions[MatchTypes.Side.RIGHT] = Vector2(68.0, 28.0)
		Exercise.CATCH:
			simulation.positions[MatchTypes.Side.LEFT] = Vector2(32.0, 28.0)
			simulation.positions[MatchTypes.Side.RIGHT] = Vector2(54.0, 28.0)
			simulation.carrier_side = MatchTypes.Side.RIGHT
			simulation.pickup_tick = 0
			simulation.tick = 20  # Grace already elapsed for immediate catch practice
		Exercise.FAKE_GRAB:
			simulation.positions[MatchTypes.Side.LEFT] = Vector2(44.0, 28.0)
			simulation.positions[MatchTypes.Side.RIGHT] = Vector2(88.0, 28.0)


func restart_exercise() -> void:
	start_exercise(exercise)


func stop() -> void:
	active = false
	target_world = Vector2(-1, -1)


func get_exercise_title() -> String:
	if failed:
		return "Caught! Tap Retry to try again"
	match exercise:
		Exercise.MOVE: return "1/5   Use the joystick to reach the green ring"
		Exercise.GRAB: return "2/5   Move to the rumal and tap Grab"
		Exercise.RETURN_HOME: return "3/5   Grab the rumal and run back left"
		Exercise.CATCH: return "4/5   Chase and touch the runner"
		Exercise.FAKE_GRAB: return "5/5   Tap Fake beside the rumal"
		_: return "Practice"


func step(human_intent: MatchTypes.PlayerIntent) -> void:
	if not active or completed or failed:
		return

	var cpu: Vector2 = simulation.positions[MatchTypes.Side.RIGHT]
	var player: Vector2 = simulation.positions[MatchTypes.Side.LEFT]
	var t := float(simulation.tick) / GameConfig.TICKS_PER_SECOND
	# Shadow the player from the far side without blocking introductory drills.
	var goal := Vector2(76.0 + 6.0 * cos(t * 1.5), 28.0 + 9.0 * sin(t * 1.2))
	goal.y += clampf((player.y - 28.0) * 0.35, -6.0, 6.0)
	var pace := 0.48
	if exercise == Exercise.CATCH:
		# A continuous loop stays inside the home line and allows interception.
		goal = Vector2(64.0 - 12.0 * cos(t), 28.0 + 9.0 * sin(t))
		pace = 0.65
	elif exercise == Exercise.RETURN_HOME and simulation.carrier_side == MatchTypes.Side.LEFT:
		goal = player
		pace = 0.62
	var cpu_intent := MatchTypes.PlayerIntent.new(((goal - cpu) / 5.0).limit_length(pace), false)

	var effective_intent: MatchTypes.PlayerIntent = human_intent
	if auto_pickup_enabled and simulation.carrier_side == MatchTypes.Side.NONE and exercise != Exercise.FAKE_GRAB:
		if simulation.positions[MatchTypes.Side.LEFT].distance_to(simulation.rumal_position) <= simulation.tuning.grab_radius:
			effective_intent = MatchTypes.PlayerIntent.new(human_intent.direction, true, human_intent.fake_grab_pressed)

	var res: MatchTypes.RoundResult = simulation.step(effective_intent, cpu_intent, false)

	match exercise:
		Exercise.MOVE:
			if simulation.positions[MatchTypes.Side.LEFT].distance_to(target_world) <= 4.0:
				completed = true
		Exercise.GRAB:
			if simulation.carrier_side == MatchTypes.Side.LEFT:
				completed = true
		Exercise.RETURN_HOME:
			if res != null and res.reason == MatchTypes.RoundReason.ESCAPE and res.winning_side == MatchTypes.Side.LEFT:
				completed = true
		Exercise.CATCH:
			if res != null and res.reason == MatchTypes.RoundReason.TAG and res.winning_side == MatchTypes.Side.LEFT:
				completed = true
		Exercise.FAKE_GRAB:
			if simulation.fake_grab_ticks[MatchTypes.Side.LEFT] > 0 and simulation.carrier_side == MatchTypes.Side.NONE:
				completed = true

	failed = res != null and not completed
