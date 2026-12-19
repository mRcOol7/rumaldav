class_name RunnerView
extends Node2D

## Integrates the ChatGPT 8-frame running sprite sheets via AnimatedSprite2D
## synced to movement speed, while preserving CharacterRig2D as a live fallback toggle.
## Uses rumal_art AtlasTextures for arena-aware footstep dust/splash VFX.

@export var participant_id: String = "aarav"
@onready var rig: CharacterRig2D = $CharacterRig
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hand_anchor: Marker2D = $HandAnchor

const CHATGPT_SPRITE_SCALE: Vector2 = Vector2(0.42, 0.42)

# Per-frame front-fist anchor offsets for the 8-frame carry clip (right-facing; flipped X when facing left)
const CARRY_HAND_OFFSETS: Array[Vector2] = [
	Vector2(34.0, -58.0),
	Vector2(30.0, -54.0),
	Vector2(32.0, -60.0),
	Vector2(36.0, -66.0),
	Vector2(34.0, -58.0),
	Vector2(30.0, -54.0),
	Vector2(32.0, -60.0),
	Vector2(36.0, -66.0),
]

enum VisualMode {
	CHATGPT = 0,
	RIG = 1,
	HYBRID = 2,
}

var visual_mode: int = VisualMode.CHATGPT
var use_articulated_rig: bool = false  # Kept synced for compatibility
var is_wet_arena: bool = false
var _shadow_scale: float = 1.0
var _tag_impact_timer: float = 0.0

var _is_blue: bool = true
var _side: int = MatchTypes.Side.LEFT
var _is_carrier: bool = false
var _is_pursuer_target: bool = false
var _in_grab_range: bool = false
var _miss_cooldown_ticks: int = 0
var _fake_grab_ticks: int = 0
var _tag_eligible: bool = false
var _facing_dir: float = 1.0
var _override_anim: String = ""
var _override_timer: float = 0.0
var _current_anim: String = "idle"
var _burst_timer: float = 0.0
var _burst_color: Color = Color.WHITE
var _dust_spawn_timer: float = 0.0
var _dust_puffs: Array[Dictionary] = []

var _tex_dust: Texture2D = null
var _tex_splash: Texture2D = null


func _ready() -> void:
	_is_blue = (participant_id == MatchController.PARTICIPANT_A_ID)
	if ResourceLoader.exists("res://rumal_art/effects/dust.tres"):
		_tex_dust = load("res://rumal_art/effects/dust.tres") as Texture2D
	if ResourceLoader.exists("res://rumal_art/effects/splash.tres"):
		_tex_splash = load("res://rumal_art/effects/splash.tres") as Texture2D
	_configure_visuals()
	queue_redraw()


func set_participant(id: String) -> void:
	participant_id = id
	_is_blue = (participant_id == MatchController.PARTICIPANT_A_ID)
	_configure_visuals()
	queue_redraw()


func set_use_articulated_rig(enabled: bool) -> void:
	visual_mode = VisualMode.RIG if enabled else VisualMode.CHATGPT
	use_articulated_rig = enabled
	_configure_visuals()


func set_visual_mode(mode: int) -> void:
	visual_mode = mode % 3
	use_articulated_rig = (visual_mode == VisualMode.RIG)
	_configure_visuals()


func trigger_tag_impact() -> void:
	_tag_impact_timer = 0.36
	trigger_burst(GameConfig.COLOR_TAG_ALERT)


func _configure_visuals() -> void:
	var char_key: String = "aarav" if _is_blue else "kavya"
	var has_sprites: bool = CharacterAnimator.has_all_core_assets(char_key)
	var show_rig: bool = use_articulated_rig or not has_sprites

	if rig != null:
		rig.is_blue = _is_blue
		rig.visible = show_rig
	if sprite != null:
		if has_sprites:
			sprite.sprite_frames = CharacterAnimator.build_sprite_frames(char_key)
			sprite.scale = CHATGPT_SPRITE_SCALE
			sprite.centered = true
			sprite.offset = Vector2(0, -142)
		sprite.visible = not show_rig


func trigger_burst(color: Color) -> void:
	_burst_color = color
	_burst_timer = 0.42


func trigger_anim_override(anim_name: String, duration: float) -> void:
	_override_anim = anim_name
	_override_timer = duration
	_current_anim = anim_name


func clear_anim_override() -> void:
	_override_anim = ""
	_override_timer = 0.0


