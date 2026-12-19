class_name GrabButton
extends Control

## Multitouch-safe glossy blue Grab button styled after the reference UI.
## Emits one-shot grab_pressed and ignores held repeats until released.

signal grab_pressed()
signal grab_released()

@export var button_radius: float = 82.0
@export var label_text: String = "GRAB"

var _touch_index: int = -1
var _is_pressed: bool = false
var _in_range_highlight: bool = false
var _cooldown_ratio: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(148, 148)
	queue_redraw()


func set_visual_state(in_range: bool, cooldown_ratio: float) -> void:
	var changed: bool = (_in_range_highlight != in_range) or (absf(_cooldown_ratio - cooldown_ratio) > 0.02)
	_in_range_highlight = in_range
	_cooldown_ratio = clampf(cooldown_ratio, 0.0, 1.0)
	if changed:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			if _touch_index == -1 and _is_point_inside(touch.position):
				_touch_index = touch.index
				_is_pressed = true
				grab_pressed.emit()
				queue_redraw()
		else:
			if touch.index == _touch_index:
				clear()


func _is_point_inside(global_pt: Vector2) -> bool:
	var center: Vector2 = global_position + size * 0.5
	return center.distance_to(global_pt) <= button_radius + 13.0


func is_held() -> bool:
	return _is_pressed


func clear() -> void:
	var was_pressed: bool = _is_pressed
	_touch_index = -1
	_is_pressed = false
	if was_pressed:
		grab_released.emit()
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var r: float = button_radius * (0.94 if _is_pressed else 1.0)

	# Drop shadow
	draw_circle(center + Vector2(0, 5), r + 2.0, Color(0.0, 0.0, 0.0, 0.30))

	# Outer glow when in grab range
	if _in_range_highlight and _cooldown_ratio <= 0.0:
		draw_arc(center, r + 6.0, 0.0, TAU, 48, Color(0.24, 1.0, 0.44, 1), 5.0)

	# Glossy blue body (matches reference image)
	var body_col: Color
	if _cooldown_ratio > 0.0:
		body_col = Color(0.32, 0.38, 0.48, 0.85)
	elif _in_range_highlight:
		body_col = Color(0.02, 0.60, 0.38)
	elif _is_pressed:
		body_col = Color(0.04, 0.32, 0.78, 1.0)
	else:
		body_col = Color(0.06, 0.44, 0.92, 0.96)

	draw_circle(center, r, body_col)
	# Darker bottom rim shade
	draw_arc(center, r - 2.0, 0.15, PI - 0.15, 32, Color(0.02, 0.18, 0.48, 0.85), 5.0)
	# Outer crisp silver-white border
	draw_arc(center, r, 0.0, TAU, 48, Color(0.90, 0.96, 1.0, 0.95), 4.0)
	# Top specular highlight gloss
	draw_arc(center, r - 9.0, -PI * 0.82, -PI * 0.18, 28, Color(0.75, 0.92, 1.0, 0.55), 8.0)

	# Cooldown progress ring
	if _cooldown_ratio > 0.0:
		draw_arc(center, r - 6.0, -PI * 0.5, -PI * 0.5 + TAU * _cooldown_ratio, 32, Color(1.0, 1.0, 1.0, 0.85), 4.5)

	# Bold white label
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var font_size: int = 34
		var text_size: Vector2 = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var text_pos: Vector2 = center - Vector2(text_size.x * 0.5, -font_size * 0.33)
		draw_string(font, text_pos + Vector2(0, 2), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.02, 0.12, 0.32, 0.75))
		draw_string(font, text_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
