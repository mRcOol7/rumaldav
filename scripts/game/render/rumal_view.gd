class_name RumalView
extends Node2D

## Renders a highly visible scarlet red bandana-style handkerchief (rumal)
## with white patterned border, folded crease lines, ground shadow and gold sparkles.
## Visual scale is larger than the Phase 1 prototype, while the physics grab radius
## remains strictly controlled by GameConfig.GRAB_RADIUS (4.0 world units = 40 px).

var _is_carried: bool = false
var _any_in_range: bool = false
var _flutter_time: float = 0.0
var _grab_radius_px: float = GameConfig.GRAB_RADIUS * GameConfig.RENDER_SCALE
var _pickup_pop: float = 0.0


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
		rotation = sin(_flutter_time * 2.4) * 0.22
	else:
		position = GameConfig.world_to_canvas(snapshot.rumal_position)
		rotation = sin(_flutter_time * 0.8) * 0.05

	queue_redraw()


func _draw() -> void:
	var visual_scale: float = GameConfig.RUMAL_VISUAL_SCALE
	var half: float = (13.0 if not _is_carried else 11.0) * visual_scale
	var pop_scale: float = 1.0 + sin(_pickup_pop * PI) * 0.28
	half *= pop_scale

	# Grab radius hint ring (always reflects real collision radius)
	if not _is_carried:
		var pulse: float = 0.55 + 0.45 * sin(_flutter_time * 2.4)
		var ring_col: Color = (
			Color(GameConfig.COLOR_GRAB_READY.r, GameConfig.COLOR_GRAB_READY.g, GameConfig.COLOR_GRAB_READY.b, 0.48 + 0.45 * pulse)
			if _any_in_range
			else Color(1.0, 0.98, 0.90, 0.28)
		)
		draw_arc(Vector2.ZERO, _grab_radius_px, 0.0, TAU, 48, ring_col, 4.0 if _any_in_range else 2.0)

		# Golden sparkle rays above free rumal (inspired by reference image)
		for i in range(5):
			var ang: float = -PI * 0.5 + float(i - 2) * 0.28
			var inner: float = half + 6.0 + pulse * 3.0
			var outer: float = inner + 10.0 + pulse * 4.0
			var p1 := Vector2(cos(ang), sin(ang)) * inner
			var p2 := Vector2(cos(ang), sin(ang)) * outer
			draw_line(p1, p2, Color(1.0, 0.90, 0.28, 0.55 + 0.4 * pulse), 2.8)

		# Soft ground shadow
		var shadow_pts := PackedVector2Array([
			Vector2(-half + 4, 8),
			Vector2(half + 4, 12),
			Vector2(half - 6, half * 0.72 + 10),
			Vector2(-half + 10, half * 0.68 + 8),
		])
		draw_colored_polygon(shadow_pts, Color(0.22, 0.14, 0.06, 0.30))

	# Folded bandana diamond shape
	var cloth_pts := PackedVector2Array([
		Vector2(0, -half * 0.85),
		Vector2(half * 1.05, 0),
		Vector2(half * 0.15, half * 0.88),
		Vector2(-half * 1.02, half * 0.12),
	])
	draw_colored_polygon(cloth_pts, GameConfig.COLOR_RUMAL_RED)

	# Darker underside fold for 2.5D depth
	var fold_pts := PackedVector2Array([
		Vector2(-half * 1.02, half * 0.12),
		Vector2(half * 0.15, half * 0.88),
		Vector2(half * 0.62, half * 0.36),
		Vector2(-half * 0.12, half * 0.24),
	])
	draw_colored_polygon(fold_pts, GameConfig.COLOR_RUMAL_DEEP)

	# Crisp white bandana printed border
	var border_pts := PackedVector2Array([
		Vector2(0, -half * 0.66),
		Vector2(half * 0.80, 0),
		Vector2(half * 0.10, half * 0.64),
		Vector2(-half * 0.76, half * 0.08),
		Vector2(0, -half * 0.66),
	])
	draw_polyline(border_pts, GameConfig.COLOR_RUMAL_BORDER, 2.2)

	# Subtle centre dot ornament
	draw_circle(Vector2(0, -half * 0.06), 3.0 * visual_scale * 0.7, Color(1.0, 0.96, 0.92, 0.85))
	draw_circle(Vector2(-half * 0.32, 0.0), 1.8 * visual_scale * 0.7, Color(1.0, 0.96, 0.92, 0.78))
	draw_circle(Vector2(half * 0.32, 0.0), 1.8 * visual_scale * 0.7, Color(1.0, 0.96, 0.92, 0.78))