func get_current_anim_name() -> String:
	return _current_anim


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

	var default_facing: float = 1.0 if _side == MatchTypes.Side.LEFT else -1.0
	if absf(runner.velocity.x) > 0.8:
		_facing_dir = 1.0 if runner.velocity.x > 0.0 else -1.0
	else:
		_facing_dir = default_facing

	var speed: float = runner.velocity.length()
	if speed > 2.0:
		_dust_spawn_timer -= delta
		var cadence: float = clampf(0.14 - (speed / 22.0) * 0.06, 0.07, 0.14)
		if _dust_spawn_timer <= 0.0:
			_dust_spawn_timer = cadence
			_spawn_dust_puff(runner.velocity)

	if _override_timer > 0.0:
		_override_timer = maxf(0.0, _override_timer - delta)
		if _override_timer <= 0.0:
			_override_anim = ""

	if not _override_anim.is_empty():
		_current_anim = _override_anim
	elif _fake_grab_ticks > 0:
		_current_anim = "fake_grab"
	elif _is_carrier:
		_current_anim = "carry"
	elif speed > 1.5:
		var abs_x: float = absf(runner.velocity.x)
		var abs_y: float = absf(runner.velocity.y)
		if not showing_rig_check() and abs_y > abs_x * 1.45 and sprite != null and sprite.sprite_frames != null:
			if runner.velocity.y < 0.0 and sprite.sprite_frames.has_animation("run_up"):
				_current_anim = "run_up"
			elif runner.velocity.y > 0.0 and sprite.sprite_frames.has_animation("run_down"):
				_current_anim = "run_down"
			else:
				_current_anim = "run"
		else:
			_current_anim = "run"
	else:
		_current_anim = "idle"

	var showing_rig: bool = showing_rig_check()
	if showing_rig:
		rig.update_pose(runner.velocity, _current_anim, _is_carrier, default_facing, delta)
		if hand_anchor != null:
			hand_anchor.position = rig.get_hand_anchor_local()
	elif sprite != null:
		# Mirror side poses only; never mirror front/back vertical running clips
		if _current_anim == "run_up" or _current_anim == "run_down":
			sprite.flip_h = false
		else:
			sprite.flip_h = (_facing_dir < 0.0)

		if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(_current_anim):
			if sprite.animation != _current_anim:
				sprite.play(_current_anim)
			if _current_anim == "run" or _current_anim == "run_up" or _current_anim == "run_down" or _current_anim == "carry":
				sprite.speed_scale = clampf(speed / GameConfig.FREE_SPEED, 0.25, 1.35)
			else:
				sprite.speed_scale = 1.0
		if hand_anchor != null:
			if _current_anim == "carry":
				var f_idx: int = posmod(sprite.frame, CARRY_HAND_OFFSETS.size())
				var base_off: Vector2 = CARRY_HAND_OFFSETS[f_idx]
				hand_anchor.position = Vector2(base_off.x * _facing_dir, base_off.y)
			elif _fake_grab_ticks > 0:
				hand_anchor.position = Vector2(_facing_dir * 46.0, -56.0)
			else:
				hand_anchor.position = Vector2(_facing_dir * 34.0, -56.0)

	if _burst_timer > 0.0:
		_burst_timer = maxf(0.0, _burst_timer - delta)
	if _tag_impact_timer > 0.0:
		_tag_impact_timer = maxf(0.0, _tag_impact_timer - delta)

	# Synchronise contact shadow size with airborne flight frames (3 & 7)
	if not showing_rig and sprite != null and (_current_anim == "run" or _current_anim == "carry"):
		var is_flight: bool = (sprite.frame == 3 or sprite.frame == 7)
		_shadow_scale = lerpf(_shadow_scale, 0.78 if is_flight else 1.0, clampf(delta * 14.0, 0.0, 1.0))
		if visual_mode == VisualMode.HYBRID:
			# Hybrid mode adds subtle forward run lean & gentle plant compression without horizontal stretching
			sprite.rotation = clampf(runner.velocity.x * 0.0045, -0.09, 0.09)
			var plant_y: float = 0.96 if (sprite.frame == 1 or sprite.frame == 5) else 1.0
			sprite.scale = Vector2(CHATGPT_SPRITE_SCALE.x, CHATGPT_SPRITE_SCALE.y * plant_y)
		else:
			sprite.rotation = 0.0
			sprite.scale = CHATGPT_SPRITE_SCALE
	else:
		_shadow_scale = lerpf(_shadow_scale, 1.0, clampf(delta * 10.0, 0.0, 1.0))
		if sprite != null:
			sprite.rotation = 0.0
			sprite.scale = CHATGPT_SPRITE_SCALE

	var moved_delta: Vector2 = position - prev_pos
	var alive: Array[Dictionary] = []
	for p in _dust_puffs:
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) < float(p["life"]):
			p["pos"] = (p["pos"] as Vector2) - moved_delta + (p["vel"] as Vector2) * delta
			alive.append(p)
	_dust_puffs = alive

	queue_redraw()


func _spawn_dust_puff(vel: Vector2) -> void:
	if _dust_puffs.size() > 14:
		_dust_puffs.pop_front()
	var back_dir: Vector2 = -vel.normalized() if vel.length_squared() > 0.1 else Vector2(-_facing_dir, 0.0)
	_dust_puffs.append({
		"pos": Vector2(back_dir.x * 18.0 + randf_range(-5.0, 5.0), -2.0 + randf_range(-3.0, 3.0)),
		"vel": back_dir * randf_range(20.0, 42.0) + Vector2(0.0, randf_range(-10.0, 4.0)),
		"age": 0.0,
		"life": randf_range(0.28, 0.44),
		"size": randf_range(16.0, 26.0),
	})


