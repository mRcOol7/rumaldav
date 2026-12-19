class_name UIThemeHelper
extends RefCounted

## Shared visual design language for Rumal Daav Phase 4 screens:
## - Royal blue primary surfaces
## - Golden yellow action buttons
## - Crisp white rounded typography with subtle shadow depth

const ROYAL_BLUE: Color = Color(0.06, 0.24, 0.62, 1.0)
const ROYAL_BLUE_DARK: Color = Color(0.04, 0.14, 0.36, 0.96)
const GOLD: Color = Color(0.98, 0.76, 0.10, 1.0)
const GOLD_DARK: Color = Color(0.74, 0.48, 0.02, 1.0)
const GOLD_TEXT: Color = Color(0.06, 0.14, 0.34, 1.0)  # Dark navy for crisp contrast on gold buttons
const WHITE_SOFT: Color = Color(0.96, 0.97, 1.0, 1.0)

static var _font_bold: Font = null
static var _font_regular: Font = null


static func get_gujarati_bold() -> Font:
	if _font_bold == null and ResourceLoader.exists("res://assets/fonts/NotoSansGujarati-Bold.ttf"):
		_font_bold = load("res://assets/fonts/NotoSansGujarati-Bold.ttf") as Font
	return _font_bold


static func get_gujarati_regular() -> Font:
	if _font_regular == null and ResourceLoader.exists("res://assets/fonts/NotoSansGujarati-Regular.ttf"):
		_font_regular = load("res://assets/fonts/NotoSansGujarati-Regular.ttf") as Font
	return _font_regular


static func make_panel_style(bg: Color = ROYAL_BLUE_DARK, border: Color = GOLD, radius: int = 18, pad: int = 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.shadow_color = Color(0, 0, 0, 0.32)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	return s


static func make_gold_button(text: String, min_size: Vector2 = Vector2(180, 52), font_size: int = 20) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", GOLD_TEXT)
	btn.add_theme_color_override("font_hover_color", GOLD_TEXT)
	btn.add_theme_color_override("font_pressed_color", GOLD_TEXT)

	var normal := StyleBoxFlat.new()
	normal.bg_color = GOLD
	normal.border_color = Color(1.0, 0.96, 0.78, 0.98)
	normal.set_border_width_all(3)
	normal.border_width_bottom = 6
	normal.set_corner_radius_all(16)
	normal.shadow_color = Color(0, 0, 0, 0.30)
	normal.shadow_size = 5
	normal.shadow_offset = Vector2(0, 3)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = GOLD_DARK
	pressed.border_width_bottom = 3

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1.0, 0.84, 0.24, 1.0)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	return btn


static func make_blue_button(text: String, min_size: Vector2 = Vector2(150, 46), font_size: int = 16) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)

	var normal := StyleBoxFlat.new()
	normal.bg_color = ROYAL_BLUE
	normal.border_color = Color(0.84, 0.92, 1.0, 0.90)
	normal.set_border_width_all(2)
	normal.border_width_bottom = 5
	normal.set_corner_radius_all(14)
	normal.shadow_color = Color(0, 0, 0, 0.26)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 2)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = ROYAL_BLUE_DARK
	pressed.border_width_bottom = 2

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.10, 0.34, 0.78, 1.0)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	return btn


static func make_label(text: String, font_size: int, color: Color = Color.WHITE, outline_size: int = 0, use_bold: bool = true) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	var f: Font = get_gujarati_bold() if use_bold else get_gujarati_regular()
	if f != null:
		lbl.add_theme_font_override("font", f)
	if outline_size > 0:
		lbl.add_theme_constant_override("outline_size", outline_size)
		lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.10, 0.24, 0.92))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


static func make_ninepatch_gold_button(text: String, min_size: Vector2 = Vector2(230, 78), font_size: int = 26) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.flat = true
	if ResourceLoader.exists("res://assets/art/ui/btn_frame_gold.png"):
		var np := NinePatchRect.new()
		np.name = "GoldFrame"
		np.texture = load("res://assets/art/ui/btn_frame_gold.png") as Texture2D
		np.set_anchors_preset(Control.PRESET_FULL_RECT)
		np.patch_margin_left = 48
		np.patch_margin_right = 48
		np.patch_margin_top = 44
		np.patch_margin_bottom = 44
		np.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(np)
		var lbl := make_label(text, font_size, GOLD_TEXT, 0, true)
		lbl.name = "Caption"
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		btn.add_child(lbl)
	else:
		return make_gold_button(text, min_size, font_size)
	return btn


static func load_icon(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func load_avatar(char_id: String) -> Texture2D:
	var custom_path: String = "res://assets/art/ui/avatar_%s.png" % char_id
	if ResourceLoader.exists(custom_path):
		return load(custom_path) as Texture2D
	var path: String = "res://assets/art/characters/%s/chatgpt_v2/idle/frame_0.png" % char_id
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D
