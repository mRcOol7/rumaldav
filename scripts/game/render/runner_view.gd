class_name RunnerView
extends Node2D

## Grey-box placeholder runner view with visual feedback polish:
## - Aarav (Blue): circle + flowing white headband
## - Kavya (Gold): circle + ponytail
## - Dust puffs emitted while running
## - Clear home-direction arrow when carrying the rumal
## - Visual-only fake-grab reach lunge ring
## - Pickup / tag burst rings

@export var participant_id: String = "aarav"
@onready var hand_anchor: Marker2D = $HandAnchor

var _is_blue: bool = true
var _side: int = MatchTypes.Side.LEFT
var _is_carrier: bool = false
var _is_pursuer_target: bool = false
var _in_grab_range: bool = false
var _miss_cooldown_ticks: int = 0
var _fake_grab_ticks: int = 0
var _tag_eligible: bool = false
var _facing_dir: float = 1.0
var _bob_phase: float = 0.0
var _burst_timer: float = 0.0
var _burst_color: Color = Color.WHITE
var _dust_spawn_timer: float = 0.0
var _dust_puffs: Array[Dictionary] = []  # {pos: Vector2, vel: Vector2, age: float, life: float, size: float}


func _ready() -> void:
	_is_blue = (participant_id == MatchController.PARTICIPANT_A_ID)
	queue_redraw()


func set_participant(id: String) -> void:
	participant_id = id
	_is_blue = (participant_id == MatchController.PARTICIPANT_A_ID)
	queue_redraw()


func trigger_burst(color: Color) -> void:
	_burst_color = color
	_burst_timer = 0.42


func apply_snapshot(
	runner: MatchTypes.RunnerSnapshot,
	carrier_side: int,
	tag_eligible: bool,
	delta: float
) -> void:
	if runner == null:
		return

	var prev_pos: Vector2 = position
	position = GameConfig.world_to_canvas(runner.position)
	_side = runner.side
	_is_carrier = runner.is_carrier
	_is_pursuer_target = (carrier_side != MatchTypes.Side.NONE and carrier_side != runner.side)
	_in_grab_range = runner.in_grab_range
	_miss_cooldown_ticks = runner.miss_cooldown_ticks
	_fake_grab_ticks = runner.fake_grab_ticks
	_tag_eligible = tag_eligible

	if absf(runner.velocity.x) > 1.0:
		_facing_dir = 1.0 if runner.velocity.x > 0.0 else -1.0
	else:
		_facing_dir = 1.0 if _side == MatchTypes.Side.LEFT else -1.0

	var speed: float = runner.velocity.length()
	if speed > 2.5:
		_bob_phase += delta * 15.0
		_dust_spawn_timer -= delta
		if _dust_spawn_timer <= 0.0:
			_dust_spawn_timer = 0.09
			_spawn_dust_puff(runner.velocity)
	else:
		_bob_phase = 0.0

	if _burst_timer > 0.0:
		_burst_timer = maxf(0.0, _burst_timer - delta)

	# Update dust puffs in local space compensated for runner movement
	var moved_delta: Vector2 = position - prev_pos
	var alive: Array[Dictionary] = []
	for p in _dust_puffs:
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) < float(p["life"]):
			p["pos"] = (p["pos"] as Vector2) - moved_delta + (p["vel"] as Vector2) * delta
			alive.append(p)
	_dust_puffs = alive

	if hand_anchor != null:
		var reach: float = 19.0
		if _fake_grab_ticks > 0:
			reach += sin((float(_fake_grab_ticks) / float(GameConfig.FAKE_GRAB_ANIM_TICKS)) * PI) * 14.0
		hand_anchor.position = Vector2(_facing_dir * reach, -4.0 + sin(_bob_phase) * 2.5)

	queue_redraw()


func _spawn_dust_puff(vel: Vector2) -> void:
	if _dust_puffs.size() > 14:
		_dust_puffs.pop_front()
	var back_dir: Vector2 = -vel.normalized() if vel.length_squared() > 0.1 else Vector2(-_facing_dir, 0.0)
	_dust_puffs.append({
		"pos": Vector2(back_dir.x * 14.0 + randf_range(-4.0, 4.0), 15.0 + randf_range(-3.0, 3.0)),
		"vel": back_dir * randf_range(16.0, 34.0) + Vector2(0.0, randf_range(-10.0, 6.0)),
		"age": 0.0,
		"life": randf_range(0.28, 0.44),
		"size": randf_range(5.0, 9.0),
	})


func get_hand_global_position() -> Vector2:
	if hand_anchor != null:
		return hand_anchor.global_position
	return global_position + Vector2(_facing_dir * 18.0, -4.0)


