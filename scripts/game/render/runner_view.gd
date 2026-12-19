class_name RunnerView
extends Node2D

## Phase 3 Animated Cartoon Character View (Aarav & Kavya).
## Uses AnimatedSprite2D + SpriteFrames supporting all 8 animation states:
##   idle, run, grab, fake_grab, carry, tag, victory, defeat
## Ground pivot is anchored strictly between the feet at `position` (matching physics coordinates).
## Falls back cleanly to a subtle indicator if sprite PNGs are missing.

@export var participant_id: String = "aarav"
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hand_anchor: Marker2D = $HandAnchor

const SPRITE_DISPLAY_SCALE: Vector2 = Vector2(0.46, 0.46)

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
var _override_anim: String = ""
var _override_timer: float = 0.0
var _has_sprites: bool = false
var _current_anim: String = "idle"
var _dust_spawn_timer: float = 0.0
var _dust_puffs: Array[Dictionary] = []


func _ready() -> void:
	_is_blue = (participant_id == MatchController.PARTICIPANT_A_ID)
	_setup_sprite_frames()
	queue_redraw()


func set_participant(id: String) -> void:
	participant_id = id
	_is_blue = (participant_id == MatchController.PARTICIPANT_A_ID)
	_setup_sprite_frames()
	queue_redraw()


func _setup_sprite_frames() -> void:
	if sprite == null:
		return
	var char_key: String = "aarav" if _is_blue else "kavya"
	_has_sprites = CharacterAnimator.has_all_core_assets(char_key)
	if _has_sprites:
		sprite.sprite_frames = CharacterAnimator.build_sprite_frames(char_key)
		sprite.scale = SPRITE_DISPLAY_SCALE
		sprite.centered = true
		# Offset up so bottom-center of 256x256 canvas sits directly on ground pivot (0, 0)
		sprite.offset = Vector2(0, -118)
		sprite.visible = true
		_play_anim("idle")
	else:
		sprite.visible = false


func trigger_burst(color: Color) -> void:
	_burst_color = color
	_burst_timer = 0.42


func trigger_anim_override(anim_name: String, duration: float) -> void:
	_override_anim = anim_name
	_override_timer = duration
	_play_anim(anim_name)


func clear_anim_override() -> void:
	_override_anim = ""
	_override_timer = 0.0


func get_current_anim_name() -> String:
	return _current_anim


func _play_anim(anim_name: String) -> void:
	_current_anim = anim_name
	if sprite != null and _has_sprites and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name:
			sprite.play(anim_name)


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
			_dust_spawn_timer = 0.085
			_spawn_dust_puff(runner.velocity)
	else:
		_bob_phase = 0.0

	if _override_timer > 0.0:
		_override_timer = maxf(0.0, _override_timer - delta)
		if _override_timer <= 0.0:
			_override_anim = ""

	# Select character animation state (all 8 states wired)
	if not _override_anim.is_empty():
		_play_anim(_override_anim)
	elif _fake_grab_ticks > 0:
		_play_anim("fake_grab")
	elif _is_carrier:
		_play_anim("carry")
	elif speed > 2.5:
		_play_anim("run")
	else:
		_play_anim("idle")

	if sprite != null and _has_sprites:
		sprite.flip_h = (_facing_dir < 0.0)
		# Subtle lively squash/stretch & forward run lean (zero foot sliding!)
		var lean: float = clampf(runner.velocity.x * 0.0055, -0.10, 0.10)
		var bounce: float = absf(sin(_bob_phase)) * 0.045 if speed > 2.5 else sin(Time.get_ticks_msec() * 0.004) * 0.015
		sprite.rotation = lean
		sprite.scale = Vector2(SPRITE_DISPLAY_SCALE.x * (1.0 - bounce * 0.35), SPRITE_DISPLAY_SCALE.y * (1.0 + bounce))

	if _burst_timer > 0.0:
		_burst_timer = maxf(0.0, _burst_timer - delta)

	# Update dust puffs in local space
	var moved_delta: Vector2 = position - prev_pos
	var alive: Array[Dictionary] = []
	for p in _dust_puffs:
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) < float(p["life"]):
			p["pos"] = (p["pos"] as Vector2) - moved_delta + (p["vel"] as Vector2) * delta
			alive.append(p)
	_dust_puffs = alive

	# Dynamic hand anchor synced to facing direction & carry stride
	if hand_anchor != null:
		var reach: float = 28.0
		var hy: float = -46.0
		if _fake_grab_ticks > 0:
			reach += sin((float(_fake_grab_ticks) / float(GameConfig.FAKE_GRAB_ANIM_TICKS)) * PI) * 14.0
		elif _is_carrier:
			reach = 26.0
			hy = -48.0 + sin(_bob_phase) * 3.0
		hand_anchor.position = Vector2(_facing_dir * reach, hy)

	queue_redraw()


