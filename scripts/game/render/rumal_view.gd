class_name RumalView
extends Node2D

## Renders the detailed red Indian cotton handkerchief (rumal) using the generated
## transparent sprite (`assets/art/ui/rumal.png`), with procedural vector fallback.
## Keeps the physics grab radius strictly tied to GameConfig.GRAB_RADIUS (4.0 u).

var _is_carried: bool = false
var _any_in_range: bool = false
var _flutter_time: float = 0.0
var _grab_radius_px: float = GameConfig.GRAB_RADIUS * GameConfig.RENDER_SCALE
var _pickup_pop: float = 0.0
var _rumal_tex: Texture2D = null


func _ready() -> void:
	if ResourceLoader.exists("res://assets/art/ui/rumal.png"):
		_rumal_tex = load("res://assets/art/ui/rumal.png") as Texture2D
	queue_redraw()


func set_grab_radius(world_radius: float) -> void:
	_grab_radius_px = world_radius * GameConfig.RENDER_SCALE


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
		rotation = sin(_flutter_time * 2.6) * 0.24
	else:
		position = GameConfig.world_to_canvas(snapshot.rumal_position)
		rotation = sin(_flutter_time * 0.85) * 0.05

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

		# Golden sparkle rays above free rumal
		for i in range(5):
			var ang: float = -PI * 0.5 + float(i - 2) * 0.28
			var inner: float = 34.0 + pulse * 3.0
			var outer: float = inner + 11.0 + pulse * 4.0
			draw_line(
				Vector2(cos(ang), sin(ang)) * inner,
				Vector2(cos(ang), sin(ang)) * outer,
				Color(1.0, 0.90, 0.26, 0.60 + 0.35 * pulse),
				2.8
			)

		# Soft contact shadow on sandy ground
		draw_set_transform(Vector2(2.0, 12.0), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 30.0, Color(0.24, 0.14, 0.05, 0.30))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _rumal_tex != null:
		var target_size: float = (84.0 if not _is_carried else 50.0) * pop_scale
		var tex_w: float = float(_rumal_tex.get_width())
		var tex_h: float = float(_rumal_tex.get_height())
		var scale_f: float = target_size / maxf(1.0, maxf(tex_w, tex_h))
		var draw_sz := Vector2(tex_w * scale_f, tex_h * scale_f)
		draw_texture_rect(_rumal_tex, Rect2(-draw_sz * 0.5, draw_sz), false)
	else:
		# Vector fallback if texture missing
		var half: float = (20.0 if not _is_carried else 14.0) * pop_scale
		var pts := PackedVector2Array([
			Vector2(0, -half * 0.85),
			Vector2(half * 1.05, 0),
			Vector2(half * 0.15, half * 0.88),
			Vector2(-half * 1.02, half * 0.12),
		])
		draw_colored_polygon(pts, GameConfig.COLOR_RUMAL_RED)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), GameConfig.COLOR_RUMAL_BORDER, 2.2)
