class_name ThumbJoystick
extends Control

## Multitouch-safe virtual thumbstick styled after the reference UI:
## translucent white base, 4 subtle directional arrow triangles, glossy white thumb knob.

signal direction_changed(dir: Vector2)

@export var max_radius: float = 98.0
@export var deadzone_ratio: float = 0.12
@export var sensitivity: float = 1.0

var direction: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _knob_offset: Vector2 = Vector2.ZERO
var _is_active: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(184, 184)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			if _touch_index == -1 and _is_point_inside(touch.position):
				_touch_index = touch.index
				_is_active = true
				_update_knob(touch.position)
		else:
			if touch.index == _touch_index:
				clear()

	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _touch_index and _is_active:
			_update_knob(drag.position)


func _is_point_inside(global_pt: Vector2) -> bool:
	var center: Vector2 = global_position + size * 0.5
	return center.distance_to(global_pt) <= max_radius * 1.48


func _update_knob(global_pt: Vector2) -> void:
	var center: Vector2 = global_position + size * 0.5
	var delta: Vector2 = global_pt - center
	var dist: float = delta.length()

	if dist > max_radius:
		delta = delta.normalized() * max_radius
		dist = max_radius

	_knob_offset = delta
	var ratio: float = dist / max_radius
	if ratio < deadzone_ratio:
		direction = Vector2.ZERO
	else:
		var scaled: float = clampf(((ratio - deadzone_ratio) / (1.0 - deadzone_ratio)) * sensitivity, 0.0, 1.0)
		direction = delta.normalized() * scaled

	direction_changed.emit(direction)
	queue_redraw()


func clear() -> void:
	_touch_index = -1
	_is_active = false
	_knob_offset = Vector2.ZERO
	if direction != Vector2.ZERO:
		direction = Vector2.ZERO
		direction_changed.emit(direction)
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var base_alpha: float = 0.28 if _is_active else 0.18
	var rim_alpha: float = 0.85 if _is_active else 0.65

	# Outer translucent disc & crisp white rim
	draw_circle(center, max_radius, Color(0.96, 0.96, 0.98, base_alpha))
	draw_arc(center, max_radius, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, rim_alpha), 3.0)

	# Four subtle directional triangles
	var tri_dist: float = max_radius - 16.0
	var tri_sz: float = 7.0
	var tri_col := Color(1.0, 1.0, 1.0, 0.72)
	var dirs: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	for d in dirs:
		var perp := Vector2(-d.y, d.x)
		var tip: Vector2 = center + d * (tri_dist + tri_sz)
		var b1: Vector2 = center + d * (tri_dist - 2.0) + perp * tri_sz
		var b2: Vector2 = center + d * (tri_dist - 2.0) - perp * tri_sz
		draw_colored_polygon(PackedVector2Array([tip, b1, b2]), tri_col)

	# Soft knob shadow
	var knob_pos: Vector2 = center + _knob_offset
	var knob_r: float = max_radius * 0.42
	draw_circle(knob_pos + Vector2(0, 4), knob_r, Color(0.0, 0.0, 0.0, 0.22))

	# Glossy white thumb knob
	draw_circle(knob_pos, knob_r, Color(0.95, 0.96, 0.98, 0.96))
	draw_arc(knob_pos, knob_r, 0.0, TAU, 36, Color(0.75, 0.78, 0.84, 0.90), 2.5)
	draw_arc(knob_pos, knob_r - 5.0, -PI * 0.85, -PI * 0.15, 20, Color(1.0, 1.0, 1.0, 0.95), 3.0)
