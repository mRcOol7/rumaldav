class_name FakeButton
extends Control

## Multitouch-safe mobile FAKE button positioned above-left of GRAB.
## Smaller than GRAB, consistent glossy style, visual-only fake grab trigger
## with configurable anti-spam cooldown. Never grants possession.

signal fake_pressed()

@export var button_radius: float = 54.0
@export var label_text: String = "FAKE"
@export var cooldown_seconds: float = 0.50

var _touch_index: int = -1
var _is_pressed: bool = false
var _cooldown_left: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(96, 96)
	queue_redraw()


func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)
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
				if _cooldown_left <= 0.0:
					_cooldown_left = cooldown_seconds
					fake_pressed.emit()
				queue_redraw()
		else:
			if touch.index == _touch_index:
				clear()


func _is_point_inside(global_pt: Vector2) -> bool:
	var center: Vector2 = global_position + size * 0.5
	return center.distance_to(global_pt) <= button_radius + 12.0


func clear() -> void:
	_touch_index = -1
	_is_pressed = false
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var r: float = button_radius * (0.93 if _is_pressed else 1.0)
	var cd_ratio: float = (_cooldown_left / maxf(0.01, cooldown_seconds)) if _cooldown_left > 0.0 else 0.0

	# Drop shadow
	draw_circle(center + Vector2(0, 4), r + 1.5, Color(0.0, 0.0, 0.0, 0.28))

	# Premium rich royal purple glossy fill for sharp contrast against golden/sand arenas
	var fill: Color
	if cd_ratio > 0.0:
		fill = Color(0.32, 0.26, 0.38, 0.80)
	elif _is_pressed:
		fill = Color(0.38, 0.10, 0.58, 1.0)
	else:
		fill = Color(0.56, 0.18, 0.80, 0.96)

	draw_circle(center, r, fill)
	draw_arc(center, r - 1.5, 0.15, PI - 0.15, 24, Color(0.28, 0.06, 0.44, 0.90), 4.0)
	draw_arc(center, r, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.96), 3.2)
	draw_arc(center, r - 6.0, -PI * 0.82, -PI * 0.18, 20, Color(0.88, 0.72, 1.0, 0.62), 5.0)

	if cd_ratio > 0.0:
		draw_arc(center, r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * cd_ratio, 24, Color(1.0, 1.0, 1.0, 0.85), 3.5)

	var font: Font = ThemeDB.fallback_font
	if font != null:
		var font_size: int = 22
		var text_size: Vector2 = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var text_pos: Vector2 = center - Vector2(text_size.x * 0.5, -font_size * 0.34)
		draw_string(font, text_pos + Vector2(0, 1.5), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.22, 0.12, 0.02, 0.65))
		draw_string(font, text_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
