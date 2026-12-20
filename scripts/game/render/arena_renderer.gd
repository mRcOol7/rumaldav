class_name ArenaRenderer
extends Node2D

## Integrates the 6 supplied rumal_art arenas (one loaded at a time to save Android VRAM):
##   school (default), village, society, beach, monsoon, stadium
## Aligns each arena's scenery strip cleanly along the top edge of the playable court,
## disables old facade/ground textures, keeps chalk & home lines dynamically rendered
## from live GameConfig coordinates, and places AtlasTexture props around the perimeter.

const ARENA_IDS: Array[String] = ["school", "village", "society", "beach", "monsoon", "stadium"]
const ARENA_LABELS: Dictionary = {
	"school": "School Playground",
	"village": "Village Courtyard",
	"society": "Housing Society",
	"beach": "Beach Shore",
	"monsoon": "Monsoon Rain",
	"stadium": "Night Stadium",
}

var current_arena_id: String = "school"
var side_a: int = MatchTypes.Side.LEFT
var opponent_label := "CPU"
var player_is_blue: bool = true
var show_debug: bool = false
var practice_target_world: Vector2 = Vector2(-1, -1)

var _last_snapshot: MatchTypes.SimulationSnapshot = null
var _flash_alpha: float = 0.0
var _flash_color: Color = Color.WHITE
var _env_time: float = 0.0

# Currently loaded arena texture (one at a time per ANTIGRAVITY.md!)
var _arena_tex: Texture2D = null

# AtlasTexture perimeter props
var _prop_neem: Texture2D = null
var _prop_bench: Texture2D = null
var _prop_bag_blue: Texture2D = null
var _prop_bag_purple: Texture2D = null
var _prop_bottle: Texture2D = null
var _prop_bell: Texture2D = null
var _prop_flowers: Texture2D = null
var _prop_shrub: Texture2D = null
var _fx_leaf: Texture2D = null

var _leaves: Array[Dictionary] = []


func _ready() -> void:
	_prop_neem = _load_tex("res://rumal_art/props/neem_tree.tres")
	_prop_bench = _load_tex("res://rumal_art/props/bench.tres")
	_prop_bag_blue = _load_tex("res://rumal_art/props/bag_blue.tres")
	_prop_bag_purple = _load_tex("res://rumal_art/props/bag_purple.tres")
	_prop_bottle = _load_tex("res://rumal_art/props/bottle.tres")
	_prop_bell = _load_tex("res://rumal_art/props/bell.tres")
	_prop_flowers = _load_tex("res://rumal_art/props/flowers.tres")
	_prop_shrub = _load_tex("res://rumal_art/props/shrub.tres")
	_fx_leaf = _load_tex("res://rumal_art/effects/leaf.tres")

	load_arena("school")

	# Seed a few gentle falling leaves near the neem tree
	for i in range(4):
		_leaves.append({
			"pos": Vector2(randf_range(-100, 140), randf_range(-140, 220)),
			"speed": randf_range(16.0, 28.0),
			"phase": randf_range(0.0, TAU),
		})


func load_arena(arena_id: String) -> void:
	if not ARENA_IDS.has(arena_id):
		arena_id = "school"
	current_arena_id = arena_id
	# Release previous texture reference so only one large arena texture stays resident
	_arena_tex = null
	var path: String = "res://rumal_art/arenas/%s.png" % arena_id
	if ResourceLoader.exists(path):
		_arena_tex = load(path) as Texture2D
	queue_redraw()


func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func set_side_a(p_side_a: int) -> void:
	if side_a != p_side_a:
		side_a = p_side_a
		queue_redraw()


func set_player_is_blue(is_blue: bool) -> void:
	if player_is_blue != is_blue:
		player_is_blue = is_blue
		queue_redraw()


func set_debug_visible(enabled: bool) -> void:
	if show_debug != enabled:
		show_debug = enabled
		queue_redraw()


func set_practice_target(world_pos: Vector2) -> void:
	practice_target_world = world_pos


func trigger_flash(color: Color, intensity: float = 0.22) -> void:
	_flash_color = color
	_flash_alpha = intensity


