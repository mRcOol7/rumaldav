class_name ArenaRenderer
extends Node2D

## Phase 3 2.5D Playground Environment Renderer.
## Layers:
##   1. School building facade & veranda backdrop strip (above court)
##   2. Seamless hand-painted sandy court texture (exact GameConfig bounds)
##   3. Functional white chalk perimeter, centre circle & blue/gold home lines
##   4. Environment props (neem tree & concrete bench with bags/bottles) strictly outside playfield
##   5. Soft contact shadows + optional F3 debug geometry overlay

var side_a: int = MatchTypes.Side.LEFT
var show_debug: bool = false
var _last_snapshot: MatchTypes.SimulationSnapshot = null
var _flash_alpha: float = 0.0
var _flash_color: Color = Color.WHITE

var _ground_tex: Texture2D = null
var _facade_tex: Texture2D = null
var _neem_tex: Texture2D = null
var _bench_tex: Texture2D = null


func _ready() -> void:
	_ground_tex = _load_optional_tex("res://assets/art/environment/ground_sand.jpg")
	_facade_tex = _load_optional_tex("res://assets/art/environment/school_facade.jpg")
	_neem_tex = _load_optional_tex("res://assets/art/environment/neem_tree.png")
	_bench_tex = _load_optional_tex("res://assets/art/environment/school_bench.png")
	queue_redraw()


func _load_optional_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func set_side_a(p_side_a: int) -> void:
	if side_a != p_side_a:
		side_a = p_side_a
		queue_redraw()


func set_debug_visible(enabled: bool) -> void:
	if show_debug != enabled:
		show_debug = enabled
		queue_redraw()


func trigger_flash(color: Color, intensity: float = 0.24) -> void:
	_flash_color = color
	_flash_alpha = intensity


func update_snapshot(snapshot: MatchTypes.SimulationSnapshot, delta: float = 0.0) -> void:
	_last_snapshot = snapshot
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 1.4)
	if show_debug or _flash_alpha > 0.0:
		queue_redraw()