func _spawn_dust_puff(vel: Vector2) -> void:
	if _dust_puffs.size() > 14:
		_dust_puffs.pop_front()
	var back_dir: Vector2 = -vel.normalized() if vel.length_squared() > 0.1 else Vector2(-_facing_dir, 0.0)
	_dust_puffs.append({
		"pos": Vector2(back_dir.x * 16.0 + randf_range(-4.0, 4.0), -2.0 + randf_range(-3.0, 3.0)),
		"vel": back_dir * randf_range(18.0, 36.0) + Vector2(0.0, randf_range(-10.0, 4.0)),
		"age": 0.0,
		"life": randf_range(0.28, 0.44),
		"size": randf_range(5.5, 9.5),
	})


func get_hand_global_position() -> Vector2:
	if hand_anchor != null:
		return hand_anchor.global_position
	return global_position + Vector2(_facing_dir * 26.0, -48.0)


func _draw() -> void:
	var body_color: Color = GameConfig.COLOR_BLUE_TEAM if _is_blue else GameConfig.COLOR_GOLD_TEAM

	# Running dust puffs behind feet
	for p in _dust_puffs:
		var t: float = float(p["age"]) / float(p["life"])
		var alpha: float = (1.0 - t) * 0.58
		var sz: float = float(p["size"]) * (0.7 + t * 1.15)
		draw_circle(p["pos"] as Vector2, sz, Color(0.99, 0.94, 0.82, alpha))

	# Ground contact shadow directly beneath feet (pivot 0, 0)
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 24.0, Color(0.22, 0.14, 0.06, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Ready-to-grab ring under feet
	if _in_grab_range and _miss_cooldown_ticks == 0:
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 36, GameConfig.COLOR_GRAB_READY, 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Carrier team ring under feet (gold during grace, red when taggable)
	if _is_carrier:
		var ring_col: Color = GameConfig.COLOR_TAG_ALERT if _tag_eligible else Color(1.0, 0.92, 0.28, 0.95)
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, 32.0, 0.0, TAU, 36, ring_col, 5.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Visual fake-grab ring
	if _fake_grab_ticks > 0:
		var ft: float = float(_fake_grab_ticks) / float(GameConfig.FAKE_GRAB_ANIM_TICKS)
		var reach_offset := Vector2(_facing_dir * (26.0 + sin(ft * PI) * 14.0), -36.0)
		draw_arc(reach_offset, 10.0 + (1.0 - ft) * 6.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, ft * 0.85), 3.0)

	# Miss cooldown arc
	if _miss_cooldown_ticks > 0:
		var ratio: float = float(_miss_cooldown_ticks) / float(GameConfig.MISS_COOLDOWN_TICKS)
		draw_arc(Vector2(0, -108), 12.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 24, Color(0.95, 0.95, 0.95, 0.92), 3.5)

	# Pickup / tag burst ring
	if _burst_timer > 0.0:
		var bt: float = 1.0 - (_burst_timer / 0.42)
		draw_arc(Vector2(0, -48), 22.0 + bt * 44.0, 0.0, TAU, 36, Color(_burst_color.r, _burst_color.g, _burst_color.b, (1.0 - bt) * 0.95), 5.0 * (1.0 - bt))

	# Fallback placeholder circle if sprites aren't imported yet
	if not _has_sprites:
		draw_circle(Vector2(0, -24), 20.0, body_color)
		draw_arc(Vector2(0, -24), 20.0, 0.0, TAU, 28, Color.WHITE, 2.5)

	# Bold home-direction arrow floating cleanly above carrier's head
	if _is_carrier:
		var home_dir: float = -1.0 if _side == MatchTypes.Side.LEFT else 1.0
		var ay: float = -114.0 + sin(_bob_phase * 1.6) * 2.5
		var arrow_pts := PackedVector2Array([
			Vector2(home_dir * 20.0, ay),
			Vector2(-home_dir * 10.0, ay - 11.0),
			Vector2(-home_dir * 4.0, ay),
			Vector2(-home_dir * 10.0, ay + 11.0),
		])
		draw_colored_polygon(arrow_pts, body_color)
		draw_polyline(PackedVector2Array([arrow_pts[0], arrow_pts[1], arrow_pts[2], arrow_pts[3], arrow_pts[0]]), Color.WHITE, 2.5)
	elif _is_pursuer_target:
		var py: float = -112.0
		var diamond := PackedVector2Array([
			Vector2(0, py - 8),
			Vector2(8, py),
			Vector2(0, py + 8),
			Vector2(-8, py),
		])
		draw_colored_polygon(diamond, GameConfig.COLOR_TAG_ALERT)
		draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color.WHITE, 1.8)