func update_snapshot(snapshot: MatchTypes.SimulationSnapshot, delta: float = 0.0) -> void:
	_last_snapshot = snapshot
	_env_time += delta
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 1.4)

	# Update gentle drifting leaves
	for leaf in _leaves:
		var pos: Vector2 = leaf["pos"]
		pos.y += float(leaf["speed"]) * delta
		pos.x += sin(_env_time * 1.8 + float(leaf["phase"])) * 18.0 * delta
		if pos.y > 540.0:
			pos = Vector2(randf_range(-90, 120), -130.0)
		leaf["pos"] = pos

	queue_redraw()


func _draw() -> void:
	var w: float = GameConfig.FIELD_WIDTH * GameConfig.RENDER_SCALE  # 1000
	var h: float = GameConfig.FIELD_HEIGHT * GameConfig.RENDER_SCALE  # 560
	var left_home_px: float = GameConfig.LEFT_HOME_X * GameConfig.RENDER_SCALE  # 100
	var right_home_px: float = GameConfig.RIGHT_HOME_X * GameConfig.RENDER_SCALE  # 900
	var center_px: Vector2 = GameConfig.world_to_canvas(GameConfig.RUMAL_START_POS)
	var center_r_px: float = GameConfig.CENTER_CIRCLE_RADIUS * GameConfig.RENDER_SCALE

	# Cover the visible area in court-local coordinates. Crop scenery only.
	var bg_rect := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	if _arena_tex != null:
		var source := _arena_tex.get_size()
		var ratio := bg_rect.size / source
		var covered := source * maxf(ratio.x, ratio.y)
		draw_texture_rect(_arena_tex, Rect2(bg_rect.get_center() - covered * 0.5, covered), false)
	else:
		draw_rect(bg_rect, GameConfig.COLOR_SAND)

	# Soft stadium floodlight vignette glow on stadium arena
	if current_arena_id == "stadium":
		var glow_pulse: float = 0.08 + 0.03 * sin(_env_time * 2.0)
		draw_circle(Vector2(center_px.x, center_px.y), 320.0, Color(0.55, 0.92, 1.0, glow_pulse))

	# Subtle safe-zone tint behind each home line (swaps cleanly when player chooses Kavya!)
	var p_col: Color = GameConfig.COLOR_BLUE_TEAM if player_is_blue else GameConfig.COLOR_GOLD_TEAM
	var c_col: Color = GameConfig.COLOR_GOLD_TEAM if player_is_blue else GameConfig.COLOR_BLUE_TEAM
	var left_color: Color = p_col if side_a == MatchTypes.Side.LEFT else c_col
	var right_color: Color = c_col if side_a == MatchTypes.Side.LEFT else p_col
	var tint_alpha: float = 0.16 if current_arena_id == "stadium" else 0.10
	draw_rect(Rect2(0, 0, left_home_px, h), Color(left_color.r, left_color.g, left_color.b, tint_alpha))
	draw_rect(Rect2(right_home_px, 0, w - right_home_px, h), Color(right_color.r, right_color.g, right_color.b, tint_alpha))

	# Functional white chalk perimeter (drawn from exact live GameConfig coordinates)
	var chalk_col: Color = Color(0.95, 0.98, 1.0, 0.92) if current_arena_id == "stadium" else GameConfig.COLOR_CHALK
	draw_rect(Rect2(0, 0, w, h), Color(0.18, 0.12, 0.06, 0.18), false, 9.0)
	draw_rect(Rect2(0, 0, w, h), Color(chalk_col.r, chalk_col.g, chalk_col.b, 0.80), false, 6.5)
	draw_rect(Rect2(0, 0, w, h), chalk_col, false, 4.0)

	# Centre circle chalk
	draw_arc(center_px, center_r_px, 0.0, TAU, 64, Color(0.18, 0.12, 0.06, 0.16), 8.5)
	draw_arc(center_px, center_r_px, 0.0, TAU, 64, chalk_col, 5.2)

	# Functional home lines strictly at x = 100 and x = 900
	draw_line(Vector2(left_home_px, 0), Vector2(left_home_px, h), Color(0.14, 0.10, 0.06, 0.26), 11.0)
	draw_line(Vector2(right_home_px, 0), Vector2(right_home_px, h), Color(0.14, 0.10, 0.06, 0.26), 11.0)
	draw_line(Vector2(left_home_px, 0), Vector2(left_home_px, h), left_color, 8.5)
	draw_line(Vector2(right_home_px, 0), Vector2(right_home_px, h), right_color, 8.5)

	# Perimeter AtlasTexture props (kept strictly outside active playfield!)
	_draw_arena_props(w, h)

	# Monsoon rain streaks (lightweight atmospheric effect)
	if current_arena_id == "monsoon":
		for i in range(22):
			var rx: float = fmod(float(i * 73) + _env_time * 180.0, w + 280.0) - 140.0
			var ry: float = fmod(float(i * 119) + _env_time * 520.0, h + 200.0) - 140.0
			draw_line(Vector2(rx, ry), Vector2(rx - 10.0, ry + 28.0), Color(0.86, 0.94, 1.0, 0.26), 1.6)

	# Drifting neem leaves (school / village / society)
	if _fx_leaf != null and (current_arena_id == "school" or current_arena_id == "village" or current_arena_id == "society"):
		for leaf in _leaves:
			var lp: Vector2 = leaf["pos"]
			draw_texture_rect(_fx_leaf, Rect2(lp - Vector2(10, 10), Vector2(20, 20)), false, Color(1, 1, 1, 0.78))

	# Practice target marker
	if practice_target_world.x >= 0.0:
		var tpx: Vector2 = GameConfig.world_to_canvas(practice_target_world)
		var pulse: float = 0.65 + 0.35 * sin(_env_time * 5.0)
		draw_circle(tpx, 34.0 * pulse, Color(0.20, 0.95, 0.45, 0.22))
		draw_arc(tpx, 34.0, 0.0, TAU, 36, Color(0.20, 0.95, 0.45, 0.90), 4.0)

	# Subtle team labels inside safe zones
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var left_txt: String = "YOU" if side_a == MatchTypes.Side.LEFT else opponent_label
		var right_txt: String = opponent_label if side_a == MatchTypes.Side.LEFT else "YOU"
		draw_string(font, Vector2(28, 36), left_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(left_color.r, left_color.g, left_color.b, 0.95))
		draw_string(font, Vector2(right_home_px + 28, 36), right_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(right_color.r, right_color.g, right_color.b, 0.95))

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