func showing_rig_check() -> bool:
	return rig != null and rig.visible


func get_hand_global_position() -> Vector2:
	if hand_anchor != null:
		return hand_anchor.global_position
	return global_position + Vector2(_facing_dir * 34.0, -56.0)


func _draw() -> void:
	var body_color: Color = GameConfig.COLOR_BLUE_TEAM if _is_blue else GameConfig.COLOR_GOLD_TEAM
	var fx_tex: Texture2D = _tex_splash if is_wet_arena and _tex_splash != null else _tex_dust

	# Arena-aware dust/splash AtlasTexture VFX behind feet
	for p in _dust_puffs:
		var t: float = float(p["age"]) / float(p["life"])
		var alpha: float = (1.0 - t) * 0.72
		var sz: float = float(p["size"]) * (0.7 + t * 0.9)
		var pos: Vector2 = p["pos"] as Vector2
		if fx_tex != null:
			draw_texture_rect(fx_tex, Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(1, 1, 1, alpha))
		else:
			draw_circle(pos, sz * 0.35, Color(0.99, 0.94, 0.82, alpha))

	# Natural ground contact shadow directly beneath feet (synced to flight frames!)
	var sh_alpha: float = 0.24 + 0.14 * _shadow_scale
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(_shadow_scale, 0.34 * _shadow_scale))
	draw_circle(Vector2.ZERO, 28.0, Color(0.18, 0.11, 0.05, sh_alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Crisp team base ring so overlapping runners never visually merge (zero physical blocking)
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.38))
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 28, Color(body_color.r, body_color.g, body_color.b, 0.42), 2.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Tag impact starburst rays on successful contact
	if _tag_impact_timer > 0.0:
		var it: float = 1.0 - (_tag_impact_timer / 0.36)
		var ray_alpha: float = (1.0 - it) * 0.95
		for i in range(8):
			var ang: float = (TAU / 8.0) * float(i) + 0.2
			var p_in := Vector2(cos(ang), sin(ang)) * (18.0 + it * 18.0) + Vector2(0, -52)
			var p_out := Vector2(cos(ang), sin(ang)) * (36.0 + it * 34.0) + Vector2(0, -52)
			draw_line(p_in, p_out, Color(1.0, 0.92, 0.25, ray_alpha), 3.6 * (1.0 - it * 0.5))

	# Ready-to-grab ring under feet
	if _in_grab_range and _miss_cooldown_ticks == 0:
		draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.40))
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 36, GameConfig.COLOR_GRAB_READY, 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Carrier ring under feet
	if _is_carrier:
		var ring_col: Color = GameConfig.COLOR_TAG_ALERT if _tag_eligible else Color(1.0, 0.92, 0.28, 0.95)
		draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.40))
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 36, ring_col, 5.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Visual fake-grab ring at hand reach
	if _fake_grab_ticks > 0 and hand_anchor != null:
		var ft: float = float(_fake_grab_ticks) / float(GameConfig.FAKE_GRAB_ANIM_TICKS)
		draw_arc(hand_anchor.position, 11.0 + (1.0 - ft) * 7.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, ft * 0.85), 3.0)

	# Miss cooldown arc
	if _miss_cooldown_ticks > 0:
		var ratio: float = float(_miss_cooldown_ticks) / float(GameConfig.MISS_COOLDOWN_TICKS)
		draw_arc(Vector2(0, -118), 11.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 24, Color(0.96, 0.96, 0.98, 0.92), 3.5)

	# Pickup / tag burst ring
	if _burst_timer > 0.0:
		var bt: float = 1.0 - (_burst_timer / 0.42)
		draw_arc(Vector2(0, -56), 26.0 + bt * 48.0, 0.0, TAU, 36, Color(_burst_color.r, _burst_color.g, _burst_color.b, (1.0 - bt) * 0.95), 5.0 * (1.0 - bt))

	# Home-direction arrow above carrier
	if _is_carrier:
		var home_dir: float = -1.0 if _side == MatchTypes.Side.LEFT else 1.0
		var ay: float = -126.0
		var arrow_pts := PackedVector2Array([
			Vector2(home_dir * 20.0, ay),
			Vector2(-home_dir * 10.0, ay - 10.0),
			Vector2(-home_dir * 4.0, ay),
			Vector2(-home_dir * 10.0, ay + 10.0),
		])
		draw_colored_polygon(arrow_pts, body_color)
		draw_polyline(PackedVector2Array([arrow_pts[0], arrow_pts[1], arrow_pts[2], arrow_pts[3], arrow_pts[0]]), Color.WHITE, 2.4)
	elif _is_pursuer_target:
		var py: float = -124.0
		var diamond := PackedVector2Array([
			Vector2(0, py - 8),
			Vector2(8, py),
			Vector2(0, py + 8),
			Vector2(-8, py),
		])
		draw_colored_polygon(diamond, GameConfig.COLOR_TAG_ALERT)
		draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color.WHITE, 1.8)
