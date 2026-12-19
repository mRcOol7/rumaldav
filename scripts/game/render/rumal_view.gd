class_name RumalView
extends Node2D

## Renders the scarlet Indian cotton handkerchief using the supplied rumal_art AtlasTextures.
## Strictly shows ONLY ONE rumal state at a time:
##   - rumal_ground.tres when lying free in the centre circle
##   - rumal_held.tres   when attached to the carrier's moving hand anchor
##   - rumal_wave.tres   during round/match victory celebration
## Keeps physics grab radius strictly tied to GameConfig.GRAB_RADIUS (4.0 u).

var _is_carried: bool = false
var _is_victory_wave: bool = false
var _any_in_range: bool = false
var _flutter_time: float = 0.0
var _grab_radius_px: float = GameConfig.GRAB_RADIUS * GameConfig.RENDER_SCALE
var _pickup_pop: float = 0.0

var _tex_ground: Texture2D = null
var _tex_held: Texture2D = null
var _tex_wave: Texture2D = null
var _tex_sparkle: Texture2D = null


func _ready() -> void:
	_tex_ground = _load_tex("res://rumal_art/effects/rumal_ground.tres")
	_tex_held = _load_tex("res://rumal_art/effects/rumal_held.tres")
	_tex_wave = _load_tex("res://rumal_art/effects/rumal_wave.tres")
	_tex_sparkle = _load_tex("res://rumal_art/effects/sparkle.tres")
	queue_redraw()


func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func set_grab_radius(world_radius: float) -> void:
	_grab_radius_px = world_radius * GameConfig.RENDER_SCALE


func set_victory_wave(enabled: bool) -> void:
	_is_victory_wave = enabled


func trigger_pickup_pop() -> void:
	_pickup_pop = 1.0


func apply_snapshot(
	snapshot: MatchTypes.SimulationSnapshot,
	carrier_hand_pos: Vector2,
	delta: float
) -> void:
	if snapshot == null:
		return

	_flutter_time += delta * 5.2
	if _pickup_pop > 0.0:
		_pickup_pop = maxf(0.0, _pickup_pop - delta * 3.5)

	_is_carried = (snapshot.carrier_side != MatchTypes.Side.NONE)
	_any_in_range = false
	for r in snapshot.runners:
		if r.in_grab_range:
			_any_in_range = true
			break

	if _is_carried:
		global_position = carrier_hand_pos
		rotation = sin(_flutter_time * 2.8) * 0.22
	else:
		position = GameConfig.world_to_canvas(snapshot.rumal_position)
		rotation = sin(_flutter_time * 0.85) * 0.04

	queue_redraw()


func _draw() -> void:
	var pop_scale: float = 1.0 + sin(_pickup_pop * PI) * 0.28
	var pulse: float = 0.55 + 0.45 * sin(_flutter_time * 2.4)

	# Grab radius hint ring (matches exact physics radius when free)
	if not _is_carried:
		var ring_col: Color = (
			Color(GameConfig.COLOR_GRAB_READY.r, GameConfig.COLOR_GRAB_READY.g, GameConfig.COLOR_GRAB_READY.b, 0.55 + 0.40 * pulse)
			if _any_in_range
			else Color(1.0, 0.98, 0.92, 0.28)
		)
		draw_arc(Vector2.ZERO, _grab_radius_px, 0.0, TAU, 48, ring_col, 4.0 if _any_in_range else 2.0)

		# Sparkle AtlasTexture glow above free rumal
		if _tex_sparkle != null:
			var sp_sz: float = 42.0 + pulse * 10.0
			draw_texture_rect(_tex_sparkle, Rect2(Vector2(-sp_sz * 0.5, -52.0 - pulse * 5.0), Vector2(sp_sz, sp_sz)), false, Color(1, 1, 1, 0.65 + 0.35 * pulse))

		# Soft contact shadow on ground
		draw_set_transform(Vector2(2.0, 12.0), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 30.0, Color(0.20, 0.12, 0.05, 0.32))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Select strictly ONE rumal AtlasTexture
	var active_tex: Texture2D
	if _is_victory_wave and _tex_wave != null:
		active_tex = _tex_wave
	elif _is_carried and _tex_held != null:
		active_tex = _tex_held
	else:
		active_tex = _tex_ground

	if active_tex != null:
		var target_size: float = (84.0 if not _is_carried else 56.0) * pop_scale
		var tex_w: float = float(active_tex.get_width())
		var tex_h: float = float(active_tex.get_height())
		var scale_f: float = target_size / maxf(1.0, maxf(tex_w, tex_h))
		var draw_sz := Vector2(tex_w * scale_f, tex_h * scale_f)
		draw_texture_rect(active_tex, Rect2(-draw_sz * 0.5, draw_sz), false)
	else:
		var half: float = (20.0 if not _is_carried else 14.0) * pop_scale
		draw_rect(Rect2(-half, -half, half * 2.0, half * 2.0), GameConfig.COLOR_RUMAL_RED)