func _draw_arena_props(w: float, h: float) -> void:
	if current_arena_id == "school" or current_arena_id == "monsoon":
		# Left grouped bench + backpacks + bottle outside perimeter
		if _prop_bench != null:
			draw_rect(Rect2(-128, 30, 114, 18), Color(0.18, 0.12, 0.06, 0.24))
			draw_texture_rect(_prop_bench, Rect2(-132, -26, 122, 68), false)
		if _prop_bag_blue != null:
			draw_texture_rect(_prop_bag_blue, Rect2(-118, -42, 42, 48), false)
		if _prop_bag_purple != null:
			draw_texture_rect(_prop_bag_purple, Rect2(-76, -40, 42, 46), false)
		if _prop_bottle != null:
			draw_texture_rect(_prop_bottle, Rect2(-36, -34, 22, 40), false)
		# Right corner school bell & flowers outside perimeter
		if _prop_bell != null:
			draw_texture_rect(_prop_bell, Rect2(w + 18, -140, 56, 56), false)
		if _prop_flowers != null:
			draw_texture_rect(_prop_flowers, Rect2(w + 14, -22, 74, 58), false)
	elif current_arena_id == "village" or current_arena_id == "society":
		if _prop_shrub != null:
			draw_texture_rect(_prop_shrub, Rect2(-118, h - 68, 96, 68), false)
			draw_texture_rect(_prop_shrub, Rect2(w + 18, h - 68, 96, 68), false)
		if _prop_flowers != null:
			draw_texture_rect(_prop_flowers, Rect2(-98, 22, 72, 56), false)
