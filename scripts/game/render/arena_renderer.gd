class_name ArenaRenderer
extends Node2D

## Renders the school playground court using the exact coordinates from GameConfig.
## Warm sunlit palette inspired by the reference layout while keeping chalk lines
## aligned 1:1 with the deterministic simulation boundaries.

var side_a: int = MatchTypes.Side.LEFT
var show_debug: bool = false
var _last_snapshot: MatchTypes.SimulationSnapshot = null
var _flash_alpha: float = 0.0
var _flash_color: Color = Color.WHITE


func set_side_a(p_side_a: int) -> void:
	if side_a != p_side_a:
		side_a = p_side_a
		queue_redraw()


func set_debug_visible(enabled: bool) -> void:
	if show_debug != enabled:
		show_debug = enabled
		queue_redraw()


func trigger_flash(color: Color, intensity: float = 0.28) -> void:
	_flash_color = color
	_flash_alpha = intensity


func update_snapshot(snapshot: MatchTypes.SimulationSnapshot, delta: float = 0.0) -> void:
	_last_snapshot = snapshot
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 1.4)
	if show_debug or _flash_alpha > 0.0:
		queue_redraw()


func _draw() -> void:
	var w: float = GameConfig.FIELD_WIDTH * GameConfig.RENDER_SCALE
	var h: float = GameConfig.FIELD_HEIGHT * GameConfig.RENDER_SCALE
	var left_home_px: float = GameConfig.LEFT_HOME_X * GameConfig.RENDER_SCALE
	var right_home_px: float = GameConfig.RIGHT_HOME_X * GameConfig.RENDER_SCALE
	var center_px: Vector2 = GameConfig.world_to_canvas(GameConfig.RUMAL_START_POS)
	var center_r_px: float = GameConfig.CENTER_CIRCLE_RADIUS * GameConfig.RENDER_SCALE

	# Outer warm dirt apron framing the court
	draw_rect(Rect2(-220, -160, w + 440, h + 320), GameConfig.COLOR_APRON)

	# Soft court shadow bevel
	draw_rect(Rect2(-8, -8, w + 16, h + 16), Color(0.32, 0.22, 0.12, 0.35))

	# Main sunlit sandy court
	draw_rect(Rect2(0, 0, w, h), GameConfig.COLOR_SAND)

	# Subtle sandy ground grain lines for visual depth
	for i in range(1, 10):
		var band_y: float = (h / 10.0) * float(i)
		var alpha: float = 0.11 if (i % 2 == 0) else 0.06
		draw_line(Vector2(0, band_y), Vector2(w, band_y), Color(GameConfig.COLOR_SAND_DARK.r, GameConfig.COLOR_SAND_DARK.g, GameConfig.COLOR_SAND_DARK.b, alpha), 3.0)

	# Safe-zone subtle tints behind home lines
	var left_color: Color = GameConfig.COLOR_BLUE_TEAM if side_a == MatchTypes.Side.LEFT else GameConfig.COLOR_GOLD_TEAM
	var right_color: Color = GameConfig.COLOR_GOLD_TEAM if side_a == MatchTypes.Side.LEFT else GameConfig.COLOR_BLUE_TEAM

	draw_rect(Rect2(0, 0, left_home_px, h), Color(left_color.r, left_color.g, left_color.b, 0.16))
	draw_rect(Rect2(right_home_px, 0, w - right_home_px, h), Color(right_color.r, right_color.g, right_color.b, 0.16))

	# Crisp white chalk perimeter
	draw_rect(Rect2(0, 0, w, h), GameConfig.COLOR_CHALK, false, 6.0)

	# Subtle centre line + crisp chalk centre circle
	draw_line(Vector2(center_px.x, 0), Vector2(center_px.x, h), Color(GameConfig.COLOR_CHALK.r, GameConfig.COLOR_CHALK.g, GameConfig.COLOR_CHALK.b, 0.30), 3.0)
	draw_arc(center_px, center_r_px, 0.0, TAU, 64, GameConfig.COLOR_CHALK, 5.0)
	draw_arc(center_px, center_r_px + 2.5, 0.0, TAU, 64, Color(1.0, 1.0, 1.0, 0.25), 2.0)

	# Home lines drawn strictly at x = LEFT_HOME_X (100) and x = RIGHT_HOME_X (900)
	draw_line(Vector2(left_home_px, 0), Vector2(left_home_px, h), left_color, 8.0)
	draw_line(Vector2(right_home_px, 0), Vector2(right_home_px, h), right_color, 8.0)

	# Chalk highlight stripes along home lines
	draw_line(Vector2(left_home_px - 4.0, 0), Vector2(left_home_px - 4.0, h), Color(1, 1, 1, 0.35), 2.0)
	draw_line(Vector2(right_home_px + 4.0, 0), Vector2(right_home_px + 4.0, h), Color(1, 1, 1, 0.35), 2.0)

	# Subtle home markers
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var left_txt: String = "YOU" if side_a == MatchTypes.Side.LEFT else "CPU"
		var right_txt: String = "CPU" if side_a == MatchTypes.Side.LEFT else "YOU"
		draw_string(font, Vector2(28, 36), left_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(left_color.r, left_color.g, left_color.b, 0.92))
		draw_string(font, Vector2(right_home_px + 30, 36), right_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(right_color.r, right_color.g, right_color.b, 0.92))

	# Impact flash overlay (grab / tag / escape)
	if _flash_alpha > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha))

	# Optional debug geometry overlay (F3)
	if show_debug and _last_snapshot != null:
		var rumal_px: Vector2 = GameConfig.world_to_canvas(_last_snapshot.rumal_position)
		if _last_snapshot.carrier_side == MatchTypes.Side.NONE:
			draw_arc(rumal_px, GameConfig.GRAB_RADIUS * GameConfig.RENDER_SCALE, 0.0, TAU, 36, Color(0.2, 1.0, 0.4, 0.85), 2.0)
		for r in _last_snapshot.runners:
			var rpx: Vector2 = GameConfig.world_to_canvas(r.position)
			var tag_col: Color = Color(1.0, 0.25, 0.2, 0.85) if _last_snapshot.tag_eligible else Color(1.0, 0.92, 0.2, 0.65)
			if r.is_carrier:
				draw_arc(rpx, 34.0, 0.0, TAU, 32, tag_col, 2.5)
			# Velocity vector line
			if r.velocity.length_squared() > 0.5:
				draw_line(rpx, rpx + r.velocity * 2.2, Color(0.2, 0.95, 1.0, 0.9), 2.5)
