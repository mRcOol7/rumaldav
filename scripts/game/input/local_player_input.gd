class_name LocalPlayerInput
extends InputProvider

## Combines desktop keyboard controls (WASD/Arrows + Space/E/Enter) and mobile multitouch controls.
## Enforces roadmap rule: held Grab inputs during countdown are ignored until released after GO.

var joystick: ThumbJoystick = null
var grab_button: GrabButton = null
var fake_button: FakeButton = null

var _pending_grab: bool = false
var _pending_fake: bool = false
var _grab_held_lock: bool = false
var _keyboard_grab_prev: bool = false
var _keyboard_fake_prev: bool = false


func bind_controls(p_joystick: ThumbJoystick, p_grab_button: GrabButton, p_fake_button: FakeButton = null) -> void:
	joystick = p_joystick
	grab_button = p_grab_button
	fake_button = p_fake_button
	if grab_button != null:
		if not grab_button.grab_pressed.is_connected(_on_touch_grab_pressed):
			grab_button.grab_pressed.connect(_on_touch_grab_pressed)
		if not grab_button.grab_released.is_connected(_on_touch_grab_released):
			grab_button.grab_released.connect(_on_touch_grab_released)
	if fake_button != null and not fake_button.fake_pressed.is_connected(_on_touch_fake_pressed):
		fake_button.fake_pressed.connect(_on_touch_fake_pressed)


func _on_touch_fake_pressed() -> void:
	_pending_fake = true


func _on_touch_grab_pressed() -> void:
	if not _grab_held_lock:
		_pending_grab = true


func _on_touch_grab_released() -> void:
	_grab_held_lock = false


## Called when entering Countdown or Resume Countdown so held buttons never auto-fire on GO.
func lock_held_grab_until_release() -> void:
	_pending_grab = false
	var kb_held: bool = Input.is_action_pressed("grab")
	var touch_held: bool = (grab_button != null and grab_button.is_held())
	_grab_held_lock = kb_held or touch_held


func on_contest_started() -> void:
	_pending_grab = false
	var kb_held: bool = Input.is_action_pressed("grab")
	var touch_held: bool = (grab_button != null and grab_button.is_held())
	_grab_held_lock = kb_held or touch_held
	_keyboard_grab_prev = kb_held


func get_intent(snapshot: MatchTypes.SimulationSnapshot, my_side: int) -> MatchTypes.PlayerIntent:
	var kb_dir: Vector2 = Vector2.ZERO
	if Input.is_action_pressed("move_left"):
		kb_dir.x -= 1.0
	if Input.is_action_pressed("move_right"):
		kb_dir.x += 1.0
	if Input.is_action_pressed("move_up"):
		kb_dir.y -= 1.0
	if Input.is_action_pressed("move_down"):
		kb_dir.y += 1.0
	if kb_dir.length_squared() > 1.0:
		kb_dir = kb_dir.normalized()

	var touch_dir: Vector2 = joystick.direction if joystick != null else Vector2.ZERO
	var final_dir: Vector2 = touch_dir if touch_dir.length_squared() > 0.01 else kb_dir

	var kb_grab_now: bool = Input.is_action_pressed("grab")
	var touch_held: bool = (grab_button != null and grab_button.is_held())

	if _grab_held_lock and not kb_grab_now and not touch_held:
		_grab_held_lock = false

	var grab_fire: bool = false
	if not _grab_held_lock:
		if kb_grab_now and not _keyboard_grab_prev:
			grab_fire = true
		elif _pending_grab:
			# A held finger queues one attempt as the runner reaches the rumal.
			# A quick tap still resolves on release, including normal misses.
			var runner := snapshot.get_runner(my_side) if snapshot != null else null
			if snapshot != null and snapshot.carrier_side != MatchTypes.Side.NONE:
				_pending_grab = false
			else:
				grab_fire = not touch_held or runner == null or (runner.in_grab_range and runner.miss_cooldown_ticks == 0)

	_keyboard_grab_prev = kb_grab_now
	if grab_fire:
		_pending_grab = false

	var kb_fake_now: bool = Input.is_physical_key_pressed(KEY_F) or Input.is_physical_key_pressed(KEY_SHIFT)
	var fake_fire: bool = (kb_fake_now and not _keyboard_fake_prev) or _pending_fake
	_keyboard_fake_prev = kb_fake_now
	_pending_fake = false

	return MatchTypes.PlayerIntent.new(final_dir, grab_fire, fake_fire)


func clear_inputs() -> void:
	_pending_grab = false
	_pending_fake = false
	_grab_held_lock = false
	_keyboard_grab_prev = false
	_keyboard_fake_prev = false
	if joystick != null:
		joystick.clear()
	if grab_button != null:
		grab_button.clear()
	if fake_button != null:
		fake_button.clear()


func reset() -> void:
	clear_inputs()