func _draw() -> void:
	var w: float = GameConfig.FIELD_WIDTH * GameConfig.RENDER_SCALE  # 1000
	var h: float = GameConfig.FIELD_HEIGHT * GameConfig.RENDER_SCALE  # 560
	var left_home_px: float = GameConfig.LEFT_HOME_X * GameConfig.RENDER_SCALE  # 100
	var right_home_px: float = GameConfig.RIGHT_HOME_X * GameConfig.RENDER_SCALE  # 900
	var center_px: Vector2 = GameConfig.world_to_canvas(GameConfig.RUMAL_START_POS)
	var center_r_px: float = GameConfig.CENTER_CIRCLE_RADIUS * GameConfig.RENDER_SCALE

	# Outer sunlit dirt apron filling wide screens cleanly
	var apron_rect := Rect2(-260, -180, w + 520, h + 380)
	if _ground_tex != null:
		draw_texture_rect(_ground_tex, apron_rect, false, Color(0.86, 0.80, 0.72, 1.0))
	else:
		draw_rect(apron_rect, GameConfig.COLOR_APRON)

	# School building facade & veranda strip along top edge (above playfield)
	if _facade_tex != null:
		var facade_rect := Rect2(-220, -175, w + 440, 210)
		draw_texture_rect(_facade_tex, facade_rect, false)
		# Soft warm morning shadow below veranda ledge
		draw_rect(Rect2(-220, 0, w + 440, 28), Color(0.32, 0.20, 0.08, 0.22))

	# Main sunlit sandy court (exact GameConfig physics rectangle: 0..1000 x 0..560)
	if _ground_tex != null:
		draw_texture_rect(_ground_tex, Rect2(0, 0, w, h), false, Color(1.0, 0.98, 0.94, 1.0))
	else:
		draw_rect(Rect2(0, 0, w, h), GameConfig.COLOR_SAND)

	# Subtle safe-zone tint behind each home line
	var left_color: Color = GameConfig.COLOR_BLUE_TEAM if side_a == MatchTypes.Side.LEFT else GameConfig.COLOR_GOLD_TEAM
	var right_color: Color = GameConfig.COLOR_GOLD_TEAM if side_a == MatchTypes.Side.LEFT else GameConfig.COLOR_BLUE_TEAM
	draw_rect(Rect2(0, 0, left_home_px, h), Color(left_color.r, left_color.g, left_color.b, 0.11))
	draw_rect(Rect2(right_home_px, 0, w - right_home_px, h), Color(right_color.r, right_color.g, right_color.b, 0.11))

	# Soft leaf dappling shadows on outer corners only (keeps markings crisp)
	draw_circle(Vector2(20, 30), 90, Color(0.28, 0.18, 0.08, 0.09))
	draw_circle(Vector2(95, 10), 65, Color(0.28, 0.18, 0.08, 0.07))
	draw_circle(Vector2(w - 30, h - 10), 95, Color(0.28, 0.18, 0.08, 0.09))

	# Functional white chalk perimeter (matches exact simulation boundaries)
	draw_rect(Rect2(0, 0, w, h), Color(0.25, 0.16, 0.08, 0.16), false, 9.0)
	draw_rect(Rect2(0, 0, w, h), GameConfig.COLOR_CHALK, false, 6.0)

	# Centre circle & subtle chalk centre mark
	draw_arc(center_px, center_r_px, 0.0, TAU, 64, Color(0.25, 0.16, 0.08, 0.14), 8.0)
	draw_arc(center_px, center_r_px, 0.0, TAU, 64, GameConfig.COLOR_CHALK, 5.5)

	# Functional home lines drawn strictly at x = 100 and x = 900
	draw_line(Vector2(left_home_px, 0), Vector2(left_home_px, h), left_color, 8.5)
	draw_line(Vector2(right_home_px, 0), Vector2(right_home_px, h), right_color, 8.5)
	draw_line(Vector2(left_home_px - 4.0, 0), Vector2(left_home_px - 4.0, h), Color(1, 1, 1, 0.32), 2.0)
	draw_line(Vector2(right_home_px + 4.0, 0), Vector2(right_home_px + 4.0, h), Color(1, 1, 1, 0.32), 2.0)

	# Environment props placed strictly OUTSIDE the active playfield
	if _neem_tex != null:
		# Soft tree cast shadow toward bottom-right
		draw_circle(Vector2(-70, 52), 82, Color(0.24, 0.14, 0.06, 0.24))
		var tree_h: float = 285.0
		var tree_w: float = tree_h * (float(_neem_tex.get_width()) / maxf(1.0, float(_neem_tex.get_height())))
		draw_texture_rect(_neem_tex, Rect2(-tree_w * 0.62, -210, tree_w, tree_h), false)

	if _bench_tex != null:
		draw_rect(Rect2(w - 15, -18, 170, 32), Color(0.24, 0.14, 0.06, 0.22))
		var bench_w: float = 215.0
		var bench_h: float = bench_w * (float(_bench_tex.get_height()) / maxf(1.0, float(_bench_tex.get_width())))
		draw_texture_rect(_bench_tex, Rect2(w - 30, -bench_h + 24, bench_w, bench_h), false)

	# Subtle team home labels near top corners
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var left_txt: String = "YOU" if side_a == MatchTypes.Side.LEFT else "CPU"
		var right_txt: String = "CPU" if side_a == MatchTypes.Side.LEFT else "YOU"
		draw_string(font, Vector2(26, 36), left_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(left_color.r, left_color.g, left_color.b, 0.94))
		draw_string(font, Vector2(right_home_px + 28, 36), right_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(right_color.r, right_color.g, right_color.b, 0.94))

	# Impact flash overlay
	if _flash_alpha > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha))

	# Optional debug overlay (F3)
	if show_debug and _last_snapshot != null:
		var rumal_px: Vector2 = GameConfig.world_to_canvas(_last_snapshot.rumal_position)
		if _last_snapshot.carrier_side == MatchTypes.Side.NONE:
			draw_arc(rumal_px, GameConfig.GRAB_RADIUS * GameConfig.RENDER_SCALE, 0.0, TAU, 36, Color(0.2, 1.0, 0.4, 0.9), 2.5)
		for r in _last_snapshot.runners:
			var rpx: Vector2 = GameConfig.world_to_canvas(r.position)
			var tag_col: Color = Color(1.0, 0.25, 0.2, 0.9) if _last_snapshot.tag_eligible else Color(1.0, 0.92, 0.2, 0.7)
			if r.is_carrier:
				draw_arc(rpx, 32.0, 0.0, TAU, 32, tag_col, 2.5)
			if r.velocity.length_squared() > 0.5:
				draw_line(rpx, rpx + r.velocity * 2.2, Color(0.2, 0.95, 1.0, 0.95), 2.5)