func _draw() -> void:
	var r: float = GameConfig.RUNNER_VISUAL_RADIUS * GameConfig.RENDER_SCALE  # 20 px
	var body_color: Color = GameConfig.COLOR_BLUE_TEAM if _is_blue else GameConfig.COLOR_GOLD_TEAM
	var dark_color: Color = GameConfig.COLOR_BLUE_DARK if _is_blue else GameConfig.COLOR_GOLD_DARK

	# Running dust puffs behind feet
	for p in _dust_puffs:
		var t: float = float(p["age"]) / float(p["life"])
		var alpha: float = (1.0 - t) * 0.55
		var sz: float = float(p["size"]) * (0.7 + t * 1.1)
		draw_circle(p["pos"] as Vector2, sz, Color(0.98, 0.92, 0.80, alpha))

	# Ground shadow
	draw_circle(Vector2(2, 9), r * 0.96, Color(0.18, 0.12, 0.06, 0.28))

	# Burst ring (pickup / tag / escape)
	if _burst_timer > 0.0:
		var bt: float = 1.0 - (_burst_timer / 0.42)
		draw_arc(Vector2.ZERO, r + bt * 38.0, 0.0, TAU, 36, Color(_burst_color.r, _burst_color.g, _burst_color.b, (1.0 - bt) * 0.95), 5.0 * (1.0 - bt))

	# Visual fake-grab lunge ring (never changes possession)
	if _fake_grab_ticks > 0:
		var ft: float = float(_fake_grab_ticks) / float(GameConfig.FAKE_GRAB_ANIM_TICKS)
		var reach_offset := Vector2(_facing_dir * (18.0 + sin(ft * PI) * 16.0), 0.0)
		draw_arc(reach_offset, 10.0 + (1.0 - ft) * 6.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, ft * 0.85), 3.0)

	# Ready-to-grab highlight ring
	if _in_grab_range and _miss_cooldown_ticks == 0:
		draw_arc(Vector2.ZERO, r + 9.0, 0.0, TAU, 36, GameConfig.COLOR_GRAB_READY, 3.5)

	# Carrier ring (amber during grace, bright red when taggable)
	if _is_carrier:
		var ring_col: Color = GameConfig.COLOR_TAG_ALERT if _tag_eligible else Color(1.0, 0.92, 0.30, 0.95)
		draw_arc(Vector2.ZERO, r + 8.0, 0.0, TAU, 36, ring_col, 4.5)

	# Miss cooldown arc
	if _miss_cooldown_ticks > 0:
		var ratio: float = float(_miss_cooldown_ticks) / float(GameConfig.MISS_COOLDOWN_TICKS)
		draw_arc(Vector2.ZERO, r + 6.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 24, Color(0.95, 0.95, 0.95, 0.88), 3.5)

	# Main placeholder body
	var bob_y: float = sin(_bob_phase) * 2.2
	draw_circle(Vector2(0, bob_y), r, body_color)
	draw_arc(Vector2(0, bob_y), r, 0.0, TAU, 32, dark_color, 3.0)
	draw_arc(Vector2(0, bob_y), r - 2.0, -PI * 0.85, -PI * 0.15, 18, Color(1, 1, 1, 0.45), 2.5)

	# Distinct identity markers (Aarav: white headband, Kavya: ponytail)
	if _is_blue:
		draw_rect(Rect2(-r * 0.84, bob_y - 9.5, r * 1.68, 5.5), Color(0.98, 0.98, 1.0, 0.98))
		# Small trailing headband knot
		var tail_x: float = -_facing_dir * (r - 2.0)
		draw_line(Vector2(tail_x, bob_y - 7.0), Vector2(tail_x - _facing_dir * 10.0, bob_y - 10.0 + sin(_bob_phase) * 2.5), Color(0.98, 0.98, 1.0, 0.92), 3.5)
	else:
		var tail_x: float = -_facing_dir * (r + 1.0)
		var tail_pts := PackedVector2Array([
			Vector2(-_facing_dir * (r * 0.52), bob_y - 6.0),
			Vector2(tail_x - _facing_dir * 10.0, bob_y - 11.0 + sin(_bob_phase) * 2.0),
			Vector2(tail_x - _facing_dir * 7.0, bob_y + 4.0),
		])
		draw_colored_polygon(tail_pts, Color(0.26, 0.16, 0.08, 0.96))

	# Eyes / facing indicator
	var eye_offset_x: float = _facing_dir * 6.5
	draw_circle(Vector2(eye_offset_x - 3.5, bob_y + 2.0), 2.6, Color(0.10, 0.10, 0.14, 1.0))
	draw_circle(Vector2(eye_offset_x + 3.5, bob_y + 2.0), 2.6, Color(0.10, 0.10, 0.14, 1.0))

	# Bold home-direction arrow above carrier
	if _is_carrier:
		var home_dir: float = -1.0 if _side == MatchTypes.Side.LEFT else 1.0
		var ay: float = -r - 26.0 + sin(_bob_phase * 1.6) * 2.0
		var arrow_pts := PackedVector2Array([
			Vector2(home_dir * 21.0, ay),
			Vector2(-home_dir * 10.0, ay - 12.0),
			Vector2(-home_dir * 4.0, ay),
			Vector2(-home_dir * 10.0, ay + 12.0),
		])
		draw_colored_polygon(arrow_pts, body_color)
		draw_polyline(PackedVector2Array([arrow_pts[0], arrow_pts[1], arrow_pts[2], arrow_pts[3], arrow_pts[0]]), Color.WHITE, 2.5)
	elif _is_pursuer_target:
		# Sharp target diamond above pursuer
		var py: float = -r - 20.0
		var diamond := PackedVector2Array([
			Vector2(0, py - 8),
			Vector2(8, py),
			Vector2(0, py + 8),
			Vector2(-8, py),
		])
		draw_colored_polygon(diamond, GameConfig.COLOR_TAG_ALERT)
		draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color.WHITE, 1.8)
